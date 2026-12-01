# Bolo assistant architecture

How a sentence becomes an action on the phone. This page covers the **assistant** (v1.2, roadmap Phase 4). The v1.3 work (language fix, transcript preparation, conversation context, own-records questions, AI interface) is detailed in [docs/14](docs/14-assistant-conversation-and-voice.md); its pipeline supersedes the "CaptureController.submit()" steps below. The records side (Drift database, sync, migration) is in [docs/04](docs/04-system-architecture.md) and [docs/adr](docs/adr/README.md).

## Audit summary (2026-11-30)

What the existing code had, and what was weak before v1.2:

| Area | Before v1.2 | Problem | v1.2 |
|---|---|---|---|
| App | Flutter 3.47.7 + Riverpod, Kotlin bridge (`MainActivity.kt`), Drift DB (Phase 1) | — | kept |
| Wake word | Vosk offline foreground service, custom English name (v1.1) | only testable on a real phone | kept; documented limits |
| Phone actions | call / play / open, decided by the **cloud AI first** | every action waited for a function that isn't deployed; offline, actions were parked in the Inbox instead of running | actions are recognised **on the phone first** |
| Action safety | per-feature code | no common rules for risk, unlock, confirmation, validation | typed **tool registry** |
| Conversation | one sentence → one card | no follow-up questions, no cancel, no follow-up listening | pending questions, cancel, retry, follow-up |
| Results | "opened" assumed success | nothing re-checked | torch/volume/ringer/media re-read from Android |
| Memory | — | — | contact aliases, user-controlled |

## The pipeline

```
 voice (Android recognizer) ─┐
 typed text ─────────────────┤
 wake word (Vosk service) ───┘ opens Bolo, starts listening
            │
            ▼
 prepareTranscript()                   app/lib/features/command/transcript_normalizer.dart (v1.3)
            │   original kept; "Bolo," removed; number words; "a.m."; English-in-Bangla-letters reading
            ▼
 CaptureController.submit()            app/lib/features/command/capture_controller.dart
   1. a question is pending?  → fillSlot() → same ToolCall, one detail more
   2. a record question / a correction of the last card (v1.3, conversation/follow_up.dart)
   3. routeCommand()          → ToolCall      (offline router, assistant_router.dart; incl. query_records)
   4. otherwise               → CommandService (on-device parser by default; AI function with BOLO_AI_BACKEND)
   5. ConversationalAi (none connected) → web search for questions / honest "didn't understand"
            │                                   → ParsedCommand → confirmation card → Drift
            ▼  (ToolCall, via CaptureState.toolCall)
 runTool()                                    app/lib/features/assistant/tools/run_tool.dart
   validate (ToolRegistry) → ask for a missing detail and listen
   → unlock if the tool needs it → ToolExecutor.run()
   → say the real result → listen for a follow-up (if by voice and Bolo is still on screen)
            │
            ▼
 ToolExecutor                                 tool_executor.dart
   duplicate guard · timeout (no retries) · confirmation via ToolUi · result check
            │
            ▼
 ToolBridge ("bolo/device" MethodChannel)    tool_bridge.dart
            │
            ▼
 DeviceTools.kt / MainActivity.kt            official Android APIs and documented intents
   torch, volume, ringer, battery, storage, media keys       (done by Bolo)
   Clock, Maps, search, camera, Messages, WhatsApp, email   (handed to that app)
```

### Why phone actions are routed on the phone

Phone actions are short and predictable ("torch jalao", "alarm 6 tay"). Doing them on the phone makes them instant, free, private (nothing leaves the phone) and working offline. Sentences the router doesn't recognise keep going to the AI path, which will also be allowed to propose `ToolCall`s once the AI backend is deployed (see [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md)). Both paths end at the same registry, so the AI can never do something the registry doesn't allow.

## The tool registry

`tool_types.dart` + `tool_catalog.dart`. Each tool declares:

| Field | Meaning |
|---|---|
| `id`, `description` | e.g. `send_message` |
| `args` | name → type (text / whole number / yes-no), required, allowed values, min/max, max length |
| `risk` | `low` (flashlight…), `communication` (call, SMS, WhatsApp, email), `sensitive` (money, passwords: never run) |
| `confirm` | `always` for communication tools |
| `needsUnlock` | over the lock screen the user must unlock first |
| `permissions` | what Android may ask, documented in the capability matrix |
| `timeout` | device tools only; on timeout nothing is retried |

`ToolRegistry.validate()` rejects unknown tools, unknown arguments, wrong types and out-of-range values. Control flags (`_cancel`, `_retry`) are stripped before validation.

## Honest results

`ToolResult.status` is chosen from what Android reported:

- `done`: Android confirmed it. Where possible Bolo re-reads the state (torch callback, volume level, ringer mode, "is music playing").
- `handedOff`: another app got the job (Clock, Maps, WhatsApp, Gmail). For messages the reply always says the user must tap Send.
- `needsUser`, `unsupported`, `cancelled`, `failed`: said plainly, with the reason (e.g. "Android doesn't let apps switch Wi-Fi on, so I opened it").

## Conversation and state

The assistant's state is currently spread over a few objects (a single explicit state machine is planned):

| Spec state | Where it lives today |
|---|---|
| Disabled / Idle | hands-free switch; `CapturePhase.idle` |
| WakeWordDetected | `onWake` from `MainActivity` → `HomeShell._onWake` |
| Listening / Transcribing | `CapturePhase.listening` (`SpeechService`) |
| Understanding | `CapturePhase.thinking` (AI) or the synchronous router |
| AwaitingAnswer | `CaptureState.pending` (`PendingQuestion`) |
| AwaitingConfirmation | `VoiceConfirmSheet`, `CallSheet`, `EmailDraftSheet` |
| Executing | `ToolExecutor.run` |
| Speaking | `VoiceReplyService.speaking` (the wake listener is paused) |
| Error | `CaptureMessage` / `ToolResult` message |

Rules: one question at a time; an unanswered question is dropped when the listening session ends, so it can't swallow a later command; "থাক / বাদ দাও / cancel / no" cancels; an unclear answer is asked once more, then the conversation ends.

## Privacy and security

- Router, tools and contact search run on the phone. Contact names and messages are not sent anywhere by Bolo; WhatsApp/SMS/email apps send them only after the user taps Send.
- Contact aliases (`ContactAliasStore`, shown in Settings → Memory) are app-private, visible and deletable. They only map a word to a contact; they are **not** general personal memory, which is a future, consent-based design (docs/14 § 14.7).
- Never logged: transcripts, message text, numbers (only method names on errors).
- Sensitive requests (money transfer, password, OTP) are recognised only to refuse them. Voice is never treated as authentication.
- New Android permissions in v1.2 are both "normal" (no dialog): `SET_ALARM`, `ACCESS_NOTIFICATION_POLICY`. No SMS, call-log, accessibility or "all access" permissions.

## Files

| File | Role |
|---|---|
| `lib/features/assistant/tools/tool_types.dart` | ToolSpec, ToolCall, ToolResult, ToolRegistry (validation) |
| `lib/features/assistant/tools/tool_catalog.dart` | the list of tools |
| `lib/features/assistant/tools/assistant_router.dart` | offline router, slot filling, durations, calculator |
| `lib/features/assistant/tools/tool_executor.dart` | runs tools, checks results, duplicate guard |
| `lib/features/assistant/tools/run_tool.dart` | conversation step, unlock, sheets (confirm, contact picker, email draft) |
| `lib/features/assistant/tools/tool_phrases.dart` | what Bolo says, in Bangla or English |
| `lib/features/assistant/tools/records_query.dart` | v1.3: questions about the user's own records, answered from local data (read-only) |
| `lib/features/assistant/conversation/` | v1.3: conversation context (in memory), corrections and follow-up questions, `ConversationalAi` interface |
| `lib/features/command/transcript_normalizer.dart` | v1.3: transcript preparation (original kept) |
| `lib/features/command/debt_direction.dart` | v1.3: who owes whom, repayments, negation; unclear → `add_ledger` (asks) |
| `lib/features/assistant/unlock_gate.dart` | v1.3: fail-closed unlock checks used by the executor, the saver and the UI |
| `lib/features/reminders/reminder_occurrence.dart` | v1.3: when repeating reminders actually ring |
| `lib/features/settings/language_defaults.dart` | v1.3: first-launch speaking language + one-time language choice |
| `lib/features/assistant/tools/email_draft.dart` | on-phone email draft (no AI) |
| `lib/features/assistant/memory/` | contact aliases + Settings → Memory |
| `android/.../DeviceTools.kt` | native tool methods |
| `test/assistant_tools_test.dart`, `test/conversation_test.dart`, `test/fixtures/assistant_commands*.json` | tests and the command datasets |
