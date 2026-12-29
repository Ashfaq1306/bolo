# 30. Ecosystem audit: where Bolo stands (2026-12-29)

**Status: audit.** Checked in code at `27163eb` (`main`, same as `origin/main`), before any change of this work. Where the founder's brief or an older document disagrees with the code, the code is stated here. Read with [31](31-bolo-home-device-ecosystem-architecture.md) (device), [32](32-bolo-next-generation-design-system.md) (design) and [33](33-bolo-ecosystem-development-roadmap.md) (roadmap).

## 30.1 Brief versus repository

| The brief says | The repository says |
|---|---|
| v1.9.0, build 1.9.0+14 | ✔ `app/pubspec.yaml` |
| v1.7–v1.9 uncommitted | ✘ Committed (`c78dbf1`) and merged (PR #15). The working tree was clean |
| `bd.bolo.bolo_app`, `bolo-bd` | ✔ (`bolo-bd` is the **development** project, ADR-12) |
| Remote Config build 10 | ✘ `remoteconfig.template.json` says **11** (v1.6.0). What is live in Firebase was not checked. Not touched |
| Physical-device testing incomplete | ✔ No written phone results for v1.6 to v1.9. Gate G0 (docs/20) is still open |
| Avoid an all-blue interface | Done in v1.8 (obsidian, plum, violet), apart from the v1.9 glass orb, which still had blue folds |
| Connect the device "to the user's Bolo account" | ✘ **There is no way to create or sign in to an account in the app.** `AuthService.linkEmail` and `signInWithEmail` have no caller in the UI. Every new user is a guest |

## 30.2 Baseline checks (before any change)

| Check | Result |
|---|---|
| `flutter analyze` (3.47.7) | No issues |
| `flutter test` | **693 passed**, 0 failed |
| `npm test`, `npm run test:rules` (functions) | **Not run**: no Node on this PC. `functions/` is unchanged |
| `./gradlew :app:testDebugUnitTest` (Kotlin) | **Not run**: no Java or Android SDK on this PC. No Kotlin changed |
| `uv run pytest` (`server/`) | **Not run**: no `uv` on this PC. `server/` is unchanged |
| APK build, emulator, physical phone | **Not run** on this PC |

## 30.3 Current architecture

```
 Phone (Flutter + Kotlin, one APK)                                 Outside the phone
 ┌───────────────────────────────────────────────────┐
 │ UI: 5 tabs (Home, Plan, Finance, Explore, You)     │     PC server (server/, FastAPI)
 │ Speech in: Android SpeechRecognizer (bn or en)     │      Whisper + BuzzASR (Bangla), local LLM
 │ Wake word: Vosk service, on the phone              │ ◄──► only for the keyboard and reply help,
 │ Understanding: normalizer → router → parser (Dart) │      paired over LAN with a token
 │ Confirmation card → CommandSaver(userConfirmed)    │
 │ Records: Drift/SQLite, schema 4                    │     Firebase (bolo-bd)
 │ Speech out: Android text-to-speech                 │ ◄──► anonymous session, Remote Config,
 │ Phone tools: Kotlin bridge                         │      old registered users' Firestore data
 └───────────────────────────────────────────────────┘
        Cloud Functions parseCommand and assistantChat: written, tested, NOT deployed
```

- **Data ownership.** Guest records live only on the phone (ADR-11). Notes, income, repayments, budgets and savings are local for **everyone**. Registered accounts from before Phase 2 read and write Firestore for tasks, reminders, expenses and ledger. There is no sync engine; the `sync_state` and `rev` columns exist for a future one.
- **Conversation** is in memory only: 12 turns, gone after 5 idle minutes or a restart. "Continue on another device" has nothing stored to continue from.
- **AI.** Understanding is rules on the phone. `ConversationalAi` is off in normal builds and refuses while the phone is locked.
- **State:** Riverpod 3 without code generation, feature-first folders, about 25,500 lines of Dart (without generated code and translations) and 5,100 of Kotlin.

## 30.4 Existing features

The registry (`feature_registry.dart`) lists 79 capabilities before this work: 45 available, 2 need setup, 32 coming soon.

| Area | Working today |
|---|---|
| Assistant | Bangla, English and Banglish commands; follow-ups; corrections; record questions with time periods |
| Voice | Tap to talk, wake word, spoken replies, lock-screen privacy mode |
| Plan | Tasks, reminders, daily planner, notes, routines, completed |
| Finance | Expenses, income, debts with part-payments, budgets, savings, monthly report, insights, money SMS, receipt scan |
| Phone | Calls, SMS and WhatsApp drafts, calendar, call log, notifications, screen control, find my phone |
| Data | Encrypted-file backup and restore, theme and language settings, AI keyboard and reply help |

## 30.5 Existing UI, honestly

**Good and kept:** design tokens and WCAG-tested contrast; one card style; the Bolo character drawn from the icon; five clear destinations; reduced motion; tests at 320 × 568 with 2× text in both languages.

**Weak, and addressed in Stage 5:**

| # | Finding | Why it matters |
|---|---|---|
| U1 | Home's orb is an anonymous glass sphere: no face, no speech-bubble ribbon, blue inside | It could be any AI product. The icon and the main screen don't look like the same product |
| U2 | Home shows four money totals under the assistant | It reads as a finance dashboard, and private totals are on the first screen |
| U3 | Listening looks almost like idle; live words are small | The main interaction has the weakest visual state |
| U4 | "You" is one list of about 12 cards | Hard to find anything; no natural place for devices |
| U5 | "Coming to Bolo" sits **above** the user's own plans and money | What doesn't work comes before what does |
| U6 | The light theme is cool lavender-grey | The brief asks for warm ivory |

## 30.6 What can be reused for Bolo Home

| Part | Reusable? |
|---|---|
| Normalizer, router, record parser, debt direction, follow-ups, record answers, phrases, `DhakaTime`, `Money` | **Yes, nearly as is.** 22 of the 24 files checked don't import Flutter or Firebase themselves. The other two are small fixes: `tool_phrases.dart` uses only `Locale`, and `command_service.dart` imports `cloud_functions` for the cloud path. Indirect imports weren't traced; gate H0 (docs/31) proves it. They can become a Dart package that runs on Linux |
| `ToolSpec` risk levels, unlock and confirmation rules | Yes: the model for what a shared speaker may do |
| `server/` speech-to-text (Bangla fine-tune, hallucination filters) | Yes: the Bangla recognizer for a prototype |
| Vosk wake-word approach and its test clips | The approach yes. Far-field accuracy is unknown |
| Pairing token, Keystore storage, LAN-only `http://` rule (docs/17) | The pattern. Bolo Home needs stronger, per-device keys (docs/31) |
| Android `SpeechRecognizer`, device TTS voices | **No.** They don't exist on a Linux device |

## 30.7 Technical limitations that shape the ecosystem

1. **No accounts and no sync.** Cross-device reminders and handoff need both. This is the longest dependency, not the hardware.
2. **No running backend.** The Firebase project is on the free plan with nothing deployed.
3. **Bangla speech accuracy has never been measured** with real voices (docs/08), near or far from the microphone.
4. **Natural conversation needs an AI provider.** Today's rules handle commands well and open questions poorly.
5. **App Check is off**, and no production Firebase project exists.

## 30.8 Risks

| Risk | Level | Note |
|---|---|---|
| Hardware started before phone validation | High | Two unproven products at once. G0 first |
| Guest data uploaded by accident when sync arrives | High | ADR-11 and the migration plan come first |
| Household members hearing private records from a speaker | High | docs/31 § 31.8: personal answers off by default |
| Play Store policy on SMS, call log and accessibility | High | docs/22 C1, unchanged |
| Redesign breaking working flows | Medium | Change presentation only; the 693 tests guard behaviour |

## 30.9 Files

**Safe to reuse without change:** `lib/data/`, `features/command/`, `features/assistant/tools/`, `features/assistant/conversation/`, `features/records/`, `features/reminders/`, `features/backup/`, `features/migration/`, all Kotlin, `functions/`, `server/`.

**Redesigned in Stage 5:** `core/theme.dart`, `core/widgets/`, `features/shell/app_shell.dart`, `feature_widgets.dart`, `features/home/`, `features/voice/bolo_orb.dart`, `features/settings/settings_screen.dart`, and the page layout (not the logic) of `tasks_screen.dart` and `money_screen.dart`.
