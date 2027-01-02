# 48. v1.9.6: validation and release readiness

2027-01-02. On top of `c79e2f4` (`main`, v1.9.5 merged). Nothing released or deployed; the version is still `1.9.5+19`.

**Decision: not ready to release.** The automated checks pass and the emulator found real bugs, now fixed. But **no test was run on a physical phone**. Next: docs/49 on two phones.

## 48.1 Results by kind of evidence

| Evidence | What |
|---|---|
| **Verified on a physical device** | Nothing |
| **Verified in an emulator** (Android 15, offline, debug build, made-up data) | Offline start; typed expense, income, debt and task, saved only after Confirm; backup with password, restore, wrong password, cut-off file, cancel, restore twice; app lock with PIN; reminder after a phone restart; SMS through Google Messages, including Send pressed by the user; encryption test app; Firestore offline cache (test app); account deletion logic and Firestore rules (Firebase emulators) |
| **Verified by automated tests** | § 48.2 |
| **Designed, not implemented** | Clearing the Firestore cache (§ 48.6); the deletion service around the tested logic (docs/47); encryption in Bolo (docs/43); a Play build (docs/50) |
| **Not tested** | All 74 rows of docs/49 on phones. Nowhere at all: voice, "Hey Bolo", fingerprint and face, battery, other SMS apps, Android 7 to 14, backup to Drive |
| **Blocked** | WhatsApp (not installed on the emulator; needs a phone). Update over v1.9.4 (needs an approved signed build). Old accounts on a phone (need an old test account). PC server tests (`uv` missing; nothing there changed) |

**The brief's starting point was out of date:** v1.9.5 is already committed and merged, and the public version is v1.9.4, not 1.9.0.

## 48.2 Automated checks, final code

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test`, default load | **1,045 passed, 0 failed** (1,033 before; 12 new) |
| Kotlin unit tests | 68: 65 passed, 0 failed, 3 skipped (2 new) |
| `functions/` tests | 29 passed |
| Firestore rules tests | 11 passed (not run for v1.9.5) |
| Deletion prototype | 20 passed |
| Encryption prototype | 32 passed, without the time limit (docs/42 § 42.7) |
| Debug APK | Builds |

**Command sets**, fixtures unchanged: tuning 461/461, debts 45/45; held-out: first set 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, 8 36/36, 9 60/60, 10 65/66. Sets 3 to 10 are the same as in v1.9.5.

## 48.3 The unstable voice test

`voice_reply_test.dart`, "a newer reply replaces the one being spoken".

- **Cause:** the test waited a fixed 10 ms for speech to begin. On a busy computer it began later (568 ms in one run). The app was right, the test was too early. No order or shared state was involved.
- **Proof:** with the processor deliberately overloaded, the old test failed in 3 of 3 runs. With normal load all 1,033 passed, which is why it looked random.
- **Repair:** it now waits until speech has really begun, at most 200 short steps, and still fails if it never does. The `stop()` test next to it could pass without anything being spoken; it now checks that first.
- **After:** passed in all 5 overloaded runs. In two of them the file as a whole hit my 3-minute limit in a later, slow screen test; with a longer limit it finished twice.

## 48.4 Known issues

**Fixed in this work**

| # | Issue | Severity |
|---|---|---|
| V1 | Bolo often didn't press Send in Google Messages on a slow phone, or didn't recognise its own sent message (docs/44 § 44.7) | High |
| V2 | The user pressed Send first, and Bolo said the message was ready | High (honesty) |
| V3 | Backup password, then OK: red error page. Cause: text fields thrown away while the dialog was still closing. In the code since v1.5. In one profile-mode run of the old code no error appeared, so public users may not notice it | Medium |
| V4 | The same fault in the name dialog | Low |
| V5 | After a **typed** request, Bolo's questions opened the microphone, and anyone nearby could say yes. Now it opens only when the last thing the user gave was spoken; otherwise the question waits for a tap or typing. Bolo still reads it aloud if voice answers are on (founder's decision) | Medium |
| V6 | Calling a number or a remembered contact: the spoken question failed in debug builds | Low |

**Open**

| # | Issue | Severity |
|---|---|---|
| O1 | The yes/no question shows "Listening…" before the microphone is really open (`assistant_actions.dart:154`). Breaks the rule that voice states are facts | Medium |
| O2 | After a **spoken** request anyone nearby can still say yes | Medium |
| O3 | "add a task buy eggs" is saved as "add a task buy eggs" | Low |
| O4 | Old accounts have no sign-in: a lost session can't be recovered in the app (§ 48.5) | High for those users 🔑 |
| O5 | After sign-out the account's records stay readable in Firestore's file (§ 48.6) | Medium 🔑 |
| O6 | On the overloaded emulator the debug build sometimes started slowly or "isn't responding". Unclear; check F1 and H7 on phones | Unknown |
| O7 | A backup made with a future date counts as newer (F17, docs/45) | Low |
| O8 | Other SMS apps and WhatsApp's screens are unknown | High until tested |

## 48.5 Sign-out is hidden (founder's decision, 2027-01-02)

The button is no longer shown, because nobody could sign in again afterwards. `signOutOffered = false` in `account_card.dart`; the tested sign-out code stays for when sign-in exists. Backup and "Delete account?" (explanation only) remain, and the privacy page no longer mentions signing out. Nobody's data or session changed.

## 48.6 Firestore's offline copy

Tested with `prototypes/firestore_cache_test/`: same Firestore packages and settings as Bolo, Bolo's real rules, two made-up accounts, Firebase emulators.

| Question | Result |
|---|---|
| After sign-out | The file stays, and the records' text is **readable** in it |
| Nobody signed in, asks the server | Refused |
| Nobody signed in, asks the offline copy | ⚠️ **Gets the records.** The rules aren't applied there |
| Another account on the phone | ⚠️ The same. Bolo's screens don't ask for it, but nothing else prevents it |
| Offline change, sign-out, other account | Kept for the first account, not sent as the second, sent when the first returns |
| Waiting for unsent changes | Works, except when asked in the same instant as the change: then it returns at once |
| Clearing while in use | Refused by Firestore |
| `terminate()`, then clear | File gone, and a file standing in for the guest database untouched. ⚠️ **An unsent change is lost for good** |
| Clearing at start, then using it | Works in the same run; the account's records load again from the server |

**Clearing isn't built.** The safe way, if you approve it: sign out only after everything was saved (already so) → set a "clear" mark → at the **next start**, before Firestore is used, `terminate()` and clear → remove the mark. Never when the session ended by itself: unsent changes may be in there. Before that: wait a moment before asking for unsent changes, and check early guests' old copies (docs/13), which use the same file.

Not tested: real phones, Bolo itself, several Firestore connections, a full disk. Guest records are in `bolo.sqlite`, a separate file that Firestore doesn't touch.

## 48.7 Encryption, deletion, Google Play

| Topic | Result | Details |
|---|---|---|
| Encryption | Works on the emulator in all tried cases. One finding: damage in the middle of the file shows only when it's read. Phones missing | docs/42 § 42.7 |
| Account deletion | Logic works against emulators and can be resumed after every step. It's a prototype, not a service | docs/47 § 47.4 |
| Google Play | Today's build would most likely be rejected; a separate Play build is needed | docs/50 |

## 48.8 Needed from you 🔑

| # | Decision | Recommendation |
|---|---|---|
| 1 | Two phones for docs/49, without your real Bolo on them | The short list (§ 49.4) first |
| 2 | Clear Firestore's copy (A5) | Not now: with sign-out hidden it's only needed once sign-out returns |
| 3 | A signed build for the update test (H1) | After the short list passes |
| 4 | Play: P1 to P3 (docs/50) | Two builds |

**Ready to release when:** every Critical and High row of docs/49 passes on both phones (blocked account rows: with an emulator build), and the update over v1.9.4 keeps all records.

## 48.9 One incident

On the first emulator start the network block didn't hold, and Bolo ran online for a short time before it was stopped. No account, login or Firebase file was found in it afterwards, so nothing suggests that it reached `bolo-bd`; the project itself was not looked at. After that, every test started only once the emulator was confirmed offline.
