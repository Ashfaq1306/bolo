# 39. Bolo v1.9.2 upgrade report: trust, intelligence, reliability

2026-12-30. Version `1.9.2+16`; merged together with v1.9.3 (faster answers, see PROGRESS.md). Nothing was deployed or released. Tests: docs/41. Security: docs/40.

## 39.1 What was wrong, and now

| Before | Now |
|---|---|
| "আগামী সোমবার", "next monday", "5 January" proposed **today** | The right day; a date that has passed means the next one |
| "at 10 tomorrow", "8 in the morning" became 9:00 | The time that was said; AM or PM is asked if unclear |
| "31 February", "every weekday", "every month" were silently changed | The card says what Bolo can't do |
| "don't remind me tomorrow" proposed a reminder | Bolo says it won't |
| "Kamal ke 500 taka diyechilam" became an expense | Bolo asks: loan or spending |
| "Remind me tomorrow at 8" had no subject | Bolo asks what about |
| "কালকে আমার কী কী কাজ আছে?", "lunch 250" not understood | Understood |
| A refused alarm was still called "saved" | "Saved, but the alarm isn't set" and what to do |
| An error while saving could lead to a second record | One card has one record id |
| A failed payment history could lead to paying twice in the books | Reported; the debt is lowered once |
| Bolo spoke over music and calls | Music turns down and comes back; a call stops Bolo |
| Anyone with the unlocked phone could open Bolo | Optional app lock |
| Confirm could be below the edge of a short screen | Always in view |

## 39.2 Also new

New app icon and logo (Bolo on Home is unchanged), a privacy page, a violet horizon while listening, four planned Bolo Home pages that say they are previews, new docs 38–41.

## 39.3 Decisions

- **Android's own unlock screen** for the lock: no new permission and no Bolo PIN to forget.
- **Own sound focus code** (`SpeechFocus.kt`): the speech plugin's version doesn't give the sound back after an engine error.
- **Practice set, not held-out set 11:** the independent-author rule was waived for these fixes, so no accuracy is claimed.
- **No change to** the database schema, permissions, dependencies, Firestore rules, Remote Config, app id, `server/` or the frozen sets. `functions/`: only the generated tool list (`tomorrow_plan`), not deployed.

## 39.4 Known limits

- The founder ran it on a phone and found it good except late answers, fixed in v1.9.3.
- Monthly and weekday-only reminders don't exist; Bolo says so.
- App lock hides but doesn't encrypt; reminder titles can be hidden since v1.9.3.
- The wake word misses calls and its accuracy is unmeasured.
- Remote Config is at build 14, not 10 as in the brief. It wasn't touched.

## 39.5 Needs the founder's approval

Database encryption (docs/40 § 40.4), crash reporting (§ 40.5), deleting old guest copies in Firestore, sign-out and account deletion with registered sync, cloud AI, everything marked in docs/38, and a release.

**Recommended next:** the 12 phone checks in docs/41, then a closed test with about 20 people that also records the wake-word calls. Encryption prototype after that.
