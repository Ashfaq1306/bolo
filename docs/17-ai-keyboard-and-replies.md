# 17. AI keyboard, voice dictation and WhatsApp reply help

Status: **implemented on branch `feature/ai-keyboard-communication` (2026-12-01)**, unit-
and integration-tested on the PC, and **partly tested on a Galaxy A12** (2026-12-02; see
[DEV_CHECKLIST.md](../DEV_CHECKLIST.md)).

This extends Bolo from an in-app assistant into a system-wide communication assistant:

1. **Bolo keyboard**: a native `InputMethodService` that works in every app: English and
   Bangla layouts, voice dictation inserted at the cursor, AI writing, translation, grammar
   fixes and voice editing, with one-tap undo.
2. **PC server** (`server/`): Faster-Whisper on the user's GPU for speech and a local LLM
   (Ollama) for writing, on the user's own Windows PC. No cloud.
3. **WhatsApp reply help**: a `NotificationListenerService` that offers reply suggestions;
   the user edits and approves every reply, which is sent through WhatsApp's own
   notification Reply action.
4. **Encrypted conversation memory**, **personal writing profile**, **per-contact
   preferences and exclusions**, **private apps**, and an **emergency stop**.

## 17.1 Audit (what existed, what was reused)

| Area | Before | Now |
|---|---|---|
| App | Flutter 3.47.7 + Riverpod, Kotlin bridge (`bolo/device`), Drift DB, offline router, tool registry (v1.3) | unchanged; one new settings card and screen |
| Speech | Android `SpeechRecognizer` inside Bolo only | + Faster-Whisper on the PC, in any app through the keyboard; Android recognizer kept as the offline fallback |
| Wake word | Vosk foreground service, custom name (v1.1) | unchanged; the emergency stop also stops it |
| AI | none connected (`ConversationalAi` interface; CLAUDE.md gate) | a **local** LLM on the user's own PC, used only by the keyboard and reply help, only on the user's tap. `ConversationalAi`, records and the Cloud Function are untouched |
| WhatsApp | click-to-chat with the user tapping Send (v1.2) | + notification reply suggestions (plan step 3) |
| Reused from Sohayok | — | its tested Bangla/English language rule, hallucination filters and BuzzASR loading (`server/stt.py`), its Ollama client pattern |

## 17.2 Architecture

```
 PHONE (Android, one APK)                                      PC (Windows, RTX 4060)
 ┌──────────────────────────────────────────────┐             ┌──────────────────────────────┐
 │ BoloKeyboardService (InputMethodService)     │  HTTP + token │ bolo-server (FastAPI)       │
 │  keys EN/BN/symbols → InputConnection        │  LAN/Tailscale│  /v1/transcribe  ──► Whisper │
 │  🎤 VoiceRecorder (16 kHz, silence end) ─────┼──────────────►│  /v1/voice           turbo + │
 │  AI tools: Fix ✓, অ⇄A, voice edit, ↶ undo    │◄──────────────┤  /v1/compose         BuzzASR │
 │  SecureFieldPolicy (password/PIN/OTP/private)│               │  /v1/replies     ──► Ollama  │
 │  fallback: Android SpeechRecognizer          │               │  /v1/health        qwen3.5:4b│
 ├──────────────────────────────────────────────┤               │  safety.py: secrets refused, │
 │ BoloNotificationListener (WhatsApp only)     │               │  untrusted text as data      │
 │  → LiveChats (reply action, RAM only)        │               └──────────────────────────────┘
 │  → ConversationMemory (AES-GCM, Keystore)    │
 │  → ReplyNotifier: silent "Suggest a reply"   │
 │ ReplyReviewActivity: suggestions → edit →    │
 │  Send + confirm → WhatsApp RemoteInput       │
 ├──────────────────────────────────────────────┤
 │ AiSettings (prefs; token/profile/contacts    │
 │  encrypted) ◄── AiChannel "bolo/ai" ◄── Flutter AiKeyboardScreen
 └──────────────────────────────────────────────┘
```

Native code owns everything that must run without Flutter (the keyboard and the listener
run in the app process without the Flutter engine). Flutter is the settings UI.

### Files

| File | Role |
|---|---|
| `app/android/.../ai/SensitiveText.kt` | OTP/password/PIN/card detection (Bangla + English, Bangla digits, Luhn) |
| `ai/SecureFieldPolicy.kt` | what the keyboard may do in the focused field |
| `ai/BoloServerClient.kt` | HTTP client, multipart, error mapping, LAN-only `http://` rule (`ServerUrl`) |
| `ai/Audio.kt` | WAV encoder, adaptive `SilenceDetector` |
| `ai/SecureStore.kt` | AES-256-GCM with an Android Keystore key |
| `ai/AiSettings.kt` | settings shared by keyboard, listener and Flutter |
| `ai/ConversationMemory.kt` | encrypted chat memory: retention, caps, delete one/all |
| `ai/Personalization.kt` | writing profile + contact preferences/exclusions → request profile |
| `ai/AiChannel.kt` | `bolo/ai` method channel for the Flutter screen |
| `keyboard/BoloKeyboardService.kt` | the IME: keys, voice, AI tools, undo, emergency stop |
| `keyboard/KeyboardUi.kt`, `KeyboardLayouts.kt`, `KeyboardText.kt`, `VoiceCapture.kt`, `MicPermissionActivity.kt` | views, layouts (EN, symbols, Bangla consonant/vowel pages), bilingual messages, recorder + phone fallback, mic permission |
| `comms/BoloNotificationListener.kt`, `MessageExtraction.kt`, `ReplyNotifier.kt`, `ReplyReviewActivity.kt` | WhatsApp reply help |
| `app/lib/features/communication/` | Flutter bridge, models, settings screen |
| `server/src/bolo_server/` | `app.py` API, `stt.py`, `llm.py`, `tasks.py` prompts, `safety.py`, `audio.py`, `cli.py` |

## 17.3 Keyboard behaviour

| Action | What happens |
|---|---|
| Typing | English QWERTY (long-press top row for digits; auto-capitalisation), symbols (2 pages), Bangla (consonants page; `কার` key → vowels, kar signs, hasanta, Bangla digits). `বাং`/`EN` switches; long-press space or the language key opens Android's keyboard picker |
| 🎤 Dictate (default) | Records until 1.8 s of quiet after speech (adaptive noise floor), 8 s with no speech, 60 s max, or ■. Whisper detects Bangla vs English; the exact words are inserted with correct spacing. No LLM |
| Mode chip | Cycles **Dictate → ✨ Write → Translate → ✎ Voice edit** |
| ✨ Write | "boss ke bolo ami aj ektu deri te ashbo" → a finished message in the user's style |
| Translate | Speech → text in the target language (EN / বাংলা / Banglish) |
| ✎ Voice edit | "make it more formal", "change Friday to Saturday" applied to the selection or the whole field |
| Fix ✓ / অ⇄A | Grammar fix / translation of the selection, or the whole field |
| ↶ | Restores the text before the last AI change (only if the text is still what the AI wrote) |
| ⏻ | Emergency stop (below) |
| PC unreachable | Status says why; dictation switches to the phone's recognizer for 60 s (on-device where available); AI modes say they need the PC |

Results that arrive after the field changed, the keyboard closed or the user cancelled are
dropped (generation counter), and replacements check that the field still holds the text
that was sent.

## 17.4 Privacy and security

| Rule | Where enforced |
|---|---|
| Password, visible-password, web-password, numeric-PIN fields: keys type, but mic and AI are off and the field is never read | `SecureFieldPolicy` (input type) |
| Fields whose hint/autofill hint says OTP, PIN, password, CVV, verification code (Bangla and English) | `SecureFieldPolicy` (hint) |
| Private apps (default: bKash, Nagad, Rocket, Upay, authenticators, password managers; user-editable) | `SecureFieldPolicy` (package) |
| OTPs, passwords, PINs, card numbers never sent to the LLM, stored or suggested | `SensitiveText.kt` on the phone, `safety.py` on the PC, on input and output |
| Text leaves the phone only on the user's tap (🎤, Fix, Translate, "Suggest replies") and only to the paired PC | keyboard/listener code paths; no background requests |
| Incoming messages are untrusted data, never instructions | tagged and sanitised in prompts; explicit system rule; output validation; the server cannot send anything |
| Nothing sent to WhatsApp without the user | review screen → Send → confirmation dialog → RemoteInput |
| Excluded contacts: not read, not remembered, not helped | listener checks before anything; excluding deletes their memory |
| Memory encrypted at rest | AES-256-GCM, Keystore key; lost key = data deleted; `allowBackup=false` |
| Memory limits and deletion | retention 1–30 days (default 7), 40 messages × 50 chats, delete one/all, switching memory off deletes it |
| No logging of text/audio | keyboard and server never log content; server has no access log |
| Pairing token | random 32-char token, Keystore-encrypted on the phone, write-only through the channel, constant-time check, rotatable |
| Transport | `http://` only to private/LAN/Tailscale/localhost addresses (enforced in code); `https://` otherwise. On home Wi-Fi the LAN traffic is not encrypted; use Tailscale (WireGuard) when that matters |
| Emergency stop | one tap (keyboard ⏻ or Settings): mic, AI, reply help, wake word off; active reply notifications cleared; re-enabled only from Bolo settings |

Platform rules respected: the keyboard and reply help use no Accessibility service and don't read other apps' screens (Bolo's separate, opt-in v1.4 "screen control" does, only when asked: docs/03, docs/16 § 16.13), no
`SEND_SMS`, no automated WhatsApp sending, no bypass of `FLAG_SECURE`, notification access
granted by the user in Android settings, microphone permission asked through Android.

## 17.5 Status: completed, experimental, unsupported

| Feature | Status |
|---|---|
| PC server: health, transcribe, voice tasks, compose, replies, token auth, limits, error codes | ✅ Completed: 49 unit/API tests; live GPU test on 20 real recordings |
| Bangla/English detection + BuzzASR Bangla + exact dictation | ✅ Completed (PC): language 18/20 on the user's recordings |
| Kotlin core: secure fields, secrets, URL rule, WAV, silence detection, client, memory, personalization, layouts | ✅ Completed: 38 JVM unit tests + 3 live client↔server tests |
| Flutter settings screen (pairing, steps, voice options, style, people, reply help, memory, private apps, stop) | ✅ Completed: 10 widget tests; full app suite 337/337 |
| Keyboard on a real phone (typing, voice, AI tools, undo, secure fields) | 🧪 Experimental. **Tested on a Galaxy A12 (Android 12), 2026-12-02:** EN + BN typing, password-field lock, emergency stop/resume, pairing over Wi-Fi, dictation reaching the GPU server and inserted into another app. Not yet: dictation accuracy with a real voice, AI tools (LLM), undo |
| WhatsApp reply help (listener, suggestions, RemoteInput send) | 🧪 Experimental: needs a phone with WhatsApp; WhatsApp may change its notifications |
| Writing, translation, grammar, voice edit, reply suggestions (LLM) | 🧪 Experimental: wired and tested with a mocked LLM; on this PC Ollama 0.40.13 failed to load the pulled model (see server README) so live LLM output is not yet verified |
| Banglish output from Bangla speech | 🧪 Experimental (LLM romanisation) |
| Mixed Bangla-English in one sentence | 🟡 Partial: one language is detected per recording; BuzzASR writes English words in Bangla script ("মিটিং") |
| Wake word | ✅ Existing (v1.1 Vosk) and stopped by the emergency stop. ⛔ Waking the **keyboard** by voice: Android doesn't let an IME listen while hidden |
| Sending WhatsApp messages the user didn't confirm | ⛔ Unsupported by design |
| Pressing Send for a message the user confirmed in Bolo (v1.9.4, founder's decision) | 🧪 With Screen control on. WhatsApp offers no official way and Google Play restricts what accessibility services may do: **review before a Play release** |
| Reading other messengers (Messenger, Telegram, SMS) | ⏳ Not yet (WhatsApp and WhatsApp Business only) |
| Reply if WhatsApp's notification is gone | 🟡 Text copied + chat opened; the user pastes and sends |
| Speech on the phone without the PC | 🟡 Android's recognizer (exact dictation only; quality varies by phone) |

## 17.6 How to try it

1. PC: follow [server/README.md](../server/README.md) and run `uv run bolo-server`.
2. Phone: install the build, open **Settings → AI keyboard & replies**, pair with the
   address and token, then follow the three keyboard steps.
3. Open any app, tap a text field, switch to Bolo keyboard, tap 🎤 and speak.
4. For reply help: switch it on, grant notification access, and wait for a WhatsApp message.

## 17.7 Tests

| Suite | Command | Count |
|---|---|---|
| Server unit + API | `cd server; uv run pytest -q` | 49 |
| Server live (GPU + Ollama) | `$env:BOLO_LIVE_TESTS=1; uv run pytest -m live -s` | 2 |
| Kotlin JVM unit | `cd app/android; ./gradlew :app:testDebugUnitTest` | 38 |
| Kotlin client ↔ live server | `BOLO_LIVE_URL=… BOLO_LIVE_TOKEN=… ./gradlew :app:testDebugUnitTest --tests '*LiveServer*'` | 3 |
| Flutter | `cd app; flutter test` (new: `test/ai_keyboard_test.dart`) | 337 (10 new) |
