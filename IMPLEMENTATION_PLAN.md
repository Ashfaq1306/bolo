# Assistant implementation plan

The order is by dependency and value: first make what exists reliable on real phones, then widen what Bolo can do. Each step needs the founders' go-ahead (docs/10 phases). Steps that need money, accounts or deploys say so.

| # | Step | Why | Needs | Size |
|---|---|---|---|---|
| ✅ 0 | **Audit + tool foundation (v1.2, this release)**: registry, offline router, conversation, 20 tools, memory, docs | Actions were waiting for an undeployed AI and had no shared safety rules | — | done |
| ✅ 0.5 | **v1.3 work (unreleased)**: language-switch fix, transcript preparation, own-records questions, corrections + follow-up questions, `ConversationalAi` interface ([docs/14](docs/14-assistant-conversation-and-voice.md)) | Normal requests ended in "didn't understand"; the language button didn't work | — | done (needs phone test) |
| ✅ 0.6 | **v1.3 finalization**: debt direction + held-out set 4, AI-readiness safeguards (F2/F4/F11/F12/F15), web-search consent, language defaults, layout audit ([PROGRESS.md](PROGRESS.md)) | Wrong debt direction in set 3; AI gates needed before any provider | — | done (needs phone test) |
| ✅ 0.7 | **Product shell (branch `feature/complete-assistant-shell`)**: Home/Plan/Finance/Explore/You, capability registry with honest statuses, Coming-soon/Needs-setup pages, "Try asking", planned-capability answers ([docs/16](docs/16-product-structure-and-capabilities.md)) | One assistant with room to grow, without pretending | — | done (needs phone check) |
| ✅ 0.8 | **Plan v2 (branch `feature/plan-v2`)**: Daily planner, Notes (schema 2), Completed; "plan my day" and notes by voice; held-out set 6 ([docs/16 § 16.10](docs/16-product-structure-and-capabilities.md)) | First real expansion inside the new shell, all on the phone | — | done (needs phone check) |
| ✅ 0.9 | **Finance v2 (branch `feature/finance-v2`)**: income (schema 3), part-payments with history, monthly reports, "how much did I earn"; held-out set 7 ([docs/16 § 16.11](docs/16-product-structure-and-capabilities.md)) | Money in and partial repayments were the biggest gaps in Finance | — | done (needs phone check) |
| ✅ 0.10 | **Budgets and savings goals (branch `feature/budgets-savings`)**: schema 4, near/over warnings, deposits with Confirm, voice with pre-fill; held-out set 8 ([docs/16 § 16.12](docs/16-product-structure-and-capabilities.md)) | The last planned Finance items except Insights | — | done (needs phone check) |
| 1 | **Physical-phone validation** (now [docs/15](docs/15-device-test-checklist.md), 27 checks, both founders' phones): wake word with 10+ real speakers, Samsung One UI then Pixel/Xiaomi; battery drain over 24 h; WhatsApp/contacts/Gmail flows (PROGRESS.md has the checklist) | Most "📱 Needs phone" items in the matrix | a phone with USB debugging | S |
| 2 | **One explicit assistant state machine** (`AssistantState` enum + EventChannel from the wake service) and a diagnostics screen (service running, mic owner, last wake, permissions) | Today the state is spread over several objects | — | M |
| 3 | **WhatsApp/SMS notifications**: NotificationListenerService (user opt-in), "read my WhatsApp messages", reply through the notification's own RemoteInput after confirmation; messages kept in memory only, never auto-reply | Most-wanted communication feature; the only official way to reply without opening the app | notification access granted by the user; Play policy declaration | M |
| 4 | **AI conversation + tool calling** (design: [docs/14 § 14.5](docs/14-assistant-conversation-and-voice.md#145-conversational-ai-architecture-and-what-it-needs); client interface done): `assistantChat` function implementing `ConversationalAi`; `parseCommand` returns a `ToolCall` (same registry, validated twice: server and phone), multi-step plans ("remind…, email…, call…") executed one by one with per-step results; AI-written email drafts; provider interface for Claude / OpenAI-compatible / Gemini | Covers phrasing the router misses (held-out 85%) and multi-task sentences | Blaze + API key + deploy approval (CLAUDE.md, ADR-12) | L |
| 5 | **VoiceInteractionService session**: Bolo as a small overlay over the current app when invoked; with the user's "use text from screen" setting, explain/translate the visible screen (never FLAG_SECURE windows, never continuous capture) | Premium assistant feel; official screen-awareness API | — | L |
| 6 | **Automatic language detection** where the recognizer supports it (Android 14+ language-detection extras), otherwise keep the bn/en switch | Fewer taps for mixed speakers | device support varies | S |
| 7 | **Bangla wake names / enrollment**: evaluate sherpa-onnx keyword spotting and small Bangla acoustic models; keep the English-vocabulary names as the fallback | Names like "নোভা" typed in Bangla | research | M |
| 8 | **Gmail API** (read, summarise, send after confirmation) | Direct email features beyond drafts | Google OAuth client, restricted-scope verification | L |
| 9 | **Hardening**: SQLCipher decision, memory retention settings, Play data-safety form, permission declarations, AAB release, crash reporting | Production readiness (M6) | founder decisions | M |

## Rules for every step

- New phone powers = new `ToolSpec` in `tool_catalog.dart` + a row in [CAPABILITY_MATRIX.md](CAPABILITY_MATRIX.md) + a test.
- Never claim success Android didn't report; never auto-send messages; never retry an outgoing action after a timeout.
- Add held-out commands *before* changing the router, and report the held-out score honestly.
