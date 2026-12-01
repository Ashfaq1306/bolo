"""HTTP API used by the Bolo keyboard and reply assistant.

Endpoints (all but `/` need `Authorization: Bearer <pairing token>`):
  GET  /v1/health      speech and LLM status
  POST /v1/transcribe  audio → exact transcript (Bangla / English / mixed; Banglish optional)
  POST /v1/voice       audio → transcript → task (write, translate, edit, cleanup)
  POST /v1/compose     text → task (grammar, translate, write, edit, cleanup, romanize)
  POST /v1/replies     a chat's recent messages → reply suggestions (never sent from here)

Privacy: no request body, transcript or reply is logged or stored. The server keeps no
conversation history; the phone owns its encrypted memory and sends only what a request
needs.
"""

from __future__ import annotations

import json
import logging
import secrets
from typing import Annotated, Any

from fastapi import Depends, FastAPI, File, Form, Header, HTTPException, Request, UploadFile
from fastapi.concurrency import run_in_threadpool
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

from bolo_server import __version__
from bolo_server.audio import SAMPLE_RATE, AudioError, decode
from bolo_server.config import Settings
from bolo_server.llm import LlmUnavailable, OllamaClient
from bolo_server.safety import is_sensitive
from bolo_server.stt import Transcriber
from bolo_server.tasks import (
    TASKS,
    IncomingMessage,
    Profile,
    ReplyRequest,
    SensitiveContent,
    run_task,
    suggest_replies,
)

log = logging.getLogger(__name__)

VOICE_TASKS = ("dictate", "cleanup", "write", "translate", "edit")
LANGUAGES = ("auto", "bn", "en")
SCRIPTS = ("native", "banglish")


class ApiError(Exception):
    def __init__(self, status: int, code: str, message: str) -> None:
        self.status, self.code, self.message = status, code, message


class ComposeBody(BaseModel):
    task: str
    text: str = ""
    instruction: str = ""
    target_language: str = ""
    profile: dict[str, Any] | None = None


class ReplyMessage(BaseModel):
    sender: str = ""
    text: str
    from_me: bool = False


class RepliesBody(BaseModel):
    messages: list[ReplyMessage] = Field(min_length=1, max_length=50)
    profile: dict[str, Any] | None = None
    count: int = Field(default=3, ge=1, le=5)
    language: str = ""
    intent: str = ""


def create_app(settings: Settings, transcriber: Transcriber, llm: OllamaClient) -> FastAPI:
    app = FastAPI(title="Bolo server", version=__version__, docs_url=None, redoc_url=None)

    @app.exception_handler(ApiError)
    async def _api_error(_: Request, e: ApiError) -> JSONResponse:
        return JSONResponse({"error": {"code": e.code, "message": e.message}}, e.status)

    def authorized(authorization: Annotated[str | None, Header()] = None) -> None:
        expected = f"Bearer {settings.token}"
        if (
            not settings.token
            or not authorization
            or not secrets.compare_digest(authorization.encode(), expected.encode())
        ):
            raise HTTPException(401, "missing or wrong pairing token")

    auth = [Depends(authorized)]

    def check_text(*texts: str) -> None:
        if sum(len(t) for t in texts) > settings.max_text_chars:
            raise ApiError(413, "too_long", "text is too long")

    async def read_audio(audio: UploadFile):
        data = await audio.read(int(settings.max_audio_seconds * SAMPLE_RATE * 2 * 2) + 1024)
        try:
            samples = decode(data)
        except AudioError as e:
            raise ApiError(422, "bad_audio", str(e)) from e
        if samples.size > settings.max_audio_seconds * SAMPLE_RATE:
            raise ApiError(413, "too_long", "recording is too long")
        return samples

    async def transcribe(samples, language: str):
        try:
            return await run_in_threadpool(transcriber.transcribe, samples, language)
        except Exception as e:
            log.warning("speech recognition failed: %s", type(e).__name__)
            raise ApiError(503, "stt_unavailable", "speech recognition is not available") from e

    async def task(name: str, text: str, profile: Profile, instruction="", target="") -> str:
        try:
            return await run_task(llm, name, text, profile, instruction, target)
        except SensitiveContent as e:
            raise ApiError(422, "sensitive", "sensitive content is never processed") from e
        except LlmUnavailable as e:
            raise ApiError(503, "llm_unavailable", str(e)) from e

    def profile_from(raw: str | dict | None) -> Profile:
        if isinstance(raw, str):
            try:
                raw = json.loads(raw) if raw.strip() else {}
            except json.JSONDecodeError as e:
                raise ApiError(422, "bad_profile", "profile is not valid JSON") from e
        return Profile.from_json(raw if isinstance(raw, dict) else {})

    @app.get("/")
    async def root() -> dict:
        return {"service": "bolo-server", "version": __version__}

    @app.get("/v1/health", dependencies=auth)
    async def health() -> dict:
        return {
            "ok": True,
            "version": __version__,
            "stt": transcriber.status(),
            "llm": await llm.status(),
        }

    @app.post("/v1/transcribe", dependencies=auth)
    async def transcribe_endpoint(
        audio: Annotated[UploadFile, File()],
        language: Annotated[str, Form()] = "auto",
        script: Annotated[str, Form()] = "native",
        cleanup: Annotated[bool, Form()] = False,
        profile: Annotated[str, Form()] = "",
    ) -> dict:
        if language not in LANGUAGES or script not in SCRIPTS:
            raise ApiError(422, "bad_option", "unknown language or script")
        result = await transcribe(await read_audio(audio), language)
        text, ai_used = result.text, False
        if text and is_sensitive(text):
            # Spoken OTP/password: return it exactly (it's the user's own dictation)
            # but never send it to the LLM.
            return _transcript(result, text, ai_used=False, sensitive=True)
        if text and cleanup:
            text, ai_used = await task("cleanup", text, profile_from(profile)), True
        if text and script == "banglish" and result.language == "bn":
            text, ai_used = await task("romanize", text, profile_from(profile)), True
        return _transcript(result, text, ai_used)

    @app.post("/v1/voice", dependencies=auth)
    async def voice_endpoint(
        audio: Annotated[UploadFile, File()],
        task_name: Annotated[str, Form(alias="task")] = "dictate",
        language: Annotated[str, Form()] = "auto",
        target_language: Annotated[str, Form()] = "",
        field_text: Annotated[str, Form()] = "",
        profile: Annotated[str, Form()] = "",
    ) -> dict:
        if task_name not in VOICE_TASKS or language not in LANGUAGES:
            raise ApiError(422, "bad_option", "unknown task or language")
        check_text(field_text)
        result = await transcribe(await read_audio(audio), language)
        heard = result.text
        out: dict[str, Any] = {"heard": heard, "language": result.language, "task": task_name}
        if not heard:
            return out | {"text": "", "ai_used": False}
        prof = profile_from(profile)
        if task_name == "dictate":
            return out | {"text": heard, "ai_used": False}
        if task_name == "edit":
            if not field_text.strip():
                raise ApiError(422, "no_text", "there is no text to edit")
            text = await task("edit", field_text, prof, instruction=heard)
        else:
            text = await task(task_name, heard, prof, target=target_language)
        return out | {"text": text, "ai_used": True}

    @app.post("/v1/compose", dependencies=auth)
    async def compose_endpoint(body: ComposeBody) -> dict:
        if body.task not in TASKS:
            raise ApiError(422, "bad_option", "unknown task")
        check_text(body.text, body.instruction)
        if not body.text.strip():
            raise ApiError(422, "no_text", "there is no text")
        text = await task(
            body.task,
            body.text,
            profile_from(body.profile),
            body.instruction,
            body.target_language,
        )
        return {"text": text, "task": body.task, "ai_used": True}

    @app.post("/v1/replies", dependencies=auth)
    async def replies_endpoint(body: RepliesBody) -> dict:
        check_text(*(m.text for m in body.messages), body.intent)
        req = ReplyRequest(
            messages=[IncomingMessage(m.sender, m.text, m.from_me) for m in body.messages],
            profile=profile_from(body.profile),
            count=body.count,
            language=body.language,
            intent=body.intent,
        )
        try:
            replies = await suggest_replies(llm, req)
        except SensitiveContent as e:
            raise ApiError(422, "sensitive", "this chat has sensitive content") from e
        except LlmUnavailable as e:
            raise ApiError(503, "llm_unavailable", str(e)) from e
        return {"replies": replies}

    return app


def _transcript(result, text: str, ai_used: bool, sensitive: bool = False) -> dict:
    return {
        "text": text,
        "heard": result.text,
        "language": result.language,
        "language_probability": round(result.language_probability, 3),
        "seconds": round(result.seconds, 3),
        "model": result.model,
        "ai_used": ai_used,
        "sensitive": sensitive,
    }
