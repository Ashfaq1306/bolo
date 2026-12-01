"""`bolo-server` command line: serve, show pairing details, rotate the token, check setup."""

from __future__ import annotations

import argparse
import asyncio
import logging
import socket
import sys

from bolo_server.config import load_settings, new_token, save_settings


def lan_addresses() -> list[str]:
    """IPv4 addresses the phone can reach on the same Wi-Fi."""
    found: list[str] = []
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("10.255.255.255", 1))  # no packet is sent; picks the LAN interface
            found.append(s.getsockname()[0])
    except OSError:
        pass
    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            ip = info[4][0]
            if ip not in found and not ip.startswith("127."):
                found.append(ip)
    except OSError:
        pass
    return found


def print_pairing(settings) -> None:
    print("\nPair the Bolo app (Settings > AI keyboard & replies > PC server):")
    for ip in lan_addresses() or ["<this-PC's-IP>"]:
        print(f"  Server URL : http://{ip}:{settings.port}")
    print(f"  Token      : {settings.token}")
    print("Keep the token private. Rotate it with: bolo-server token --rotate\n")


def build_app(settings):
    from bolo_server.app import create_app
    from bolo_server.llm import OllamaClient
    from bolo_server.stt import WhisperTranscriber

    transcriber = WhisperTranscriber(
        settings.whisper_model,
        settings.bangla_model,
        settings.device,
        settings.compute_type,
        settings.beam_size,
    )
    llm = OllamaClient(
        settings.ollama_url,
        settings.ollama_model,
        settings.ollama_keep_alive,
        settings.llm_timeout_seconds,
    )
    return create_app(settings, transcriber, llm), transcriber


def serve(args) -> None:
    import uvicorn

    settings = load_settings()
    if args.host:
        settings.host = args.host
    if args.port:
        settings.port = args.port
    app, transcriber = build_app(settings)
    print_pairing(settings)
    if args.preload:
        print("Loading speech models…", flush=True)
        transcriber.load()
        print("Speech:", transcriber.status(), flush=True)
    # access_log off: URLs carry no user text, but there's no reason to keep a trail.
    uvicorn.run(app, host=settings.host, port=settings.port, access_log=False, log_level="warning")


def doctor(_args) -> int:
    settings = load_settings()
    ok = True
    print(f"Config     : {settings.config_file}")
    print(f"Whisper    : {settings.whisper_model}")
    print(f"Bangla ASR : {settings.bangla_model or 'not installed (Whisper handles Bangla)'}")
    try:
        import faster_whisper  # noqa: F401

        print("faster-whisper: OK")
    except ImportError:
        ok = False
        print("faster-whisper: FIX  run: uv sync --extra stt --extra cuda")
    from bolo_server.llm import OllamaClient

    async def check() -> dict:
        client = OllamaClient(settings.ollama_url, settings.ollama_model)
        try:
            return await client.status()
        finally:
            await client.aclose()

    status = asyncio.run(check())
    if not status["reachable"]:
        ok = False
        print(f"Ollama     : FIX  not reachable at {settings.ollama_url} (start Ollama)")
    elif not status["model_available"]:
        ok = False
        print(f"Ollama     : FIX  run: ollama pull {settings.ollama_model}")
    else:
        print(f"Ollama     : OK ({settings.ollama_model})")
    return 0 if ok else 1


def main(argv: list[str] | None = None) -> int:
    logging.basicConfig(level=logging.WARNING, format="%(levelname)s %(name)s: %(message)s")
    parser = argparse.ArgumentParser(prog="bolo-server")
    sub = parser.add_subparsers(dest="command")
    s = sub.add_parser("serve", help="start the API (default)")
    s.add_argument("--host")
    s.add_argument("--port", type=int)
    s.add_argument("--preload", action="store_true", help="load Whisper before serving")
    t = sub.add_parser("token", help="show pairing details")
    t.add_argument("--rotate", action="store_true", help="make a new token (re-pair phones)")
    sub.add_parser("doctor", help="check the setup")
    args = parser.parse_args(argv)
    if args.command in (None, "serve"):
        if args.command is None:
            args = s.parse_args([])
        serve(args)
        return 0
    if args.command == "token":
        settings = load_settings()
        if args.rotate:
            settings.token = new_token()
            save_settings(settings)
        print_pairing(settings)
        return 0
    if args.command == "doctor":
        return doctor(args)
    return 1


if __name__ == "__main__":
    sys.exit(main())
