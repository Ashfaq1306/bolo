# 36. Bolo v1.9.1: testing report

2026-12-30. Flutter 3.47.7, Linux PC. Version `1.9.1+15`, uncommitted, not released.

## 36.1 Automatic checks

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test` | **825 passed**, 0 failed (796 before v1.9.1; 13 for the start-up fix, `startup_test.dart`) |
| Kotlin `:app:testDebugUnitTest` | 51 tests, 0 failed, 3 skipped, in a temporary copy |
| Android resources (`:app:processDebugResources`) | Compile, including the new icon layers |
| Frozen held-out sets | Not changed |
| `functions/`, Firestore rules, `server/` tests | **Not run:** Node and uv aren't on this PC. That code wasn't changed |

New: `voice_states_test.dart` (8), `brand_icon_test.dart` (2), one pairing-preview test plus four small-phone runs, one error-screen test. Changed on purpose: the icon background in `v18_design_test.dart`, and one listening test that now has to say the microphone is on.

## 36.2 Looked at by eye, on rendered pictures

Home, listening, starting, conversation, welcome, Bolo Home, the pairing preview (Bangla and English) and the logo, in dark and light where both apply; the icon under circle and rounded masks and from 32 to 560 px. This caught two mistakes, now fixed: "Listening for…" was shown before the microphone was on, and Bangla steps had English digits.

Plan, Finance, Explore and Settings pages weren't redesigned in v1.9.1.

## 36.3 On a physical phone

| What | Result |
|---|---|
| Spoken replies (test build of `21bb681`) | The user: "The app is working perfectly." Phone model, languages and headset use weren't recorded |
| **Everything new in v1.9.1** | **Not tested on a phone** |

## 36.4 To check on a phone

1. Tap the microphone: "Turning the microphone on…", then "Microphone is on". Speak at that moment: is the first word kept? **If the first message stays for more than 2 seconds, report the phone model.**
2. Tap the microphone and Stop at once, ten times. The phone's green microphone dot must go out each time.
3. Tap the microphone and press Home at once. The dot must go out.
4. With hands-free on: say "Hey Bolo", ask something with a long answer, then a follow-up.
5. Ask the weather with online answers on: "Thinking", then the answer.
6. Reply in Bangla, English and mixed; once with Bluetooth; once interrupted.
7. The icon on the launcher, with themed icons, on the launch screen and in a notification.
8. Install over v1.9.0: every record is still there.
9. Start Bolo in flight mode, then after a restart of the phone: it must open each time. Reminders set before still ring.
10. Light, dark and "follow the phone" without a restart.

No claim is made about better Bangla recognition: nothing in v1.9.1 changes it.
