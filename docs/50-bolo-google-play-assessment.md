# 50. Google Play: what today's Bolo would meet

2027-01-02. From Google's public pages, read on that day, and the manifest of v1.9.5. **No legal advice, no decision by Google, nothing submitted, nothing removed.** It replaces the general statements in docs/22 C1.

**Answer: today's sideloaded build would most likely be rejected. A Play version has to differ**: no call log, accessibility without the planning assistant behind it, and SMS only if Google grants an exception.

## 50.1 By permission

| Used for | Google's rule | Bolo | Outlook |
|---|---|---|---|
| **SMS** (`READ_SMS`, `RECEIVE_SMS`): money SMS, latest SMS | Only the default SMS, phone or assistant app, or an approved exception. One exception is "SMS-based money management", for apps that track and manage a budget [1] | Money SMS could fit. Reading the latest SMS aloud doesn't | Possible, for money SMS only. Google decides |
| **Call log** (`READ_CALL_LOG`): who called, call back | The same, and no listed exception fits [1] | Not a default handler | **Remove from the Play build**, or become the phone's default assistant |
| **Accessibility**: screen control, pressing Send, typing | An app may not use it to plan and carry out actions by itself. Fixed, rule-based automation is allowed. Needs a declaration, a video, and a clear notice with consent inside the app [2] | Every action is asked for and confirmed, and its rules are fixed. But Bolo calls itself an assistant, and Google names assistants as not being accessibility tools. `isAccessibilityTool="false"` is right | **Highest risk.** Ask Google before building on it, or leave it out. Connecting an AI that chooses actions would make it worse |
| **Microphone** in the background: "Hey Bolo" | Allowed for voice commands to an assistant; declaration and a video of the user starting it [3] | Off by default, with a notification | Likely, with the declaration |
| **Notification access** | The pages read don't name it. The user-data rules apply: notice, consent, only what is needed | Read when asked; reply help sends a chat to the user's own PC when asked | Unclear. Check before submitting |
| **Exact alarms** (`SCHEDULE_EXACT_ALARM`) | The user grants it; `USE_EXACT_ALARM` is only for alarm, timer and calendar apps [4] | The right one is used | Fine |
| **Full-screen alerts** | By default only for alarm and calling apps; declaration [3] | Used for hands-free on the lock screen | Likely not granted by default; Bolo must work without it |
| **Contacts** | From 2027-01-27 broad access is restricted [4] | Name → number | The contact picker instead, or a declaration |
| **Location** (approximate) | Changes from 2027-01-27 [4] | Only when asked | Probably fine; read the new text |
| Display over apps, system settings, battery exemption | Each has its own limits; not read in detail | Hands-free, brightness | Check, and drop what the Play build doesn't need |

## 50.2 Also required

| Item | State |
|---|---|
| Public privacy policy, data safety form | Missing |
| Account deletion in the app **and** on a web page, if accounts can be created [5] | Not required while nobody can create one. Required with sign-up |
| Notice and consent for accessibility, shown in normal use, not only in settings or a policy | **Missing.** Bolo opens Android's settings after one sentence; the text is in Android's own service description |
| Updater | Bolo offers its own APK updates. Play apps must update through Play: turn it off there |
| Production Firebase project | Missing (ADR-12) |

## 50.3 Recommendation 🔑

Two builds from one code base. **Nothing was changed.**

| | Website | Play |
|---|---|---|
| Call log, latest SMS aloud | Yes | No |
| Money SMS | Yes | Only with Google's exception; otherwise paste or share the SMS |
| Pressing Send, screen control, typing | Yes | No at first: the message is prepared, the user taps Send |
| "Hey Bolo" | Yes | Yes, with declaration |
| Updates | Bolo's own | Play |
| Records, reminders, budgets, backup, lock, voice | Yes | Yes |

Becoming the phone's **default assistant** might open SMS and call log under [1]. It is a bigger job (a real assistant service), and every user would have to choose Bolo for it.

**Decide:** P1 is Play a goal for this year? P2 two builds as above? P3 should someone with Play experience check the accessibility question first?

## 50.4 Sources and limits

1. [SMS and call log permissions](https://support.google.com/googleplay/android-developer/answer/10208820); changes take effect on 2027-01-27
2. [AccessibilityService API](https://support.google.com/googleplay/android-developer/answer/10964491)
3. [Foreground services and full-screen intents](https://support.google.com/googleplay/android-developer/answer/13392821)
4. [Permissions and sensitive APIs](https://support.google.com/googleplay/android-developer/answer/16558241)
5. [Account deletion](https://support.google.com/googleplay/android-developer/answer/13327111)

Not read: the preview articles 17225965 and 16909972, and the separate pages for display over apps and battery exemption. The updater row, and "outlook" everywhere, are our judgement. Read all pages again before a submission: several change this month.
