# 22. 2027 launch readiness: audit and priorities (v1.8.0, 2026-12-16)

**Status: audit only.** Written while building v1.8.0 (the visual transformation). Nothing here is approved work. Items marked 🔑 need a founder decision or an action outside the code (store policy, legal, Firebase, money). Read with [docs/20](20-v1.6-ai-assistant-roadmap.md) (AI gates) and [docs/21](21-bolo-master-ai-platform-strategy.md) (platform strategy).

**How this was checked:** the code and `AndroidManifest.xml` on 2026-12-16; the emulator (Android 17, API 37, debug build); PROGRESS.md. **No physical phone was used.** Store-policy statements describe Google Play's published rules in general terms. Confirm them against the current policy pages before submission.

---

## 22.1 Where Bolo stands

- **Built and tested by machine:** about 620+ Flutter tests, frozen held-out sets 2–10, Kotlin and function tests, all passing. Every record write goes through validation and an explicit tap, and money always asks for Confirm. Guest data is local-only (ADR-11).
- **Not validated on real phones** since v1.3 (docs/20 G13), apart from the founder's own v1.6.0 check. No written Phase 0 results exist.
- **The assistant understands with on-phone rules** (no AI provider connected). It is strong on single commands (held-out sets at 82–100 %). Multi-turn follow-ups, corrections of a title or person, and "last month" answers are not built: docs/20 Phases 2–4, blocked by gates G0 and G1.
- **Distribution today:** APK links with an in-app updater (Remote Config). Not on Google Play.

---

## 22.2 Critical before a public launch

| # | Issue | Why it blocks | What it needs |
|---|---|---|---|
| C1 | **Restricted permissions for Google Play.** The manifest declares `READ_SMS`, `RECEIVE_SMS` and `READ_CALL_LOG`. Play allows these mainly for the default SMS/phone app, or through an approved exception and a declaration form. The accessibility service (screen control, type by voice), `USE_FULL_SCREEN_INTENT`, `SYSTEM_ALERT_WINDOW`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` and `SCHEDULE_EXACT_ALARM` each have their own declarations or limits | A Play submission is likely to be rejected or the app removed | 🔑 Decide per feature: keep (and prepare the declaration and a demo video), make it a separate "power" build, or drop it for the store build. Money SMS and call-log answers are the most exposed |
| C2 | **No physical-device validation** (docs/20 Phase 0 / G0) | Voice, lock screen, alarms, OEM battery killers and update-over-data are the highest-risk paths and have only run on the emulator | Phase 0 on ≥ 2 phones plus one low-end phone, written results (docs/19, docs/15) |
| C3 | **Production Firebase project** (ADR-12: `bolo-bd` is development) | Public users must not land in the dev project. App Check is not enforced (`ENFORCE_APP_CHECK = false`) | 🔑 Create prod, set up App Check, separate config. Not authorised in v1.8 |
| C4 | **Privacy policy and Play Data safety** | Required for any store listing. Bolo has no published policy or in-app link | 🔑 Legal text that matches what the code really does (in-app privacy text, docs/14 § 14.5/§ 14.19, docs/16 § 16.13). Do not claim certifications Bolo doesn't have |
| C5 | **Crash and ANR visibility** | No crash reporting today. A launch would be blind to failures on real phones | 🔑 Choose a reporter that never sends user text (CLAUDE.md: never log transcripts). Needs a privacy review |

## 22.3 High priority

| # | Issue | Notes |
|---|---|---|
| H1 | **Conversation quality** (docs/20 G1–G5: "last month" answered as this month, no records follow-ups, no title/person correction, changing your mind mid-question) | Phases 2–4. Blocked until G0 and an **independent** held-out set 11 (G1, docs/20 § 20.12 Phase 1 lists its exact contents). v1.8 did not touch these |
| H2 | **Speech accuracy never measured** (docs/08) | Typed held-out sets are an upper bound. Real Bangla speech on cheap microphones is unknown |
| H3 | **Release signing on one PC** | The release key lives outside git on the release PC. Plan a backup, and Play App Signing if Play is the target |
| H4 | **Registered accounts are thin** | Guests are local-only by design. Sign-in to an existing account and sync wait for the guest migration (docs/13 § 11). A launch message must not promise cloud backup. Backups are files the user saves |
| H5 | **Feature surface** | About 50 tools. The store listing and Home prompts must advertise only `available` registry items. Home's "Try asking" prompts are tested against the real parser (`SuggestedPrompts`) |

## 22.4 Medium priority

- **First impression:** v1.8 makes the first-run dialog an introduction (Bolo, one privacy line, both languages). There is still no guided first conversation. A tappable sample request after the dialog would help, using only verified prompts.
- **Home briefly shows ৳0** before records load (under a second, PROGRESS v1.6.0). A skeleton state would be calmer.
- **Accessibility:** contrast (WCAG AA), 2× text on a 320 × 568 phone and reduced motion are tested. TalkBack has not been walked through end to end on a device.
- **Performance:** animation stops when Bolo is idle, and the Home background is painted once. Cold start and frame times on a 2–3 GB RAM phone have not been measured.
- **Long settings page (You).** It works but is long. Grouping into sub-pages would help newcomers (a navigation change, so it needs care with existing tests).

## 22.5 Future development (not for launch)

Organization accounts and the web admin (docs/21). A conversational AI provider, permanent memory and backend chat (D6, D7, D9; each a separate decision). Proactive suggestions. Cloud sync for registered users.

---

## 22.6 AI evaluation gates (state on 2026-12-16)

| Gate | Requires | State |
|---|---|---|
| G0 | Written physical-phone results for the released build, including update over existing data | **Not met.** No written results for v1.6.0 or v1.7.0 in PROGRESS.md |
| G1 | Held-out set 11 by an author who doesn't write or tune the rules; SHA-256 recorded before any Phase 2 rule change | **Not met.** No set 11 exists. Its required contents are in docs/20 § 20.12 Phase 1. Claude is the rule author and must not write it |
| G2–G5 | Phases 2–4 and the release candidate | Blocked by G0 and G1 |

Held-out sets 2–10 are frozen and unchanged in v1.8.0 (set 10 SHA-256 `1f8b069b…e61`).

## 22.7 Recommended next milestone

**v1.8.x "Phase 0 and set 11".** No new features. Run Phase 0 on real phones with v1.8.0 (it includes v1.6/v1.7), write down the results, and fix any data, lock-screen or confirmation failures in a patch. In parallel, have an independent author write and seal held-out set 11. Decide C1 (the permission strategy for Play) at the same time, because it decides which features the launch build contains. Then start docs/20 Phase 2 (correct period answers) under the gates.
