"""Turn uploaded audio into 16 kHz mono float32 samples for Whisper.

The keyboard sends 16 kHz mono PCM16 WAV, decoded here with the standard library. Other
formats (m4a, ogg, …) go through faster-whisper's PyAV decoder when it is installed.
"""

from __future__ import annotations

import io
import wave

import numpy as np

SAMPLE_RATE = 16_000


class AudioError(ValueError):
    pass


def _resample(samples: np.ndarray, rate: int) -> np.ndarray:
    if rate == SAMPLE_RATE or samples.size == 0:
        return samples
    duration = samples.size / rate
    target = int(round(duration * SAMPLE_RATE))
    old = np.linspace(0.0, duration, num=samples.size, endpoint=False)
    new = np.linspace(0.0, duration, num=target, endpoint=False)
    return np.interp(new, old, samples).astype(np.float32)


def decode_wav(data: bytes) -> np.ndarray:
    try:
        with wave.open(io.BytesIO(data)) as wav:
            channels, width, rate = wav.getnchannels(), wav.getsampwidth(), wav.getframerate()
            frames = wav.readframes(wav.getnframes())
    except (wave.Error, EOFError) as e:
        raise AudioError(f"not a readable WAV file: {e}") from e
    if width == 2:
        samples = np.frombuffer(frames, dtype="<i2").astype(np.float32) / 32768.0
    elif width == 4:
        samples = np.frombuffer(frames, dtype="<i4").astype(np.float32) / 2147483648.0
    elif width == 1:
        samples = (np.frombuffer(frames, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
    else:
        raise AudioError(f"unsupported sample width {width}")
    if channels > 1:
        samples = samples.reshape(-1, channels).mean(axis=1)
    return _resample(samples, rate)


def decode(data: bytes) -> np.ndarray:
    if not data:
        raise AudioError("empty audio")
    if data[:4] == b"RIFF" and data[8:12] == b"WAVE":
        return decode_wav(data)
    try:
        from faster_whisper import decode_audio
    except ImportError as e:
        raise AudioError("only WAV is supported without the 'stt' extra") from e
    try:
        return decode_audio(io.BytesIO(data), sampling_rate=SAMPLE_RATE)
    except Exception as e:  # PyAV raises many types
        raise AudioError("could not decode the audio") from e


def normalize_level(samples: np.ndarray, target_peak: float = 0.9) -> np.ndarray:
    """Quiet phone microphones confuse Whisper; raise the level (never above 20x)."""
    peak = float(np.max(np.abs(samples))) if samples.size else 0.0
    if peak < 1e-4:
        return samples
    gain = min(target_peak / peak, 20.0)
    return (samples * gain).astype(np.float32)


def speech_fraction(samples: np.ndarray, frame: int = 480, threshold: float = 0.01) -> float:
    """Share of 30 ms frames with energy above a floor: a cheap 'is anyone talking?' check."""
    if samples.size < frame:
        return 0.0
    usable = samples[: samples.size - samples.size % frame].reshape(-1, frame)
    rms = np.sqrt(np.mean(usable**2, axis=1))
    return float(np.mean(rms > threshold))
