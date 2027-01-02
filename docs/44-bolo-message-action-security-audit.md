# 44. Sending messages: security audit (v1.9.5)

Covers the v1.9.4 feature where Bolo presses Send for a WhatsApp message or SMS. Done by reading the code and with unit tests. **v1.9.6 (2027-01-02): SMS works on an emulator with Google Messages, after four fixes (§ 44.7). WhatsApp and every real phone: still not tested.**

## 44.1 The path

| Step | Where | Check |
|---|---|---|
| Who | `pickContact` | Remembered person, exact number, one match, or the user chooses |
| Ask | `VoiceConfirmSheet` | Whole message, name, app and (new) number; tap or a clear "yes" |
| Open | `composeWhatsapp` / `composeSms` | The chat is opened **by number**, not by name |
| Look | `SendRules.kt` | The right app in front, exactly these words in the box, this chat's title, one Send button, twice in a row, and the words once more right before the press |
| Press | `BoloAccessibilityService.pressSend` | Once |
| Report | `tool_executor.dart` | Only what was seen |

## 44.2 The questions asked

| Question | Answer |
|---|---|
| Is the confirmation bound to the message? | Yes. The same values are shown, opened and checked on screen; nothing is stored in between |
| Can the recipient change afterwards? | Not in Bolo. On screen, another chat is refused |
| Can an old "yes" be used again? | No. It is the answer to one open question and lives for one call. Looking for Send stops after 9 s, or 15 s when the button was already found |
| Can one approval send another message? | No: other words in the box are refused |
| Can a retry send twice? | Bolo never presses twice or retries. The same request within 4 s is refused; later it asks again |
| Wrong button? | "Send money", "Send payment" and two Send buttons are refused |
| Another app? | The package is checked at every look. Private apps, Settings and system screens are never touched |
| WhatsApp changes its screen? | Nothing is pressed, and the user is told to tap Send |
| Emergency stop? | Checked before every look |

## 44.3 Found and fixed

| # | Problem | Severity | Fix |
|---|---|---|---|
| M1 | "Sent" was said when the words left the box, also if the user had opened another chat or deleted the text | High (honesty) | The message must be seen as a new one in that chat; otherwise "couldn't see whether it went" |
| M2 | SMS apps don't name their title, so **any** text on screen could count as it, also a message containing the person's name | High | Text inside lists no longer counts |
| M3 | A message saying "Send" could count as the button | Medium | Same |
| M4 | The question showed only the name; two contacts can share one, and a remembered person can have an old number | Medium | The number is shown on its own line (not read aloud) |
| M5 | If Send itself wasn't clickable, up to four levels above it could be pressed, possibly a whole bar | Medium | Only a small wrapper |
| M6 | "Sent to Rahim" sounded like delivery. WhatsApp shows a message in the chat even without internet | Medium (honesty) | "I pressed Send. Your message to Rahim is now in the WhatsApp chat." |

The new rules are stricter, so Bolo may more often leave Send to the user. That is intended.

## 44.4 What Bolo says

| State | Words |
|---|---|
| Prepared, not pressed | "The message is ready in WhatsApp. Tap Send there." |
| Pressed and seen in the chat | "I pressed Send. Your message to … is now in the WhatsApp chat." |
| Pressed, not seen | "I pressed Send …, but couldn't see whether it went. Please check there." |
| The user pressed first (v1.9.6) | "Your message to … is already in the SMS chat. I didn't press Send." |
| The words are no longer in the box (v1.9.6) | "I didn't press Send, and I can't see the message waiting …. Please check there whether it went before sending it again." |
| Not opened | "That didn't work" |
| Delivered, read | Never said: WhatsApp and SMS apps don't tell other apps |

## 44.5 Remaining risks

- Between the last look and the press there is still a moment in which the screen can change.
- "Yes" can be spoken by anyone near the unlocked phone.
- Two chats with the same title can't be told apart on screen; opening by number protects here.
- The screen rules are known from WhatsApp's and Google Messages' names, not from tests on phones. Google Messages was checked on an emulator; other SMS apps were not.
- Google Play may not allow this use of accessibility (docs/22 C1).

## 44.6 Unchanged limits

No OTP, password, card or PIN text; no money transfers; no banking apps; no pay, buy, confirm or delete buttons.

## 44.7 v1.9.6: tried with a real SMS app, on an emulator

Android 15, offline, Google Messages, a made-up contact and number. Nothing could leave the computer.

| Found | Fix |
|---|---|
| Bolo usually didn't press Send. Each look took 1 to 5 s there, and two in a row were needed within 9 s | 6 s more, only once the button was found |
| It gave "no text" as the reason although the text was there | The last look counts |
| After pressing it said "couldn't see whether it went", although the message was in the chat. Google Messages describes its rows in its own way | That form is recognised, and its title field too |
| If the user pressed Send first, Bolo said the message was ready | Two new answers, § 44.4 |

| Tried after the fixes | Result |
|---|---|
| Bolo sends | Pressed once, one SMS, "now in the SMS chat" |
| The user presses first | "already in the SMS chat", one SMS |
| The user deletes the text | "check there", no SMS |
| The user leaves the chat | "check there", no SMS |

For the last three, Bolo was made to wait longer in a throwaway build. Delivery is still never claimed.
