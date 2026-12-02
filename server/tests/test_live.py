"""Live checks with the real models (GPU Whisper + Ollama).

Run:  $env:BOLO_LIVE_TESTS=1; uv run pytest -m live -s
Audio: WAV files in BOLO_LIVE_AUDIO_DIR, each with a <name>.json holding {"text", "language"}
(Sohayok's %APPDATA%\\Sohayok\\recordings folder has this format). Audio and transcripts
are only printed locally, never written anywhere.
"""

from __future__ import annotations

import asyncio
import json
import os
from pathlib import Path

import pytest

from bolo_server.audio import decode
from bolo_server.config import Settings
from bolo_server.llm import LlmUnavailable, OllamaClient
from bolo_server.tasks import Profile, run_task

pytestmark = [
    pytest.mark.live,
    pytest.mark.skipif(os.environ.get("BOLO_LIVE_TESTS") != "1", reason="BOLO_LIVE_TESTS!=1"),
]


def _cer(ref: str, hyp: str) -> float:
    ref, hyp = ref.replace(" ", ""), hyp.replace(" ", "")
    prev = list(range(len(hyp) + 1))
    for i, r in enumerate(ref, 1):
        cur = [i]
        for j, h in enumerate(hyp, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (r != h)))
        prev = cur
    return prev[-1] / max(1, len(ref))


def test_whisper_on_real_recordings():
    from bolo_server.stt import WhisperTranscriber

    folder = Path(os.environ.get("BOLO_LIVE_AUDIO_DIR", ""))
    clips = sorted(folder.glob("*.wav")) if folder.is_dir() else []
    if not clips:
        pytest.skip("no BOLO_LIVE_AUDIO_DIR clips")
    s = Settings()
    stt = WhisperTranscriber(s.whisper_model, s.bangla_model, s.device, s.compute_type)
    stt.load()
    print("\nstt:", stt.status())
    lang_ok, cers = 0, []
    for wav in clips[:20]:
        ref = json.loads(wav.with_suffix(".json").read_text("utf-8"))
        result = stt.transcribe(decode(wav.read_bytes()), "auto")
        lang_ok += result.language == ref["language"]
        cers.append(_cer(ref["text"], result.text))
        print(f"{result.language} {result.seconds:.2f}s cer={cers[-1]:.2f} {result.text}")
    n = len(cers)
    print(f"language {lang_ok}/{n}, mean CER vs Sohayok's own transcript {sum(cers) / n:.3f}")
    assert lang_ok / n >= 0.8


def test_noise_is_never_transcribed():
    """Pure noise and hum must come back empty, not as an invented sentence."""
    import numpy as np

    from bolo_server.stt import WhisperTranscriber

    s = Settings()
    stt = WhisperTranscriber(s.whisper_model, s.bangla_model, s.device, s.compute_type)
    rng = np.random.default_rng(0)
    for sd in (0.0015, 0.004, 0.01):
        noise = rng.normal(0, sd, 16_000 * 8).astype(np.float32)
        result = stt.transcribe(noise, "auto")
        print(f"noise sd={sd}: {result.text!r}")
        assert result.text == ""


def test_ollama_tasks():
    s = Settings()
    llm = OllamaClient(s.ollama_url, os.environ.get("BOLO_OLLAMA_MODEL", s.ollama_model))

    async def go():
        try:
            out = await run_task(llm, "translate", "ami kal ashbo", Profile(), target_language="en")
            print("\ntranslate:", out)
            assert "tomorrow" in out.lower()
            out = await run_task(llm, "grammar", "i has went to market yesterday", Profile())
            print("grammar:", out)
            assert "went" in out.lower() and "has went" not in out.lower()
        finally:
            await llm.aclose()

    try:
        asyncio.run(go())
    except LlmUnavailable as e:
        pytest.skip(f"Ollama not usable: {e}")
