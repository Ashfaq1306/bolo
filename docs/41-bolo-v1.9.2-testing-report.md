# 41. Bolo v1.9.2: testing report

2026-12-30, version `1.9.2+16` (base `546a429`). v1.9.3 results are in PROGRESS.md.

## 41.1 Results

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test` | **922 passed**, 0 failed (before the work: 830 passed, 1 failed) |
| Kotlin `:app:testDebugUnitTest` | 58 tests, 0 failures, 3 skipped |
| `functions/` unit tests | 29 passed (run in a scratch copy) |
| Debug APK | Builds. Contains the wake model |
| `server/` tests | **Not run:** `uv` is not installed. No file there changed |
| Firestore rules tests | **Not run.** Rules did not change |
| Release build, emulator | **Not run** |
| **Physical phone** | The founder ran it: "everything looks perfect", but late answers (fixed in v1.9.3). No results per check were recorded |

Screens were also drawn on the computer (Home, listening, lock, privacy, device preview, record card) and looked at.

## 41.2 Understanding

| Set | Result | Before |
|---|---|---|
| Held-out 2 / 3 / 4 / 5 | 33/40 · 49/52 · 54/54 · 45/45 | Same |
| Held-out 6 / 7 / 8 | 36/36 · 35/36 · 36/36 | Same |
| Held-out 9 / 10 | 60/60 · 65/66 | Same |
| Tuning / debts | 461/461 · 45/45 | Same |
| New practice set (`understanding_dev.json`, 39 sentences) | 39/39 | New |

The practice set was written and tuned by the same author, so **39/39 is not an accuracy figure**. The frozen sets show nothing got worse, not that real speech is understood better. Held-out set 11 is still reserved for an independent author.

## 41.3 New tests

Dates, times, repeats and negation in three languages; follow-up questions, corrections and topic changes; loan or spending; one card saved twice; refused alarm; failed payment history; an uncertain save; app lock (start, time away, clock set back, cancel, one question at a time, covering pages, call by name); sound given back after an engine error; planned device pages; icon inside the safe area. Offline use and database errors were already covered by older tests, which still pass.

## 41.4 Phone checklist (no results recorded)

| # | Do | Expect |
|---|---|---|
| 1 | Install over v1.9.1 with real records | Everything is still there |
| 2 | Look at the icon in the launcher, themed icons, splash, a notification | The robot, not cut |
| 3 | Turn on Lock Bolo; open it with fingerprint, then with PIN | Opens; cancel keeps it locked |
| 4 | Leave for 2 minutes; press back on the lock screen; look at recent apps | Locked; Bolo closes; no picture of Bolo |
| 5 | While locked: "Hey Bolo", torch; then "how much did I spend" | Torch works; the second asks to unlock |
| 6 | Turn on the lock on a phone without a PIN | Refused, with an explanation |
| 7 | Music on, ask Bolo something | Music turns down, then comes back |
| 8 | Get a call while Bolo speaks | Bolo stops |
| 9 | Say "আগামী সোমবার সকাল ৯টায় মিটিং মনে করিয়ে দিও" | The right Monday, 9:00 |
| 10 | Turn off Bolo's notifications, save a reminder | Bolo says the alarm isn't set |
| 11 | A reminder 5 minutes ahead, screen off | It rings |
| 13 | Close Bolo, lock the phone, say "Hey Bolo"; repeat with Bolo open (v1.9.3) | "জি, বলুন" comes quickly, then the microphone opens at once. Voice check shows the milliseconds |
| 12 | Small phone, large text: open a money card | Confirm is visible |

## 41.5 Wake-word evaluation plan

Nothing was retuned: that needs recordings. Bolo makes no accuracy claim for "Hey Bolo" until this is done.

- **People:** at least 20, balanced by gender and age, from at least four regions (Dhaka, Chattogram, Sylhet, and Rangpur or Barishal). Written consent; recordings used only for this and deleted on a set date.
- **Calls:** each says "Hey Bolo" 10 times at 0.5, 1 and 3 m, in quiet, with a fan and in street noise.
- **Phones:** at least three makers, one cheap; screen on, screen off and locked, battery saver on and off.
- **Must not wake:** 20 hours of Bangla TV and talk; "ভালো", "বলো", "হ্যালো", "hey bro", "Hey Bolo" inside a sentence.
- **Measure:** missed calls and false wakes per hour for each condition, never one average; delay; battery per hour.
- **Before measuring,** the founder sets the limits. Suggested: at most 10% missed at 1 m in quiet, at most one false wake in 10 hours.
- Tune on half the people; report on the other half only.
