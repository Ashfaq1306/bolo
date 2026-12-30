# 37. Bolo listening uninvited: causes and fix

2026-12-30, branch `fix/uninvited-listening`. Reported by the founder: while the phone is used for something else, Bolo opens and listens although nobody said its name. **Not yet run on a phone.** The phone's own log was not seen, so which cause below struck there is inferred.

## 37.1 The main cause

The hands-free listener woke on the name alone. "Bolo" (বলো) is an everyday Bangla word ("say it"), and the offline recogniser is an English model that hears ভালো ("good") as the same word, often with confidence 1.0. Ordinary talk near the phone therefore opened Bolo and its microphone. The earlier "0/15 false alarms" was 15 English clips.

Measured with `scripts/wake_word_eval.py` (synthetic Bangla voices, normal sensitivity; 44 ordinary and deliberately similar sentences):

| | False wakes | Calls ("Hey Bolo") heard |
|---|---|---|
| Name alone, up to v1.9.1 | 412 of 704 (59%) | 31 of 32 |
| Only "Hey Bolo", said on its own | **34 of 704 (5%)** | 20 of 32 |

**These compare settings; they are not real-world rates.** Some sentences were used to choose the word list. False wakes are fewer, not gone: a short phrase such as "যে বলো" can still do it. That is why § 37.2 also limits what a wake may do. Read-aloud news speech (FLEURS, 1.45 h Bangla, 1.05 h English) woke neither the old rule nor "Hey Bolo"; the fault shows in conversation.

## 37.2 What changed

| # | Fault | Now |
|---|---|---|
| W1 | Everyday words woke Bolo | Only "Hey <name>", with nothing before or after it (`WakePhrase`) |
| W2 | A wake opened Bolo and the microphone over the app in use | In use: a notification for 20 s; Bolo opens only on a tap. Screen off or locked: opens as before |
| W3 | "Stop listening" on the notification lasted only until Bolo was next opened | Switches hands-free off for good |
| W4 | After the emergency stop, opening Bolo started the listener again, and Bolo's own microphone was never covered | Both stay off, and Bolo says why |
| W5 | Leaving Bolo while it was speaking or getting ready: the microphone then opened in the background | Checked right before every start; yes/no questions stop too |
| W6 | Android replays the old "start listening" when Bolo is reopened from Recents, and any app could send it | A ticket that works once, only from Bolo itself (`WakeTicket`) |
| W7 | A result arriving just after a stop could still wake Bolo; a call waiting behind a setup screen opened the microphone minutes later | Ignored; expires after 30 s |
| W8 | The listener kept the microphone during calls and other recordings (also Bolo keyboard dictation) | Lets go within about a second, takes it back after |
| W9 | The "never stay deaf" timer did nothing | Listening for the call resumes after 90 s |

W3–W5 have tests that fail without the fix; W1, W6 and the recording rule of W8 have Kotlin tests. The Android parts of W2, W7, W8 and W9 were checked by reading and compiling only.

## 37.3 To check on a phone

1. Hands-free on, use another app and chat in Bangla for 10 minutes. Bolo must not open. Count notifications.
2. In another app say "Hey Bolo", pause: a notification, no microphone. Tap it: Bolo listens.
3. Lock the phone, say "Hey Bolo", pause: Bolo opens. Ten tries; count the misses.
4. Tap "Stop listening" on the notification, open Bolo: You → Assistant shows hands-free off.
5. Emergency stop, close and reopen Bolo: no hands-free notification; the microphone button says why it is off.
6. Make a call, and record a voice message in WhatsApp: the green dot is not Bolo's, and hands-free returns after.
7. Wake Bolo from the lock screen, close it, reopen it from Recents: it must not listen.

## 37.4 Still open

- A recogniser made for Bangla, or a wake word trained on real voices, would reduce both misses and false wakes. A name that isn't a Bangla word (Jarvis, Mina) should do better today; that wasn't measured.
- The wake model is not in git. A build without it has a hands-free switch that does nothing: `scripts/fetch-wake-model.ps1` must run first.
