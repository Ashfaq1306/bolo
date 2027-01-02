# 46. Bolo v1.9.5: testing report

2026-12-31 to 2027-01-01, on Linux with Flutter 3.47.7, Java 21 and Node. Since committed and merged (`c79e2f4`). **Newer results: docs/48. Phone list: docs/49.**

## 46.1 Automated checks

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test`, before any Dart change (v1.9.4) | 1,013 passed |
| `flutter test -j 3`, final code | **1,033 passed, 0 failed** (20 new) |
| `flutter test`, final code, default load | 1,032 passed, **1 failed**: see § 46.2 |
| Kotlin `:app:testDebugUnitTest` | 66 tests, 0 failed, 3 skipped (3 new) |
| `functions/`: `npm test` | 29 passed |
| Debug APK | Builds |

**Command sets (fixtures unchanged):** tuning 461/461; held-out set 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, 8 36/36, 9 60/60, 10 65/66.

## 46.2 One unstable test

`voice_reply_test.dart`, "a newer reply replaces the one being spoken", failed in both full runs at default load. It passed alone three times and in the run with less load. After the v1.9.4 release commits were merged in, a second run with less load failed on this test only. The untouched v1.9.4 code fails the same way: 2 of 3 runs under load. The test waits a fixed 10 ms for speech to start, which looks like the cause. It was not changed then.

**v1.9.6:** cause confirmed and repaired (docs/48 § 48.3).

## 46.3 New tests

`app/test/v195_account_backup_test.dart` and `SendRulesTest.kt`.

| Area | Checked |
|---|---|
| Sign-out | Order; offline; failure sets alarms again; locked; double tap; guest; required tick; 320 px with 2x text, both languages |
| Lost session | Noticed, kept until the next sign-in |
| Account deletion | Explained, does nothing |
| Backup | Account scope; deletions ignored; other owner untouched; preview writes nothing; seven kinds of damage refused with nothing changed; cancel |
| Messages | Number shown, not read aloud; title and Send inside lists ignored; "in the chat" only for a new message in the same chat |
| Permissions | Details in both languages; turn off |

Writing them found two real bugs in the new code, both fixed: sign-out could wait forever for records, and its dialog did not fit a small phone with large text.

## 46.4 On a phone: nothing was run

**Replaced by the matrix in docs/49.** Kept as written for v1.9.5; no phone was connected and no emulator was installed.

| # | Do | Expect |
|---|---|---|
| 1 | Update over v1.9.4 with real records | Everything still there |
| 2 | WhatsApp message to yourself or someone who knows, Screen control on | Number shown; Send pressed once; "in the WhatsApp chat" |
| 3 | The same, but switch chat while Bolo waits | Nothing pressed |
| 4 | The same, offline | No claim of delivery |
| 5 | SMS in Google Messages and in the maker's app | As 2, or Bolo leaves Send to you |
| 6 | Emergency stop while Bolo waits for Send | Nothing pressed |
| 7 | Backup to the phone and to Drive, with and without password | "Saved", or "couldn't check it" |
| 8 | Restore it on another phone | Counts first; records and alarms there |
| 9 | Open a cut-off copy of the file | Refused, nothing changed |
| 10 | Old account: sign out offline, then online | Refused, then done; guest records shown; no old alarms |
| 11 | Turn off the microphone in Android while hands-free is on | Listening stops, and Bolo shows it |
| 12 | Restart the phone with hands-free on | One tap asked; reminders ring |
| 13 | Stop a Bolo timer by voice; let one ring | Stops; rings |
| 14 | docs/41 phone list (lock, icon, calls, reminders) | As written there |
| 15 | New pages in light and dark, with large text | Readable, nothing cut |

## 46.5 Not run

- **Firestore rules tests:** the Firebase CLI is not installed here. The rules did not change.
- **PC server tests** (`server/`): `uv` is not installed here. Nothing there changed.
- **Encryption prototype tests:** not repeated; last run 2026-12-30.
- **Release build:** needs approval.
- **Speech accuracy, battery, wake word:** need people and phones (docs/41 § 41.5).
