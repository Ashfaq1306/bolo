"""Client for a local Ollama server."""

from __future__ import annotations

import json
from typing import Any

import httpx


class LlmUnavailable(RuntimeError):
    """Ollama isn't running, the model isn't pulled, or it timed out."""


class OllamaClient:
    def __init__(
        self,
        url: str,
        model: str,
        keep_alive: str = "15m",
        timeout: float = 90.0,
        client: httpx.AsyncClient | None = None,
    ) -> None:
        self.url = url.rstrip("/")
        self.model = model
        self.keep_alive = keep_alive
        self.client = client or httpx.AsyncClient(timeout=httpx.Timeout(timeout, connect=3.0))

    async def chat(
        self,
        messages: list[dict[str, str]],
        *,
        temperature: float = 0.3,
        max_tokens: int = 700,
        json_format: bool = False,
    ) -> str:
        payload: dict[str, Any] = {
            "model": self.model,
            "messages": messages,
            "stream": False,
            "think": False,
            "keep_alive": self.keep_alive,
            "options": {"temperature": temperature, "num_predict": max_tokens, "num_ctx": 8192},
        }
        if json_format:
            payload["format"] = "json"
        try:
            response = await self.client.post(f"{self.url}/api/chat", json=payload)
            if response.status_code == 400 and "think" in response.text:
                payload.pop("think")  # models without a thinking mode reject the flag
                response = await self.client.post(f"{self.url}/api/chat", json=payload)
        except httpx.TimeoutException as e:
            raise LlmUnavailable("the local model took too long") from e
        except httpx.HTTPError as e:
            raise LlmUnavailable("Ollama is not reachable; is it running?") from e
        if response.status_code == 404:
            raise LlmUnavailable(f"model '{self.model}' is not pulled (ollama pull {self.model})")
        if response.status_code >= 400:
            raise LlmUnavailable(f"Ollama error {response.status_code}")
        try:
            return response.json()["message"]["content"] or ""
        except (KeyError, TypeError, json.JSONDecodeError) as e:
            raise LlmUnavailable("unexpected reply from Ollama") from e

    async def status(self) -> dict:
        try:
            response = await self.client.get(f"{self.url}/api/tags", timeout=3.0)
            response.raise_for_status()
            names = [m.get("name", "") for m in response.json().get("models", [])]
        except (httpx.HTTPError, ValueError):
            return {"reachable": False, "model": self.model, "model_available": False}
        available = any(n == self.model or n.split(":")[0] == self.model for n in names)
        return {"reachable": True, "model": self.model, "model_available": available}

    async def aclose(self) -> None:
        await self.client.aclose()
