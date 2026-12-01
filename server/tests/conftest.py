from __future__ import annotations

import io
import json
import wave

import httpx
import numpy as np
import pytest
from fastapi.testclient import TestClient

from bolo_server.app import create_app
from bolo_server.config import Settings
from bolo_server.llm import OllamaClient
from bolo_server.stt import Transcript

TOKEN = "test-token"


def wav_bytes(seconds: float = 1.0, rate: int = 16_000, tone: bool = True) -> bytes:
    t = np.arange(int(seconds * rate)) / rate
    samples = 0.3 * np.sin(2 * np.pi * 220 * t) if tone else np.zeros_like(t)
    pcm = (samples * 32767).astype("<i2").tobytes()
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm)
    return buf.getvalue()


class FakeTranscriber:
    def __init__(self, text: str = "আমি কাল আসব", language: str = "bn") -> None:
        self.text, self.language = text, language
        self.calls: list[str] = []
        self.fail = False

    def transcribe(self, audio, language="auto"):
        self.calls.append(language)
        if self.fail:
            raise RuntimeError("cuda out of memory")
        lang = self.language if language == "auto" else language
        return Transcript(self.text, lang, 0.97, 0.1, "fake")

    def status(self):
        return {"loaded": True, "device": "fake"}


class FakeOllama:
    """Records requests and answers like Ollama's /api/chat."""

    def __init__(self) -> None:
        self.requests: list[dict] = []
        self.reply = "OK"
        self.status_code = 200
        self.down = False

    def handler(self, request: httpx.Request) -> httpx.Response:
        if self.down:
            raise httpx.ConnectError("refused", request=request)
        if request.url.path == "/api/tags":
            return httpx.Response(200, json={"models": [{"name": "qwen3.5:4b"}]})
        body = json.loads(request.content)
        self.requests.append(body)
        if self.status_code != 200:
            return httpx.Response(self.status_code, text="error")
        return httpx.Response(200, json={"message": {"role": "assistant", "content": self.reply}})


@pytest.fixture
def ollama() -> FakeOllama:
    return FakeOllama()


@pytest.fixture
def transcriber() -> FakeTranscriber:
    return FakeTranscriber()


@pytest.fixture
def client(ollama, transcriber, tmp_path, monkeypatch) -> TestClient:
    monkeypatch.setenv("BOLO_SERVER_HOME", str(tmp_path))
    settings = Settings(token=TOKEN, bangla_model="")
    llm = OllamaClient(
        "http://ollama.test",
        "qwen3.5:4b",
        client=httpx.AsyncClient(transport=httpx.MockTransport(ollama.handler)),
    )
    app = create_app(settings, transcriber, llm)
    return TestClient(app, headers={"Authorization": f"Bearer {TOKEN}"})
