# 11. Technical risks & open decisions

## 11.1 Risk register

| # | Risk | Likelihood | Impact | Mitigation | Owner |
|---|---|---|---|---|---|
| R1 | **Bangla / code-mixed STT accuracy** is too low on some phones | High | High | Evaluation plan ([08](08-stt-evaluation-plan.md)), editable transcript, confirmation card, typed fallback, provider swappable behind `SpeechService` | Dev A |
| R2 | The Bangla recognizer is **missing or online-only** on some devices | Medium | Medium | Detect with `locales()`, show help to install the language pack, typed fallback | Dev A |
| R3 | **Wrong amount or direction** saved in the ledger | Medium | **High** (trust) | Mandatory Confirm, large amount display, direction icon and colour, > ৳10 lakh double-check, tests | Dev B |
| R4 | **Date misinterpretation** ("kal" = yesterday/tomorrow, AM/PM) | High | Medium | Ambiguity tags, chips, exact date displayed on the card, server and client validation | Dev B |
| R5 | **Android exact alarms** restricted (Android 12+ needs `SCHEDULE_EXACT_ALARM`, which is not granted by default on 14+; OEM battery killers such as Xiaomi and Oppo delay alarms) | High | Medium | Inexact fallback with an honest message, a "disable battery optimisation" help screen, re-schedule on app open | Dev A |
| R6 | **AI cost abuse** via a scripted client | Medium | High | Auth, quota, App Check, `maxInstances`, budgets, Anthropic spend limit | Dev B |
| R7 | **Anonymous user loses data** (uninstall before upgrading the account) | **High** (confirmed, docs/13 L1) | **High** | Settings warning exists; the "after 10 records" prompt is **not implemented**. Real fix: local-only guest data (ADR-11) | Dev A |
| R8 | **First launch offline** means no UID yet, so nothing can be written | Low | **High** (confirmed: the app is unusable) | Current code only offers a retry. Fix: offline first launch with Drift (ADR-10/11) | Dev A |
| R9 | **Shader/3D performance** on low-end GPUs | Medium | Low | Lightweight shader, adaptive quality, reduce-motion fallback, test on a cheap phone | Designer + Dev A |
| R10 | Provider **API changes or price changes** | Medium | Medium | Single `callModel()` boundary, eval set, pinned SDK versions | Dev B |
| R11 | **Privacy expectations** (text sent to an AI provider) | Medium | High | Clear onboarding disclosure, no transcript storage by default, documented provider terms | All |
| R12 | Team **inexperience** leads to fragile code | High | Medium | Small PRs, tests on logic, CI, this architecture, asking Claude to explain | All |
| R14 | **Flutter 3.48+ moves Material widgets to a separate `material_ui` package** (`package:flutter/material.dart` is deprecated there) | Certain | Low | CI pinned to 3.47.7. Plan a deliberate upgrade: add `material_ui`, update imports, re-run tests | Dev A |
| R15 | **Bangla TTS voice missing** on some phones | Medium | Low | Detect availability; stay silent instead of mispronouncing; Settings explains how to install the voice | Dev A |
| R16 | **Receipt OCR can't read Bangla script** (ML Kit on-device supports Latin) | High | Low | Latin-digit totals still work; the card always asks to check; vision-AI option later with consent | Dev B |
| R17 | Pressure to add **broad device permissions** (SMS, "all access") | Medium | High | Policy table in docs/03; each new permission needs a product purpose and a Play policy check | Lead |
| R18 | Wake word **false alarms or misses** with real voices, accents and noise (the PC test used synthetic voices only) | Medium | Medium | Sensitivity setting; grammar with competitor words; test with 10+ real speakers and tune thresholds | Dev B |
| R19 | **Battery drain** from the always-on listener | Medium | Medium | Off by default; small offline model; pauses while Bolo listens/speaks; measure drain on 3 phones before recommending it | Dev B |
| R20 | **Google Play policy** for `CALL_PHONE`, `READ_CONTACTS`, microphone foreground service and full-screen intent (APK sharing is unaffected) | High | High | Tie each permission to a visible feature; prepare the Play declarations; if the full-screen intent is refused, only the heads-up notification appears | Lead |
| R21 | **Guest data migration done in the wrong order** (rules tightened or existing-account sign-in added before guests are migrated) | Medium | **Critical** | Release order in docs/13 § 11; anonymous read-only grace period | Lead |
| R22 | **Silent rollback** of rejected Firestore writes | Low | Medium | Outbox with visible `conflict` state (ADR-10) | Dev B |
| R23 | **Toolchain drift** (local Flutter 3.50 vs CI 3.47.7: needs AGP ≥ 9.1.1, Kotlin plugin ≥ 2.4.10, rewrites `pubspec.lock`) | High | Medium | Use 3.47.7 locally; upgrade in one reviewed change | Dev A |
| R24 | **Quota bypass** by creating new anonymous accounts (App Check off). Also: the uid changes on reinstall, anonymous accounts accumulate in `bolo-bd` (cleanup disabled), and the app currently signs in anonymously on every start even though default builds call no function (docs/14 § 14.5, F13) | Medium | High | App Check, global daily ceiling, limited anonymous AI use before M6 deploy; the anonymous uid stays a quota token only (ADR-11); decide whether to sign in only when needed | Dev B |
| R25 | **Bangla-script English misread** (the English reading of "রিমাইন্ড মি…" used on a sentence that was really Bangla) | Low | Medium | Used only when ≥ 60 % of the words are listed English words **and** the normal reading understood nothing; the result is still a card/tool with its usual confirmation; tests for loanword-heavy Bangla | Dev A |
| R26 | **A voice correction applied to the wrong proposal** ("make it 11") | Low | Medium | Only the last proposal, only for 3 min, forgotten once saved (no duplicate record); without a cue word only a bare time/day counts; the new card must still be saved by tap | Dev B |
| R27 | **Router changes without a fresh held-out set** (v1.3 tuned on the brief's sentences; held-out set 2 unchanged at 32/40) | Certain | Low | Held-out set 3 written 2026-12-01 before further tuning: 44/52 (bn 16/18, en 13/16, banglish 15/18). Write set 4 before tuning on set-3 failures | Dev A |
| R28 | **Users expect general AI conversation** now that Bolo talks more naturally | High | Medium | Honest "I can't chat about everything yet"; no canned AI answers; § 11.5 decision on the backend | Lead |
| R29 | **Lock-screen exposure through a voice correction** (v1.3, docs/14 F1/F1b) | Low | High | **Fixed 2026-12-01:** a locked session clears context and questions; record details are spoken/shown only after a verified unlock; the saver refuses writes while locked; cancelled cards are forgotten. Residual: needs a phone test | Dev B |
| R30 | **Unlock check fails open** (F3/F5) | Low | High | **Fixed 2026-12-01:** fail-closed checks, also enforced in `ToolExecutor` and `CommandSaver` | Dev A |
| R31 | **Wrong "nothing planned today"** because of repeating reminders (F7) | High | Medium | **Fixed 2026-12-01** in `query_records` and `DailySummary` | Dev B |
| R34 | **Wrong ledger direction** ("Karim borrowed 1000 taka from me" → I owe Karim) | Low (after fix) | **High** | **Fixed 2026-12-01** (docs/14 § 14.14): direction from subject/object, negation first, "who owes whom?" instead of guessing, direction shown as a sentence; held-out set 4 54/54 (upper bound, see R35). Residual: phrasings outside the rules → `add_ledger` (asks) or a wrong direction the card shows plainly | Dev B |
| R35 | **Self-written evaluation sets overstate accuracy** (set 4, the debt dev set and the rules share one author) | High | Medium | Report set 4 as an upper bound; founders write an independent debt set (set 5) and collect real transcripts before quoting accuracy | Lead |
| R36 | **Partial repayments can't be recorded** (no partial amount in the ledger model) | Medium | Medium | The card blocks settling a larger entry and explains; a schema change for partial payments needs approval (§ 11.5 #14) | Dev B |
| R37 | **Anonymous accounts accumulate** (sign-in at every start, cleanup off) | Certain | Low | Documented; future design in docs/14 § 14.15; no deletion, no auth change in v1.3 | Lead |
| R32 | **User text leaves the phone without a clear prompt**: implicit Google searches (F14); AI requests later. The words can be personal even though no records are attached | Low (after fix) | Medium | **Fixed 2026-12-01:** web search asks first and sends only the query; guest cloud AI gated in code (F4); AI context excludes record answers (F15). Remaining: privacy notice (M6) | Lead |
| R33 | **Endless follow-up listening** with background speech (F10) | Medium | Low | **Fixed 2026-12-01:** `FollowUpBudget` (2 unclear in a row, max 5 automatic re-listens) | Dev A |
| R13 | **Losing the Play signing key** | Low | **Critical** | Play App Signing, two offline backups of the upload key | Lead |

## 11.2 Decisions taken in this session

| Decision | Choice | Decided by |
|---|---|---|
| AI provider | Claude API, `claude-haiku-5-5`, server-side only | Team (answered) |
| Firebase plan | ~~Blaze, to be enabled by the team~~ **Superseded:** Blaze and Cloud Functions deferred to M6 with explicit approval ([ADR-12](adr/0012-firebase-environments.md)) | Team (answered) |
| Face & device powers (2026-11-19) | Friendly expressive face; voice replies, contacts picker, calendar intent, on-device receipt scan. All without new permissions | Team (answered) |
| "3D & advanced" scope | GPU shader 3D voice orb + depth/parallax UI, with a reduce-motion fallback | Team (answered) |
| Repo | Public GitHub repo `Ashfaq1306/bolo` | Team (answered) |
| Firebase project | Existing `bolo-bd` (Firestore in `asia-south1`, Android app `bd.bolo.bolo_app`) | Architect (existing setup) |
| Local DB | ~~Firestore offline persistence (ADR-5)~~ **Drift/SQLite + explicit sync ([ADR-10](adr/0010-drift-local-first.md))**; guest data local-only ([ADR-11](adr/0011-guest-data-local-only.md)) | Founders (2026-11-27) |
| Firebase environments | `bolo-bd` = development, `bolo-prod` deferred ([ADR-12](adr/0012-firebase-environments.md)) | Founders (2026-11-27) |
| STT for MVP | Platform recognizer; evaluation pending | Architect, pending evaluation |

## 11.3 Open decisions: please answer

1. **Who is the primary user for the first beta**: students (easiest to recruit at NSU) or small shop owners (stronger need for the ledger)? This changes the onboarding copy and the default categories.
2. **Sign-in methods after anonymous:** is email/password enough for the beta, or do you want **Google Sign-In** (needs the SHA-1 of your signing key) or **phone OTP** (SMS costs money)?
3. **Daily AI quota:** is 40 voice commands/day per user acceptable?
4. **Transcript storage:** keep the default **off**? It is more private, but it makes debugging harder during beta. One option is opt-in for beta testers only.
5. **Brand:** does the designer have a palette and logo? The scaffold uses a deep indigo/teal "night sky" palette that can be replaced.
6. **Monetisation (later):** free, freemium (a higher AI quota for paid users), or B2B for shops? This affects how strictly quotas are designed.
7. **iOS:** needed this year? (It requires a Mac and an Apple developer account at $99/year.)
8. **Language default:** Bangla UI by default for everyone, or follow the phone's language?

## 11.4 Open decisions from the Phase 0 audit

From [docs/13](13-phase0-guest-data-audit.md). Phase 1 can start once 1–4 are answered.

> **Phase 1 started 2026-11-27 with these interim defaults** (all reversible; change them by answering below):
> 1 and 2 don't affect Phase 1 (they apply to the Phase 3 rules change); nothing is deleted anywhere.
> 3: no guest backup yet (`allowBackup` stays `false`); Settings says plainly that guest data is only on this phone.
> 4: no SQLCipher yet; the database is in the app's private storage. Adding encryption later is a one-time file conversion.

1. **Grace period** for anonymous read-only access, and the minimum app version to enforce.
2. **Orphaned anonymous Firestore data** (identity lost): never delete, or a disclosed retention period? This decides the privacy-policy wording.
3. **Guest backup:** none, manual export, or Android backup (`allowBackup` is currently `false`).
4. **Local database encryption** (SQLCipher: more APK size and complexity).
5. **Financial sync conflicts:** keep both versions and ask (recommended), or last write wins.
6. **Tombstone retention** and what happens to an account's local copy on sign-out.
7. **Anonymous AI use:** allowed at all before sign-up, and how much.
8. **Confirmation** for "play music" / "open app", and a stricter voice "yes" for calls.
9. **Live aggregate count** of guest data in `bolo-bd` with a read-only service-account script (docs/13 § 6).

## 11.5 Open decisions from the assistant work (2026-12-01)

From [docs/14](14-assistant-conversation-and-voice.md). Nothing here is enabled; each needs an explicit answer.

1. **ADR-13 (proposed):** keep records parsed on the phone by default, with the AI function only behind `BOLO_AI_BACKEND`? (Implemented that way, reversible.)
2. **Conversational AI backend:** approve building and deploying `assistantChat` (Blaze, `ANTHROPIC_API_KEY` in Secret Manager, quotas, budget alerts, App Check)? Which model and which daily per-user limit?
3. **Guest AI use** (also § 11.4 #7): may guests (anonymous session as a quota token, no records sent) use the cloud AI, and how much?
4. **What may be sent to the AI:** only the current conversation's turns (proposed), or also summaries of records the user asks about? (Proposed: never records; record questions stay on the phone.)
5. **Personal memory (designed, not built):** approve the `memories` table design (explicit "remember that…" only, local-only for guests, view/edit/delete/clear/off)?
6. **Follow-up questions:** keep asking for a missing deadline/time on voice requests, or make it a setting? Should tasks also ask for a reminder time?
7. ~~Default speaking language~~ **Implemented per the v1.3 brief:** new installs follow the phone language when supported (else `bn-BD`) plus a one-time choice; existing installs keep theirs. Still open: the **app**-language default (§ 11.3 #8).
8. ~~Release~~ **Released as 1.3.0+7 on 2026-12-01** at the founder's request ("test it and make it advanced"), after emulator testing of the release build. The physical-phone checks in docs/14 § 14.2 and docs/15 are **still not done**.
9. ~~Review fixes F1/F1b, F3/F5, F7, F9, F10~~ **Approved and implemented 2026-12-01** (docs/14 § 14.11, hardening status). Still open before any AI provider: F2, F4, F11, F12, F15.
13. ~~Voice corrections dormant~~ **Resolved 2026-12-01:** "correct by voice" button on proposed cards (one sentence, 2-minute limit; cancelled cards still never return), docs/14 § 14.4.
10. ~~Implicit web search~~ **Decided by the v1.3 brief and implemented:** Bolo asks first; nothing is sent without consent.
11. **Anonymous sign-in on every start (F13):** keep it, or sign in only when a cloud feature (legacy migration, approved AI) needs it?
12. **Speaking amounts aloud (F16):** add a setting to show but not speak money answers?
14. **Partial repayments:** approve a ledger schema change (e.g. a repayments table or a remaining-amount column, with a versioned migration and tests), or keep blocking part-payments?
15. **Independent evaluation:** who writes debt set 5 and general set 5 (not the rule author), and may real (consented, anonymised) transcripts be collected from beta testers?
16. **Anonymous sign-in on every start (F13/R37):** approve the "sign in only when a cloud feature needs it" design (docs/14 § 14.15) for a later release?
17. **AI provider evaluation:** approve running the evaluation plan in docs/14 § 14.16 (it needs API access to candidate providers, which is a paid/credentialed step).
18. **ADR-13:** accept, amend or reject (it stays Proposed until then).
19. **Online answers consent (docs/14 § 14.19):** keep the one-time opt-in for weather (city only) and Wikipedia (topic only), or ask every time like `web_search`? Implemented as one-time, off by default, revocable in Settings, granted only when unlocked.
20. **Independent set for the v1.3.0 features:** held-out set 5 scored 45/45 but was written by the rule author; who writes set 6?
21. ~~Phone access: SMS, call history, accessibility~~ **Decided by the founder on 2026-12-04** ("it can take access of any users phone by their permissions and it also can run in background"; asked explicitly about the three Play-restricted kinds, chose all three). Built in v1.4 as opt-in, purpose-tied access (docs/03 device access policy, docs/16 § 16.13). **Still open:** before any Play Store listing, either file Google's Permissions Declaration for `READ_SMS`/`RECEIVE_SMS`/`READ_CALL_LOG` and the Accessibility declaration (with a prominent in-app disclosure, which the Phone access screen and Android's own dialogs provide), or ship a Play build without them.
22. **Independent set for v1.4:** held-out set 9 (phone access) scored 60/60 but was written by the rule author; who writes an independent one?
23. **Local backup (docs/18 § 18.4's "cheapest protection"):** built in v1.5 after the founder asked to "make it more advance … in the highest level" (2026-12-06): You → Backup writes a file the user saves via Android's picker, password optional (AES-256-GCM). **Still open:** (a) whether to remind users to back up (e.g. monthly), (b) whether a password should be required rather than optional, (c) an automatic backup to the user's own Google Drive would need OAuth and Google verification (not built).
24. **Independent set for v1.5:** held-out set 10 (66 sentences) scored 65/66 but was written by the rule author, like sets 4–9.
