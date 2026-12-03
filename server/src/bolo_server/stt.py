"""Speech recognition with Faster-Whisper: Bangla, English, Banglish and mixed speech.

Ported from Sohayok (its tested language rule and filters):
1. Whisper large-v3-turbo detects Bangla vs English. Short Bangla is often heard as Hindi
   or Gujarati, so with two allowed languages anything not clearly English is Bangla.
2. Bangla audio goes to BuzzASR (a Bangla Whisper fine-tune; 21.6% WER on FLEURS vs 77%
   for large-v3 in Sohayok's benchmark) when it is installed; English to large-v3-turbo.
3. Segments Whisper invents from noise, and its well-known "thank you" hallucinations,
   are dropped.

Banglish (Bangla written in Latin letters) is a writing choice, not a spoken language:
the audio is transcribed as Bangla and romanised by the LLM when the user asks for it.
"""

from __future__ import annotations

import json
import logging
import os
import re
import threading
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol

import numpy as np

from bolo_server.audio import normalize_level, speech_fraction

log = logging.getLogger(__name__)

HALLUCINATIONS = {
    "thank you",
    "thanks for watching",
    "you",
    "bye",
    "subscribe",
    "subtitles by the amara.org community",
    "ধন্যবাদ",
    "সাবটাইটেল",
    "আমার চ্যানেলটি সাবস্ক্রাইব করুন",
}


@dataclass
class Transcript:
    text: str
    language: str
    language_probability: float
    seconds: float
    model: str


class Transcriber(Protocol):
    def transcribe(self, audio: np.ndarray, language: str = "auto") -> Transcript: ...

    def status(self) -> dict: ...


def clean(text: str) -> str:
    text = re.sub(r"\s+", " ", text).strip()
    if text.lower().strip(" .!।?") in HALLUCINATIONS:
        return ""
    return text


def plausible(segment) -> bool:
    if segment.no_speech_prob > 0.6 and segment.avg_logprob < -0.7:
        return False
    return segment.avg_logprob > -1.5 and segment.compression_ratio < 2.6


def choose_language(probs: dict[str, float], allowed: list[str]) -> tuple[str, float]:
    if "en" in allowed and len(allowed) == 2:
        other = next(code for code in allowed if code != "en")
        english = probs.get("en", 0.0)
        return ("en", english) if english >= 0.5 else (other, 1.0 - english)
    scores = {code: p for code, p in probs.items() if code in allowed}
    if not scores:
        return allowed[0], 0.0
    best = max(scores, key=scores.get)
    return best, scores[best] / (sum(scores.values()) or 1.0)


def add_cuda_dlls() -> None:
    """CTranslate2 on Windows needs cuBLAS/cuDNN DLLs; the nvidia-* wheels ship them."""
    if os.name != "nt":
        return
    try:
        import nvidia  # namespace package from nvidia-cublas-cu12 / nvidia-cudnn-cu12
    except ImportError:
        return
    for root in getattr(nvidia, "__path__", []):
        for bin_dir in Path(root).glob("*/bin"):
            os.add_dll_directory(str(bin_dir))
            os.environ["PATH"] = f"{bin_dir}{os.pathsep}{os.environ.get('PATH', '')}"


def has_speech(audio: np.ndarray, min_seconds: float = 0.25, threshold: float = 0.6) -> bool:
    """Silero VAD (bundled with faster-whisper) on the raw, un-boosted audio.

    Chosen by measurement (2026-12-02): on the user's 17 voice commands, clean and faded
    to a 0.008 peak in room noise, it kept 34/34; on 40 noise/hum clips it passed 0/40.
    Without it, an 8 s noise clip came back as a made-up Bangla news sentence.
    """
    from faster_whisper.vad import VadOptions, get_speech_timestamps

    stamps = get_speech_timestamps(
        audio, VadOptions(threshold=threshold, min_speech_duration_ms=250)
    )
    return sum(s["end"] - s["start"] for s in stamps) / 16_000 >= min_seconds


class _Multilingual:
    """BuzzASR keeps Whisper's language tokens, but CTranslate2 infers 'English-only' from
    its replaced vocabulary, which would make faster-whisper drop the <|bn|> prompt."""

    is_multilingual = True

    def __init__(self, model) -> None:
        self._model = model

    def __getattr__(self, name):
        return getattr(self._model, name)


class _Ct2Model:
    def __init__(self, name: str, device: str, compute_type: str, beam_size: int) -> None:
        from faster_whisper import WhisperModel

        try:
            self.model = WhisperModel(name, device=device, compute_type=compute_type)
            self.device = device
        except Exception as e:  # no CUDA, missing DLLs, out of GPU memory
            if device == "cpu":
                raise
            log.warning("GPU load failed (%s); using the CPU", type(e).__name__)
            self.model = WhisperModel(name, device="cpu", compute_type="int8")
            self.device = "cpu"
        self.beam_size = beam_size
        config = Path(name) / "config.json"
        if not self.model.model.is_multilingual and config.exists():
            if len(json.loads(config.read_text("utf-8")).get("lang_ids", [])) > 1:
                self.model.model = _Multilingual(self.model.model)

    def detect(self, audio: np.ndarray, allowed: list[str]) -> tuple[str, float]:
        _, _, probs = self.model.detect_language(audio)
        return choose_language(dict(probs), allowed)

    def transcribe(self, audio: np.ndarray, language: str, prompt: str | None) -> str:
        seconds = audio.size / 16_000
        segments, _ = self.model.transcribe(
            audio,
            language=language,
            beam_size=self.beam_size,
            # Keyboard latency matters more than squeezing noisy clips: faster-whisper's
            # default temperature fallback re-decodes up to 6 times, and on a 1.5 s noisy
            # clip each pass ran to the 448-token limit (4 minutes in the live test).
            temperature=0.0,
            without_timestamps=True,
            max_new_tokens=int(min(440, 24 + 30 * min(seconds, 30))),
            no_repeat_ngram_size=4,
            repetition_penalty=1.1,
            vad_filter=seconds > 30,  # long dictation: skip silent stretches
            condition_on_previous_text=False,
            initial_prompt=prompt,
            no_speech_threshold=0.6,
            log_prob_threshold=-1.0,
        )
        return " ".join(s.text.strip() for s in segments if plausible(s))


class WhisperTranscriber:
    """Loads lazily (first request) so the API starts instantly; thread-safe."""

    def __init__(
        self,
        whisper_model: str,
        bangla_model: str = "",
        device: str = "cuda",
        compute_type: str = "int8_float16",
        beam_size: int = 1,
    ) -> None:
        self.whisper_model = whisper_model
        self.bangla_model = bangla_model
        self.device = device
        self.compute_type = compute_type
        self.beam_size = beam_size
        self._multi: _Ct2Model | None = None
        self._bangla: _Ct2Model | None = None
        self._lock = threading.Lock()
        self._error = ""

    def load(self) -> None:
        with self._lock:
            if self._multi is not None:
                return
            add_cuda_dlls()
            try:
                self._multi = _Ct2Model(
                    self.whisper_model, self.device, self.compute_type, self.beam_size
                )
                if self.bangla_model:
                    self._bangla = _Ct2Model(
                        self.bangla_model, self._multi.device, self.compute_type, self.beam_size
                    )
                self._error = ""
            except Exception as e:
                self._error = f"{type(e).__name__}: {e}"
                raise

    def status(self) -> dict:
        return {
            "loaded": self._multi is not None,
            "device": self._multi.device if self._multi else None,
            "model": self.whisper_model,
            "bangla_model": self.bangla_model or None,
            "error": self._error or None,
        }

    def transcribe(self, audio: np.ndarray, language: str = "auto") -> Transcript:
        self.load()
        assert self._multi is not None
        started = time.monotonic()
        raw = audio.astype(np.float32)
        audio = normalize_level(raw)
        if speech_fraction(audio) < 0.02 or not has_speech(raw):
            # Whisper (and BuzzASR) invent fluent sentences from noise, and their
            # no_speech_prob stays ~0 there, so non-speech must never reach them.
            return Transcript("", "en" if language == "en" else "bn", 0.0, 0.0, "silence")
        probability = 1.0
        if language not in ("bn", "en"):
            language, probability = self._multi.detect(audio, ["bn", "en"])
        model, name = self._multi, self.whisper_model
        if language == "bn" and self._bangla is not None:
            model, name = self._bangla, self.bangla_model
        with self._lock:  # one GPU decode at a time keeps memory predictable
            text = clean(model.transcribe(audio, language, None))
        return Transcript(
            text, language, probability, time.monotonic() - started, Path(name).name or name
        )
