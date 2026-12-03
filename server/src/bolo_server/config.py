"""Server settings: environment variables over a small JSON file in the user's app data.

Nothing here contains user text. The pairing token is the only secret; it is created on
first run, stored in the user's profile (not in the repository) and can be rotated.
"""

from __future__ import annotations

import json
import os
import secrets
from dataclasses import asdict, dataclass, field
from pathlib import Path


def app_dir() -> Path:
    base = os.environ.get("BOLO_SERVER_HOME") or os.path.join(
        os.environ.get("APPDATA") or str(Path.home() / ".config"), "BoloServer"
    )
    path = Path(base)
    path.mkdir(parents=True, exist_ok=True)
    return path


def default_bangla_model() -> str:
    """Sohayok's prepared BuzzASR (CTranslate2) Bangla model, if it is on this PC."""
    appdata = os.environ.get("APPDATA")
    if not appdata:
        return ""
    path = Path(appdata) / "Sohayok" / "models" / "BuzzASR-bengali-ct2"
    return str(path) if (path / "model.bin").exists() else ""


@dataclass
class Settings:
    host: str = "0.0.0.0"
    port: int = 8765
    token: str = ""
    # Speech recognition (Faster-Whisper / CTranslate2).
    whisper_model: str = "deepdml/faster-whisper-large-v3-turbo-ct2"
    bangla_model: str = field(default_factory=default_bangla_model)
    device: str = "cuda"
    compute_type: str = "int8_float16"
    beam_size: int = 1
    max_audio_seconds: float = 120.0
    # Local LLM (Ollama).
    ollama_url: str = "http://127.0.0.1:11434"
    ollama_model: str = "qwen3.5:4b"
    ollama_keep_alive: str = "15m"
    llm_timeout_seconds: float = 90.0
    # Request limits.
    max_text_chars: int = 8000

    @property
    def config_file(self) -> Path:
        return app_dir() / "config.json"


_ENV = {
    "host": "BOLO_HOST",
    "port": "BOLO_PORT",
    "token": "BOLO_TOKEN",
    "whisper_model": "BOLO_WHISPER_MODEL",
    "bangla_model": "BOLO_BANGLA_MODEL",
    "device": "BOLO_DEVICE",
    "compute_type": "BOLO_COMPUTE_TYPE",
    "ollama_url": "BOLO_OLLAMA_URL",
    "ollama_model": "BOLO_OLLAMA_MODEL",
}


def load_settings(create_token: bool = True) -> Settings:
    settings = Settings()
    file = settings.config_file
    stored: dict = {}
    if file.exists():
        try:
            stored = json.loads(file.read_text("utf-8"))
        except (OSError, json.JSONDecodeError):
            stored = {}
    for key, value in stored.items():
        if hasattr(settings, key):
            setattr(settings, key, type(getattr(settings, key))(value))
    for key, env in _ENV.items():
        if os.environ.get(env):
            setattr(settings, key, type(getattr(settings, key))(os.environ[env]))
    if not settings.token and create_token:
        settings.token = new_token()
        save_settings(settings)
    return settings


def save_settings(settings: Settings) -> None:
    data = asdict(settings)
    settings.config_file.write_text(json.dumps(data, indent=2), "utf-8")


def new_token() -> str:
    return secrets.token_urlsafe(24)
