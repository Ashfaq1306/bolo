# 44. Sending messages: security audit (v1.9.5)

Covers the v1.9.4 feature where Bolo presses Send for a WhatsApp message or SMS. Done by reading the code and with unit tests. **Never tried on a phone with real WhatsApp or SMS apps.**

## 44.1 The path

| Step | Where | Check |
|---|---|---|
| Who | `pickContact` | Remembered person, exact number, one match, or the user chooses |
| Ask | `VoiceConfirmSheet` | Whole message, name, app and (new) number; tap or a clear "yes" |
| Open | `composeWhatsapp` / `composeSms` | The chat is opened **by number**, not by name |
| Look | `SendRules.kt` | The right app in front, exactly these words in the box, this chat's title, one Send button, twice in a row |
| Press | `BoloAccessibilityService.pressSend` | Once |
| Report | `tool_executor.dart` | Only what was seen |

## 44.2 The questions asked

| Question | Answer |
|---|---|
| Is the confirmation bound to the message? | Yes. The same values are shown, opened and checked on screen; nothing is stored in between |
| Can the recipient change afterwards? | Not in Bolo. On screen, another chat is refused |
| Can an old "yes" be used again? | No. It is the answer to one open question and lives for one call. Looking for Send stops after 9 s |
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
| Not opened | "That didn't work" |
| Delivered, read | Never said: WhatsApp and SMS apps don't tell other apps |

## 44.5 Remaining risks

- If the user taps Send themselves while Bolo is still looking, Bolo says the message is ready although it has gone. Nothing is sent twice by Bolo.
- "Yes" can be spoken by anyone near the unlocked phone.
- Two chats with the same title can't be told apart on screen; opening by number protects here.
- The screen rules are known from WhatsApp's and Google Messages' names, not from tests on phones.
- Google Play may not allow this use of accessibility (docs/22 C1).

## 44.6 Unchanged limits

No OTP, password, card or PIN text; no money transfers; no banking apps; no pay, buy, confirm or delete buttons.
