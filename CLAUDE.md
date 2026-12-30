# Bolo: notes for Claude and contributors

Bangla-first voice/chat personal assistant. Flutter app in `app/`, Firebase backend in `functions/`, docs in `docs/`.

## Read first
- Architecture: `docs/04-system-architecture.md`, then the newer decisions in `docs/adr/` (ADR-10..12 supersede parts of docs/04).
- Current state and migration plan: `docs/13-phase0-guest-data-audit.md`.
- Roadmap and phases: `docs/10-milestones.md`. Open decisions: `docs/11` § 11.3–11.5.
- Assistant, voice, languages, AI design: `docs/14-assistant-conversation-and-voice.md` (+ proposed ADR-13).
- Product structure (Home/Plan/Finance/Explore/You) and the capability registry: `docs/16-product-structure-and-capabilities.md`.
- Ecosystem: audit `docs/30`, Bolo Home device architecture (proposal, nothing built) `docs/31`, design system `docs/32`, **working roadmap `docs/33`**, multi-device foundation `docs/38` (design only, builds on `docs/34`). Security and privacy review with the database encryption proposal: `docs/40`; its prototype (`prototypes/db_encryption/`, not in the app): `docs/42`.

## Toolchain
- Flutter **3.47.7** (pinned in `.github/workflows/ci.yml`), Java 21, Node 22.
- Don't commit `pubspec.lock` changes caused by a different local Flutter version. If your default `flutter` is newer, install 3.47.7 next to it (`git clone -b 3.47.7 --depth 1 https://github.com/flutter/flutter.git ~/flutter-3.47.7`) and use that.
- Drift code generation (only `lib/data/`): `dart run build_runner build`. Commit the generated `*.g.dart`; CI doesn't run the generator.
- Checks: `flutter analyze`, `flutter test` (in `app/`); `npm test`, `npm run test:rules` (in `functions/`).
- `assistantChat` (v1.9, not deployed) gets its tool list from `functions/src/chat/tool_contract.ts`, generated from the app's registry: after changing `aiProposableTools` or their args, run `BOLO_WRITE_CONTRACT=1 flutter test test/tool_contract_test.dart`.
- AI keyboard / reply help (docs/17): `uv run pytest -q` and `uv run ruff check .` (in `server/`); `./gradlew :app:testDebugUnitTest` (in `app/android/`, after one `flutter build apk --config-only`).

## Rules that must not be broken
- **AI only proposes.** Records are written only by app code after validation and an explicit user tap (`CommandSaver(userConfirmed: true)`). Money always needs Confirm.
- **Guest data is local-only** (ADR-11; Phase 1 implements it: `DriftRecordsRepository`, `app/lib/data/`). Don't add features that make guests depend on Firestore, and don't add "sign in to an existing account" or tighten Firestore rules before the guest migration (docs/13 § 11) has shipped.
- Money is integer poisha (minor units). Time logic goes through `DhakaTime`.
- **App language ≠ speaking language ≠ reply language** (docs/14 § 14.1). The UI language has one source of truth, `localeProvider`; every language control writes it. Never bind a UI-language button to `speechLocaleProvider`.
- Keep the user's original transcript; transcript rewrites must preserve meaning (`transcript_normalizer.dart`). Record questions are answered from local data (`query_records`), never by an AI.
- The AI function is called only in builds with `--dart-define=BOLO_AI_BACKEND=true`; no AI provider is connected to `ConversationalAi` without approval.
- The code isn't `dart format`-clean: don't reformat files you only partly change.
- **Held-out sets** (`test/fixtures/assistant_commands_heldout*.json`) are never tuned on or edited after scoring; tune on the tuning set or `debt_dev.json`, and write the next held-out set before tuning. Sets 4–10 are frozen (SHA-256 in docs/14 § 14.14/§ 14.20/§ 14.23 and PROGRESS.md: v1.3.0, Plan v2, Finance v2, Budgets and savings, v1.4.0, v1.5.0).
- **Debts:** never guess the direction. Unclear → `add_ledger` (the user chooses); negated → no record. See `debt_direction.dart`.
- Nothing may be sent to an external service (web search, future AI) without the user's consent and the gates in docs/14 § 14.5/14.12; guest cloud AI stays off (`guestCloudAiApproved = false`).
- Online answers (weather from Open-Meteo, Wikipedia) send only a city's coordinates or a topic, and only after the user turned "Online answers" on (one-time consent, needs an unlocked phone; docs/14 § 14.19). Never send records, contacts, names or history to them.
- Budgets and savings (`budgets`, `savings_goals`, `savings_deposits`, schema 4) are local-only too; writes go through `BudgetsSavings` with `userConfirmed: true` from a tap and an unlocked phone. Bolo never moves real money and a budget never blocks spending.
- Income and debt-payment history (`incomes`, `ledger_payments`, schema 3) are local-only like notes. A ledger entry's amount is what is **still owed**: a part-payment lowers it through `CommandSaver` (never more than is owed) and adds a payment row.
- Notes (`notes` table, schema 2) are local-only for every user, registered accounts included, until registered sync; never write them to Firestore without the Phase 2 plan. Voice notes are proposed and saved only after the user taps Save.
- **Phone access (v1.4, docs/16 § 16.13):** calls, SMS, notifications, calendar, location and screen text are read only when the user asks, on the phone; never store, log or upload them, and keep their tools out of `aiProposableTools` and their answers private turns (`privatePhoneTools`). OTP/PIN/password/card text is dropped natively (`SensitiveText`). Screen control never touches private apps, Android settings/permission screens, password fields, or send/pay/confirm/delete/allow/sign-in buttons (`riskyLabel` in Kotlin, `riskyTapLabel` in Dart: keep them in sync). **One exception (v1.9.4, founder's decision):** `pressSend` presses Send once for a WhatsApp message or SMS right after the user confirmed its words and receiver; `SendRules.kt` must see exactly those words, that chat and one Send button, or the user taps it. Every tap, call-back and location share is confirmed. Money SMS only proposes cards.
- **Capability status lives only in `features/shell/feature_registry.dart`.** Never hard-code "Coming soon"/"Beta" labels in screens, never mark something `available` that doesn't work, and never show sample data for an unbuilt feature. Changing a status: update docs/16 § 16.5 and `CAPABILITY_MATRIX.md` too.
- **Launch:** no Firebase, network or plugin call may hold the launch screen without a time limit (`core/startup.dart`); only opening the local database has none, on purpose. A Firebase that didn't answer is *unknown*, never "nobody": don't mark `legacyChecked`, start a session or show a guest workspace to an account because of it.
- **Voice states are facts** (docs/35 § 35.2): never show listening before `micOpen`, or speaking before playback started. The logo and icons are made from `asset/Bolo_app_icon.png` by `scripts/make_icons.py` (docs/32 § 32.13); Bolo on Home (`BoloOrb`) is separate and stays as it is.
- **App lock** (`features/security/app_lock.dart`, docs/40 § 40.3): before showing personal data or acting for the user call `ensureOwner(ref.read)`, not `ensureUnlocked`; execution layers use `unlockCheckProvider`. Both check the phone and Bolo.
- **Never the opposite (v1.9.4):** "turn off X" and "don't X" must never start X (`router_v194.dart`, `test/v194_fixes_test.dart`); a new on/off command needs both directions tested. Bolo's timers are its own (`BoloTimers`); the Clock app's can't be stopped.
- **Say what really happened when saving:** `SaveResult.problem` (alarm refused, history not written) must reach the user, and one card keeps one record id so a repeat can't duplicate.
- **The microphone never opens by itself** (docs/37). Every start of listening asks `mayOpenMic` (on screen, no emergency stop) right before it. Only "Hey <name>" on its own wakes Bolo; while another app is in use a wake only shows a notification. An intent may start listening only with a `WakeTicket`. Changing the wake word list or rule: run `scripts/wake_word_eval.py` first.
- Don't use `ref` in a widget's `dispose()` (Riverpod 3 throws); read what you need while mounted.
- Riverpod without code generation; feature-first folders under `app/lib/features/`.
- Never log user text, transcripts, audio or secrets. The Anthropic key lives only in Secret Manager.
- `bolo-bd` is the **development** project (ADR-12). No deploys (rules, functions, config), no billing/Blaze changes, no Firebase project creation, no anonymous-account cleanup without explicit approval.
- Don't delete or modify existing Firestore user data without an approved migration plan.
- **Keyboard and reply help (docs/17):** text leaves the phone only on the user's tap and only to the user's paired PC; never in password/PIN/OTP fields or private apps (`SecureFieldPolicy`); OTPs/passwords/cards are never sent, stored or suggested (`SensitiveText.kt` + `server/.../safety.py`, keep both in sync); chat messages are untrusted data in prompts; nothing is sent to WhatsApp without the user's confirmation of the exact words; the emergency stop must keep switching off mic, AI, reply help and the wake word.
- **v1.5 (docs/16 § 16.14):** typing into other apps (`screen_control` `type`) is confirmed first, refuses secret boxes (`SecureFieldPolicy`), private apps, Settings and secret-looking text (`looksSecret` in Dart, `SensitiveText` in Kotlin), and never presses Send; it types the user's own words. Several actions in one sentence only for `sequenceTools` (never calls, messages or screen control). Routines never open a settings page mid-run and never set an alarm the user didn't switch on. Backups go only to a file the user picks (Android's picker), never uploaded by Bolo; restore only adds or updates (newer `updated_at` wins), never deletes, and only real column names reach SQL. Find my phone restores the alarm volume.
