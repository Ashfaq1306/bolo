# 15. Physical-device test checklist (v1.3 release candidate)

> **v1.4.1:** run these together with [docs/18 § 18.6](18-v1.4-reliability-audit.md), which says which tests may run on a founder's real data and which only on an emulator or a disposable install. Item 2 now means "update over the version currently installed" (v1.4.0). For item 12, part-payments are no longer blocked: follow § 18.6 P9. Never uninstall Bolo on a phone with real data: there is no backup.

**Status: NOT VERIFIED.** Every item below is pending until a founder runs it on a real Android phone and records the result. Automated tests (`flutter test`) and the emulator don't count: there is no real microphone, lock screen behaviour differs, and fonts and OEM skins differ. **Bolo v1.3 is not release-ready until this checklist is done on both founders' phones.**

Record for each phone: model, Android version, OEM skin, Bolo build number, Google app / speech services version (Settings → Voice check), date, tester.

| # | Area | Steps | Expected | Phone 1 | Phone 2 |
|---|---|---|---|---|---|
| 1 | First launch (new install) | Uninstall Bolo, install the build, open it | Language dialog appears once; speaking language preselected from the phone language; both choices are separate; no crash offline (airplane mode) | NOT VERIFIED | NOT VERIFIED |
| 2 | Update install | Install over v1.2.1 with data | No language dialog; speaking language unchanged; all records still there | NOT VERIFIED | NOT VERIFIED |
| 3 | Guest experience | Use without signing in; add a reminder, an expense, a debt | Works fully offline; Settings says data is only on this phone | NOT VERIFIED | NOT VERIFIED |
| 4 | Bangla UI / English UI | Toggle বাংলা/EN on the home screen, then in Settings | Whole UI switches; both controls agree; persists after force-stop and restart | NOT VERIFIED | NOT VERIFIED |
| 5 | Bangla speech | Speaking: বাংলা; say "কাল সকাল দশটায় ক্লাসের কথা মনে করিয়ে দিও" | Card at 10:00 tomorrow | NOT VERIFIED | NOT VERIFIED |
| 6 | English speech | Speaking: English; "Remind me to call Rahim tomorrow at 10 a.m." | Card at 10:00; no extra time question | NOT VERIFIED | NOT VERIFIED |
| 7 | English said to the Bangla recognizer | Speaking: বাংলা; say the sentence of #6 in English | Understood (not "didn't understand"); note what the transcript looked like | NOT VERIFIED | NOT VERIFIED |
| 8 | Banglish speech | Speaking: বাংলা; "amar kalke shokal 9 tay class ache, mone koriye dio" | Reminder 09:00 tomorrow | NOT VERIFIED | NOT VERIFIED |
| 9 | Spoken numbers and money | "রিকশা ভাড়া পঞ্চাশ টাকা", "পাঁচশ পঞ্চাশ টাকা বাজার" | ৳50 / ৳550; Bolo says "… টাকা" once, no decimals | NOT VERIFIED | NOT VERIFIED |
| 10 | Debt direction | "Karim borrowed 1000 taka from me"; "I borrowed 1000 taka from Karim"; "করিম আমার কাছে ৫০০ টাকা পাবে" | Correct direction each time, shown as a sentence ("Karim owes you" / "You owe Karim") | NOT VERIFIED | NOT VERIFIED |
| 11 | Unclear debt | "Karim 500 taka dhar" by voice | Bolo asks "Does Karim owe you, or do you owe Karim?"; answer "he owes me"; card shows "Karim owes you"; nothing saved before Confirm | NOT VERIFIED | NOT VERIFIED |
| 12 | Negated debt / partial repayment | "ami ekhono rahim er taka shodh kori nai"; with an open ৳500 entry: "Karim returned 200 of the 500" | No record; then the card blocks settling and explains part-payments | NOT VERIFIED | NOT VERIFIED |
| 13 | Mic permission denied and recovery | Deny the mic permission, tap the robot; then allow it in Settings and tap again | "needs microphone permission" + Try again / Type instead; works after allowing | NOT VERIFIED | NOT VERIFIED |
| 14 | Transcript editing | After any voice command tap ✎ | Text field prefilled with what was heard; corrected text is understood | NOT VERIFIED | NOT VERIFIED |
| 15 | Correct by voice | Reminder card → "Correct by voice" → "make it 11" | New card at 11:00, same title | NOT VERIFIED | NOT VERIFIED |
| 16 | Lock during a conversation | Start "Add a task…", lock the phone during "When is it due?" | Mic released; no card over the lock screen | NOT VERIFIED | NOT VERIFIED |
| 17 | Wake word while locked | Hands-free on; lock; say the name; then "lunch 300 taka" and "how much did I spend this month" | Only "please unlock" is said; no amounts/titles spoken or shown; unlock prompt appears; after unlocking, the card / answer appears | NOT VERIFIED | NOT VERIFIED |
| 18 | Saving/undoing while locked | Open a card, lock the phone (or wait for timeout), try Confirm / Undo | Refused with "please unlock"; nothing saved | NOT VERIFIED | NOT VERIFIED |
| 19 | Repeating reminders | Create a daily reminder for 08:00 yesterday-dated; ask "what do I have today?" | Today's 08:00 occurrence is listed; home summary shows it | NOT VERIFIED | NOT VERIFIED |
| 20 | Clarification expiry | "Add a task…", wait 2+ minutes without answering, then type "torch jalao" | Torch turns on (the old question did not take it) | NOT VERIFIED | NOT VERIFIED |
| 21 | Repeated listening | Voice request with a TV talking in the background | Bolo stops listening by itself after at most 2 "didn't understand" / 5 automatic turns | NOT VERIFIED | NOT VERIFIED |
| 22 | Web search consent | "bangladesher rajdhani ki" (voice) and typed | Bolo asks first; "no" → "Nothing was sent", Google not opened; "yes" → Google opens with the exact question | NOT VERIFIED | NOT VERIFIED |
| 23 | Background / foreground | Start listening, press Home, return | Mic released; no half-sentence acted on | NOT VERIFIED | NOT VERIFIED |
| 24 | Bluetooth microphone (if available) | Repeat #5 with a Bluetooth headset | Works, or a clear "mic busy" message | NOT VERIFIED | NOT VERIFIED |
| 25 | Offline | Airplane mode: records, reminders firing, record questions, typed commands | All work; speech says it needs internet if the recognizer is online-only | NOT VERIFIED | NOT VERIFIED |
| 26 | Large font / small screen | Android font size largest + display size largest; open cards, Settings, the consent sheet, the language dialog | Nothing cut off; everything scrolls and can be tapped | NOT VERIFIED | NOT VERIFIED |
| 27 | Account change (registered users only) | Sign in/out with a test account during a conversation | No question/card from before carries over | NOT VERIFIED | NOT VERIFIED |

After the run: file the results (with any wrong replies, transcripts with personal data removed) in a GitHub issue and update CAPABILITY_MATRIX.md statuses from "Needs phone" to "Device-tested" only for what passed.
