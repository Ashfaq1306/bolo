# 35. Bolo v1.9.1: reliability, security and privacy audit

2026-12-30, branch `fix/silent-voice-replies` at `21bb681` plus uncommitted v1.9.1 work. Method: reading the code and the speech plugin's Android source, and tests. V2, V3 and V4 were reproduced by a failing test before the fix; the others were found by reading. **None of the v1.9.1 changes has run on a phone or emulator.**

## 35.1 Voice faults found and fixed

| # | Fault | Effect | Fix | Test first failed? |
|---|---|---|---|---|
| V1 | "Microphone is on" appeared as soon as listening was *requested*, up to a second or more before the microphone opened | First words lost; the screen said something untrue | "Turning the microphone on…" until sound arrives | No: new state |
| V2 | A tap on Stop while the microphone was being taken over from the wake word was ignored, **and the microphone then opened** | Listening after the user said stop | The start is cancelled | Yes |
| V3 | Leaving the app while the recognizer was being prepared had the same effect | The microphone could open after the user left | Every stop and cancel ends the pending start | Yes |
| V4 | Two quick taps started two sessions | Recognizer "busy" errors | One session | Yes |
| V5 | A "done!" or "error" face covered "listening" and "speaking" for 2.2 s | Bolo looked idle with the microphone on | What Bolo does comes before how it feels | No: test written with the fix |
| V6 | Slow actions (weather, calendar) showed no activity | Looked frozen; repeated taps | "Thinking" after 0.2 s, and never while a question is open | No: new state |
| V7 | A hands-free session ended after 30 s even while Bolo was still speaking | Long replies lost their follow-up, and the lock-screen session closed mid-sentence | It waits for the reply to end | No: test written with the fix |

**How V1 knows the microphone is on.** The plugin reports `listening` when it *asks* Android to start and discards Android's own "ready" signal, so that status isn't proof. Bolo waits for the first sound level. Some recognizers may never send levels; for those it counts as on 1.5 s after the request, because one that can't open the microphone reports an error. In that fallback the sign is an assumption.

Earlier on this branch (`21bb681`): silent spoken replies. "Speaking" is shown only once the speech engine reports that playback started.

## 35.2 What each state means now

| State | Shown when |
|---|---|
| Turning the microphone on | The user tapped; no sound yet |
| Listening | Sound or words have arrived (or the fallback above) |
| Thinking | Bolo is understanding a sentence or carrying out a request |
| Speaking | The speech engine started playback |
| Idle | None of these |

## 35.3 Other findings

| Finding | Status |
|---|---|
| The "couldn't open its data" screen was always dark | **Fixed:** follows the user's theme |
| `scripts/make_icons.py` would have overwritten the icon with one from before v1.8 | **Fixed:** icons come from the logo in the code, and a test compares them |
| Start-up waits for Firebase and the notification plugin with nothing to catch an error | **Fixed in code 2026-12-30** (`core/startup.dart`), tested with fakes, not on a phone. Time limits: Firebase 8 s, session 5 s, notifications 5 s, running at the same time as the local data opens. See below |
| Crashes leave no trace the team can see | **Open.** Crash reporting sends data off the phone: needs a decision and a privacy text |
| Memory, battery, freezes | **Not measured.** Needs a phone |

**When Firebase doesn't start,** "nobody is signed in" and "Firebase didn't answer" are kept apart:

- A guest goes straight into Bolo. The one-time check for old guest data isn't used up, and no new anonymous session starts until it is known who was signed in. It is tried again after launch and when the app comes back to the front.
- If the phone was last used with an account, or that isn't known yet (first start after this update), a screen offers "Try again" or "Continue without an account" instead of an empty guest workspace. Only the word `guest` or `account` is stored for this, never the account.
- Notifications are started again before alarms are set or permission is asked.

**Still open:** opening the local database has no time limit, on purpose: a slow upgrade of the data must not be cut off.

## 35.4 Security and privacy review

Read from the code. No permission, rule, schema or stored data was changed.

| Area | What protects it | What remains |
|---|---|---|
| Microphone | Opens on a tap or the wake word, closes when the app is left; the wake word runs on the phone | V2 and V3 were real gaps, now closed. **Incomplete: more were found and fixed the same day, docs/37** |
| Voice data | Bolo stores no audio and logs codes only | Android's recognizer may use the internet (Google's terms) |
| Data on the phone | Private app storage; Android backup is off | **The database isn't encrypted by Bolo.** It relies on Android's storage encryption and the screen lock |
| Stolen phone | Records, contacts and actions need an unlocked phone; any doubt counts as locked | An unlocked phone in someone else's hands shows everything: Bolo has no lock of its own |
| Account | Firebase sign-in; guests need none | Not re-tested here; server tests can't run on this PC |
| Money | Confirm is always needed; only app code writes, on an unlocked phone | None found |
| Notifications | Money-SMS and reply notices are marked private | Whether reminder titles show on the lock screen follows the phone's own setting |
| Other apps calling Bolo | Services open to the system need Android's own permissions | None found |
| Network | HTTPS, except the user's own PC server on a home network, enforced in code | Plain text on that home network. Don't reuse it for devices |
| Backup and restore | Only to a file the user picks; a password is possible | A backup without a password can be read by anyone who has the file |
| Device pairing | Doesn't exist | docs/34 § 34.4–34.8 before any code |

**For a decision, not done here:** an optional app lock, database encryption, crash reporting.

## 35.5 By evidence

| | |
|---|---|
| Implemented | V1–V7, the error screen, icon generation |
| Tested automatically | All of these; see docs/36 |
| Tested on a physical device | Only the earlier spoken-reply fix (the user's report, no details) |
| Designed, not implemented | Multi-device (docs/34) |
| Depends on future hardware | Hardware mute, far-field hearing |
| Blocked pending approval | Cloud AI, sync, deploys, release |
