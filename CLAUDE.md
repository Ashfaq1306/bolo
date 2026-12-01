# Bolo: notes for Claude and contributors

Bangla-first voice/chat personal assistant. Flutter app in `app/`, Firebase backend in `functions/`, docs in `docs/`.

## Read first
- Architecture: `docs/04-system-architecture.md`, then the newer decisions in `docs/adr/` (ADR-10..12 supersede parts of docs/04).
- Current state and migration plan: `docs/13-phase0-guest-data-audit.md`.
- Roadmap and phases: `docs/10-milestones.md`. Open decisions: `docs/11` § 11.3–11.5.
- Assistant, voice, languages, AI design: `docs/14-assistant-conversation-and-voice.md` (+ proposed ADR-13).

## Toolchain
- Flutter **3.47.7** (pinned in `.github/workflows/ci.yml`), Java 21, Node 22.
- Don't commit `pubspec.lock` changes caused by a different local Flutter version. If your default `flutter` is newer, install 3.47.7 next to it (`git clone -b 3.47.7 --depth 1 https://github.com/flutter/flutter.git ~/flutter-3.47.7`) and use that.
- Drift code generation (only `lib/data/`): `dart run build_runner build`. Commit the generated `*.g.dart`; CI doesn't run the generator.
- Checks: `flutter analyze`, `flutter test` (in `app/`); `npm test`, `npm run test:rules` (in `functions/`).
- AI keyboard / reply help (docs/16): `uv run pytest -q` and `uv run ruff check .` (in `server/`); `./gradlew :app:testDebugUnitTest` (in `app/android/`, after one `flutter build apk --config-only`).

## Rules that must not be broken
- **AI only proposes.** Records are written only by app code after validation and an explicit user tap (`CommandSaver(userConfirmed: true)`). Money always needs Confirm.
- **Guest data is local-only** (ADR-11; Phase 1 implements it: `DriftRecordsRepository`, `app/lib/data/`). Don't add features that make guests depend on Firestore, and don't add "sign in to an existing account" or tighten Firestore rules before the guest migration (docs/13 § 11) has shipped.
- Money is integer poisha (minor units). Time logic goes through `DhakaTime`.
- **App language ≠ speaking language ≠ reply language** (docs/14 § 14.1). The UI language has one source of truth, `localeProvider`; every language control writes it. Never bind a UI-language button to `speechLocaleProvider`.
- Keep the user's original transcript; transcript rewrites must preserve meaning (`transcript_normalizer.dart`). Record questions are answered from local data (`query_records`), never by an AI.
- The AI function is called only in builds with `--dart-define=BOLO_AI_BACKEND=true`; no AI provider is connected to `ConversationalAi` without approval.
- The code isn't `dart format`-clean: don't reformat files you only partly change.
- **Held-out sets** (`test/fixtures/assistant_commands_heldout*.json`) are never tuned on or edited after scoring; tune on the tuning set or `debt_dev.json`, and write the next held-out set before tuning. Set 4 is frozen (SHA-256 in docs/14 § 14.14).
- **Debts:** never guess the direction. Unclear → `add_ledger` (the user chooses); negated → no record. See `debt_direction.dart`.
- Nothing may be sent to an external service (web search, future AI) without the user's consent and the gates in docs/14 § 14.5/14.12; guest cloud AI stays off (`guestCloudAiApproved = false`).
- Don't use `ref` in a widget's `dispose()` (Riverpod 3 throws); read what you need while mounted.
- Riverpod without code generation; feature-first folders under `app/lib/features/`.
- Never log user text, transcripts, audio or secrets. The Anthropic key lives only in Secret Manager.
- `bolo-bd` is the **development** project (ADR-12). No deploys (rules, functions, config), no billing/Blaze changes, no Firebase project creation, no anonymous-account cleanup without explicit approval.
- Don't delete or modify existing Firestore user data without an approved migration plan.
- **Keyboard and reply help (docs/16):** text leaves the phone only on the user's tap and only to the user's paired PC; never in password/PIN/OTP fields or private apps (`SecureFieldPolicy`); OTPs/passwords/cards are never sent, stored or suggested (`SensitiveText.kt` + `server/.../safety.py`, keep both in sync); chat messages are untrusted data in prompts; nothing is sent to WhatsApp without Send + confirmation; the emergency stop must keep switching off mic, AI, reply help and the wake word.
