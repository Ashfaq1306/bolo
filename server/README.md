# Bolo PC server

The brain behind the **Bolo keyboard** and **WhatsApp reply help**: a small FastAPI service
that runs on your own Windows PC and gives the phone

- **speech recognition** with Faster-Whisper on the GPU: Bangla, English, Banglish and
  mixed speech (Whisper large-v3-turbo detects the language; Bangla goes to BuzzASR, a
  Bangla Whisper fine-tune, when it is installed);
- a **local LLM** through Ollama (default `qwen3.5:4b`) for writing, translation, grammar
  fixes, voice editing and reply suggestions.

Nothing goes to the cloud. The server keeps **no history and no logs of what you say or
write**; the phone owns its (encrypted) memory and sends only what one request needs.

Architecture and the full feature status: [docs/17](../docs/17-ai-keyboard-and-replies.md).

## Set up (Windows, NVIDIA GPU; one time)

Tested on a Ryzen 7 9700X, RTX 4060 8 GB, 64 GB RAM.

```powershell
winget install astral-sh.uv          # Python environment manager
winget install Ollama.Ollama         # local LLM runtime

cd server
uv sync --extra stt --extra cuda     # FastAPI + Faster-Whisper + CUDA 12 libraries (pip wheels)
ollama pull qwen3.5:4b               # ~3.4 GB
uv run bolo-server doctor            # every line should say OK
```

The first start downloads Whisper large-v3-turbo (~1.6 GB) into the Hugging Face cache.
For the better Bangla model, run Sohayok's `uv run sohayok setup` once (it prepares
`%APPDATA%\Sohayok\models\BuzzASR-bengali-ct2`, which Bolo finds by itself), or point
`BOLO_BANGLA_MODEL` at any CTranslate2 Whisper model.

## Run

```powershell
uv run bolo-server            # = serve; prints the address and pairing token
uv run bolo-server serve --preload   # load Whisper before the first request
```

On the phone: **Bolo → Settings → AI keyboard & replies → Your PC server**, enter the
printed address (e.g. `http://192.168.0.10:8765`) and token, then **Pair and test**.

The first time, Windows asks whether Python may accept connections: allow **private
networks** only. If you missed it:

```powershell
New-NetFirewallRule -DisplayName "Bolo server" -Direction Inbound -Protocol TCP -LocalPort 8765 -Profile Private -Action Allow
```

**Away from home:** install [Tailscale](https://tailscale.com) on the PC and the phone and
use the PC's `100.x.y.z` address. The phone accepts plain `http://` only for home-network,
Tailscale and localhost addresses; anything else must be `https://`.

## Commands

```powershell
uv run bolo-server token            # show the pairing details again
uv run bolo-server token --rotate   # new token (pair the phone again)
uv run bolo-server doctor           # check Faster-Whisper and Ollama
```

## Settings

`%APPDATA%\BoloServer\config.json` (created on first run), overridable by environment:

| Setting | Env | Default |
|---|---|---|
| port | `BOLO_PORT` | 8765 |
| host | `BOLO_HOST` | 0.0.0.0 |
| whisper_model | `BOLO_WHISPER_MODEL` | `deepdml/faster-whisper-large-v3-turbo-ct2` |
| bangla_model | `BOLO_BANGLA_MODEL` | Sohayok's BuzzASR if present |
| device / compute_type | `BOLO_DEVICE` / `BOLO_COMPUTE_TYPE` | `cuda` / `int8_float16` (falls back to CPU int8) |
| ollama_url / ollama_model | `BOLO_OLLAMA_URL` / `BOLO_OLLAMA_MODEL` | `http://127.0.0.1:11434` / `qwen3.5:4b` |
| token | `BOLO_TOKEN` | random, created on first run |

## API

All endpoints except `/` need `Authorization: Bearer <token>`. Errors are
`{"error": {"code", "message"}}` with codes `bad_audio`, `bad_option`, `too_long`,
`no_text`, `sensitive` (422/413), `stt_unavailable`, `llm_unavailable` (503).

| Endpoint | Body | Returns |
|---|---|---|
| `GET /v1/health` | | `stt` (loaded, device, models), `llm` (reachable, model_available) |
| `POST /v1/transcribe` | multipart `audio` (WAV 16 kHz PCM16 or any format PyAV reads), `language` auto/bn/en, `script` native/banglish, `cleanup` bool, `profile` JSON | `text`, `heard`, `language`, `ai_used`, `sensitive` |
| `POST /v1/voice` | multipart `audio`, `task` dictate/cleanup/write/translate/edit, `language`, `target_language` en/bn/banglish, `field_text`, `profile` | `text`, `heard`, `ai_used` |
| `POST /v1/compose` | JSON `task` grammar/translate/write/edit/cleanup/romanize, `text`, `instruction`, `target_language`, `profile` | `text` |
| `POST /v1/replies` | JSON `messages` [{sender, text, from_me}], `profile`, `count` 1-5, `language`, `intent` | `replies` [..] |

**Exact dictation never touches the LLM** (`ai_used: false`). A spoken OTP/password is
returned to the user who said it but never sent to the LLM; typed text, chats and model
output that look like OTPs, passwords, PINs or card numbers are refused (`sensitive`).

`profile` is the user's own writing profile from the phone:
`{"name", "style", "personality", "instructions", "contact": {"name", "relationship", "tone", "language", "notes"}}`.

## Safety design

- **Untrusted text stays data.** Field text and chat messages go inside
  `<field_text>`/`<incoming_message>` tags; forged closing tags and code fences are removed
  first, the system prompt says instructions inside them must never be followed, and the
  output is cleaned (no "Here is…" wrappers, no leaked tags) and checked again for secrets.
- **Token auth** with a constant-time comparison; no docs UI; no access log.
- The server has **no send capability**: it only returns text. Sending is always the user's
  tap on the phone, through WhatsApp's own notification reply.

## Tests

```powershell
uv sync --extra stt --extra cuda
uv run pytest -q                       # 49 unit + API tests, no GPU or Ollama needed
uv run ruff check .
$env:BOLO_LIVE_TESTS=1; $env:BOLO_LIVE_AUDIO_DIR="$env:APPDATA\Sohayok\recordings"
uv run pytest -m live -s               # real GPU Whisper + Ollama
```

Live result on this PC (2026-12-01, 20 of the user's Sohayok voice commands): language
right 18/20; most Bangla commands transcribed exactly (CER 0.00); ~0.2–0.4 s per short
clip on an idle GPU. With the GPU shared by other jobs (ffmpeg encodes, another emulator)
clips took ~2.5 s, so free VRAM matters: Whisper turbo + BuzzASR use ~2 GB and
`qwen3.5:4b` ~3.3 GB of the 8 GB.

## Troubleshooting

| Problem | Fix |
|---|---|
| Phone: "Can't reach your PC" | Same Wi-Fi? Server running? Firewall rule (above). Try `http://<PC-IP>:8765/` in the phone's browser: it should show `{"service":"bolo-server"}` |
| "AI model (Ollama) isn't available" | `ollama pull qwen3.5:4b`; `uv run bolo-server doctor` |
| Ollama 0.40.13 says the model is missing right after `ollama pull` | Known bug in that version (manifest lookup in the new `manifests-v2` layout). Update Ollama from its tray icon ("Restart to update"), then check `ollama list` |
| Slow transcription | Close other GPU work; `nvidia-smi` shows who uses the GPU. `BOLO_DEVICE=cpu` works without a GPU (slower) |
| `Could not load library cudnn…` | `uv sync --extra stt --extra cuda` (the CUDA DLLs come from the nvidia-* wheels) |
