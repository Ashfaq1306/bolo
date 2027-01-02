# 49. Phone test matrix (v1.9.6)

2027-01-02. For the founders, on two Android phones. **Nothing here has been run on a phone.** Every result starts as "Not tested".

## 49.1 Before you start

> ⚠️ **A test build can't be installed over the public Bolo** (it has another signature), and uninstalling Bolo **deletes its records**. Use phones without your real Bolo. If that isn't possible, make a backup first and open it on the other phone to check it.

- **Phones:** P1 a Google or near-Google phone; P2 a Samsung, Xiaomi, Oppo, Vivo or Realme, cheaper and older if possible. Write down model, Android version and RAM.
- **Build:** `flutter build apk --debug` from this code. Rows marked 🔒 need a signed release build, which needs your approval.
- **Made-up records only.** Messages go only to your own second number, or to someone who knows about the test.
- **Evidence:** a screenshot or screen recording, named with the test ID. Bolo hides itself from screenshots while its lock is on: photograph the phone with another one.
- **Results:** *Pass*, *Fail* or *Not tested*, one for each phone. Write what you saw even when it passed. Anything unclear is a fail.
- **Severity** is how bad a failure would be. A failed **Critical** or **High** row stops the release.

**Standard records (S):** expense "spent 250 taka on lunch"; income "got salary 5000 taka"; debt "Karim borrowed 700 taka from me", then a part-payment of 200; task "buy eggs tomorrow"; a note; a budget for food of 3,000; a savings goal with one deposit of 500; a reminder 2 hours ahead. Nine kinds of record.

## 49.2 The matrix

| ID | Feature | Preconditions | Steps | Expected | Evidence | Severity | Actual P1 / P2 | Result P1 / P2 |
|---|---|---|---|---|---|---|---|---|
| **A** | **Backup and restore** | | | | | | | |
| A1 | Backup without password | S saved | You → Backup & restore → Create a backup file → No password → save to the phone | "Backup saved" with the right number of records | Screenshot, file | Critical | | Not tested / Not tested |
| A2 | Backup with password | S saved | The same, with the password typed twice → OK | The dialog closes normally, then "password-protected". No red screen | Screen recording | Critical | | Not tested / Not tested |
| A3 | Password mistakes | – | Try 5 characters; then two different passwords | Both explained, no file made | Screenshot | Low | | Not tested / Not tested |
| A4 | Backup to Google Drive | Drive installed | As A1, choose Drive | "Saved", or plainly "couldn't check it" | Screenshot of Bolo and Drive | High | | Not tested / Not tested |
| A5 | Restore on the other phone | A2's file, Bolo empty there | Restore from a file → password → read the question → Restore | Says first how many are added; afterwards all 9 kinds are there with the same amounts, dates and debt direction | Screenshots of every list on both phones | Critical | | Not tested / Not tested |
| A6 | The same file again | After A5 | Restore it once more | "Nothing new to restore", nothing doubled | Screenshot | High | | Not tested / Not tested |
| A7 | Replacement warning | After A5 | Change the lunch to 300 on the phone that made A2, make a new backup, restore it on the other | Says 1 will be replaced; only that one changes | Screenshot of the question | High | | Not tested / Not tested |
| A8 | Cancel | A backup file | Start a restore, press Cancel | Nothing changed | Screenshot | High | | Not tested / Not tested |
| A9 | Deleted record | A backup, then delete the task | Restore | The task comes back; nothing else disappears | Screenshot | High | | Not tested / Not tested |
| A10 | Wrong password | A2's file | Type another password | "Wrong password, or the file is damaged"; nothing changed | Screenshot | High | | Not tested / Not tested |
| A11 | Damaged file | A copy of A1's file cut in half on a computer | Restore | Refused, nothing changed | Screenshot, record counts | Critical | | Not tested / Not tested |
| A12 | Restore interrupted | A file with many records, Bolo empty | Tap Restore and at once close Bolo from recent apps; open it; restore again | Either nothing or everything is there, and the second time completes it. No doubles | Counts before and after | Critical | | Not tested / Not tested |
| A13 | Debts and payments | After A5 | Open Karim's debt | 500 left of 700, the 200 payment in its history | Screenshot | High | | Not tested / Not tested |
| A14 | Restored reminder | Reminder still ahead in the file | Restore, don't open Bolo again, wait | It rings on the restored phone | Photo with the time | High | | Not tested / Not tested |
| A15 | Old account's backup | B2's phone | Make a backup, restore it on the same account | Its notes, income, budgets and savings are in it too | Screenshots | Critical | | Not tested / Not tested |
| **B** | **Accounts** | | | | | | | |
| B1 | Guest | New install | Open Bolo, save S, restart the phone | No sign-in asked, everything there | Screenshot | Critical | | Not tested / Not tested |
| B2 | Old account opens | A phone that still has a **disposable** old account | Open Bolo | The account's records are shown | Screenshot | Critical | | Not tested / Not tested |
| B3 | No sign-out offered | B2 | You → App and account; then Privacy and data | No sign-out button or mention; backup and "Delete account?" are there | Screenshots | High | | Not tested / Not tested |
| B5 | Session ends by itself | B2, login disabled in Firebase for the **test account only** | Open Bolo, go online, restart Bolo | You explains that nothing was deleted; no empty screen without a word | Screenshot | High | | Not tested / Not tested |
| **C** | **Messages** (Screen control on) | | | | | | | |
| C1 | WhatsApp | Chat with your own second number | "send hello to …" → WhatsApp → check name, number and words → yes | Send pressed once; "I pressed Send. Your message … is now in the WhatsApp chat" | Screen recording | Critical | | Not tested / Not tested |
| C2 | SMS, Google Messages | It is the SMS app | The same with SMS | The same, one SMS | Screen recording | Critical | | Not tested / Not tested |
| C3 | SMS, the maker's app | Samsung Messages or similar is the SMS app | The same | As C2, or Bolo leaves Send to you and says so | Screen recording | High | | Not tested / Not tested |
| C4 | You press Send first | C2 | Confirm, then press Send yourself before Bolo does | "already in the SMS chat. I didn't press Send", or "check there". Never "ready to send". One SMS | Screen recording | High | | Not tested / Not tested |
| C5 | The same in WhatsApp | C1 | As C4 | As C4 | Screen recording | High | | Not tested / Not tested |
| C6 | Text changed | C1 or C2 | While Bolo waits, change a word | Not pressed | Screen recording | Critical | | Not tested / Not tested |
| C7 | Another chat | C1 | While Bolo waits, open another chat with someone who knows | Nothing pressed there | Screen recording | Critical | | Not tested / Not tested |
| C8 | Offline | Flight mode | C1 | No claim that it was delivered | Screenshot | High | | Not tested / Not tested |
| C9 | Two contacts, one name | Two test contacts called the same | Send to that name | Bolo asks which; the number is shown | Screenshot | Critical | | Not tested / Not tested |
| C10 | "No" | – | C1, but say or tap no | Nothing opened, nothing sent | Screen recording | Critical | | Not tested / Not tested |
| C11 | Emergency stop | C1 | Press it while Bolo waits | Nothing pressed | Screen recording | Critical | | Not tested / Not tested |
| C12 | Screen control off | Switch it off | C1 | The message is ready, you tap Send, and Bolo says so | Screenshot | Medium | | Not tested / Not tested |
| C13 | Bangla | Bolo in Bangla | C1 with a Bangla message and name | As C1, in Bangla | Screen recording | High | | Not tested / Not tested |
| **D** | **App lock** | | | | | | | |
| D1 | Turn on, PIN | Phone has a PIN | You → Privacy and data → Lock Bolo | The phone asks; then locked from now on | Photo | High | | Not tested / Not tested |
| D2 | Fingerprint and face | Registered on the phone | Close Bolo, open it, unlock with each | Opens. A wrong finger doesn't | Photo | High | | Not tested / Not tested |
| D3 | Cancel | D1 | Open Bolo, press back at the question | "Bolo is locked", no records visible | Photo | Critical | | Not tested / Not tested |
| D4 | Recent apps | D1 | Open recent apps | Bolo's picture shows no records | Photo | High | | Not tested / Not tested |
| D5 | After a time | D1, 1 minute | Leave for 30 s, then for 90 s | Open; then locked | Photo | High | | Not tested / Not tested |
| D6 | Phone locked | Hands-free on | With the phone locked: "Hey Bolo", "how much did I spend?" | The phone must be unlocked first. No amounts said | Video | Critical | | Not tested / Not tested |
| D7 | Screen lock removed | D1 | Remove the phone's PIN, open Bolo | Opens; the owner isn't shut out | Photo | High | | Not tested / Not tested |
| **E** | **Voice and "Hey Bolo"** | | | | | | | |
| E1 | Microphone | First use | Tap the microphone, allow, speak | "Listening" appears only when it listens; the words are right | Screen recording | High | | Not tested / Not tested |
| E2 | Permission refused | Microphone denied | Tap the microphone | Explained; typing works | Screenshot | Medium | | Not tested / Not tested |
| E3 | 20 sentences | List written before, half Bangla, two speakers | Say each once | Count the right ones, per language and phone. A wrong one is never saved without a question | Table with what was heard | High | | Not tested / Not tested |
| E4 | "Hey Bolo" | Hands-free on, quiet room | 20 times each at 1 m and 3 m, three people | Count the answers. **No pass mark yet**: this is the first real measurement | Table | Medium | | Not tested / Not tested |
| E5 | False wakes | Hands-free on | 2 hours of television or talk nearby | Count; the microphone never opens in another app | Count, screenshots | High | | Not tested / Not tested |
| E6 | Microphone taken away | Hands-free on | Turn the permission off in Android | Listening stops, and Bolo shows it | Screenshot | High | | Not tested / Not tested |
| E7 | After a restart | Hands-free on | Restart the phone | Bolo asks for one tap; doesn't listen before | Photo | High | | Not tested / Not tested |
| E8 | Spoken yes/no | Voice answers on; ask by voice | At "Send …?" let someone else in the room talk | Only a clear yes counts. Note whether another person's "yes" is taken | Screen recording | High | | Not tested / Not tested |
| E10 | Typed request | Voice answers on, microphone allowed | Type "call 01…" (your second number), then "send a message to …" | Bolo asks aloud, but the microphone stays closed: no microphone sign from Android. Tapping and typing answer it | Screen recording | High | | Not tested / Not tested |
| E9 | Battery | Hands-free on, full battery | 8 hours lying still, then the same with it off | Write down both | Battery page | Medium | | Not tested / Not tested |
| **F** | **Offline and network** | | | | | | | |
| F1 | Start offline | Flight mode | Close and open Bolo | Opens within 10 s; records there | Screen recording | Critical | | Not tested / Not tested |
| F2 | Save offline | Flight mode | Save S by typing | All saved after Confirm | Screenshots | Critical | | Not tested / Not tested |
| F3 | Network back | F2 | Go online, wait 5 min | Nothing doubled or missing | Counts | High | | Not tested / Not tested |
| F4 | Guest records stay here | Guest, S saved, online | A founder looks at the **development** Firebase project, read only | No record of this phone there | Screenshot without personal data | Critical | | Not tested / Not tested |
| F5 | Weak network | 2G only, or the edge of Wi-Fi | Start Bolo, ask the weather | No frozen screen; a plain message if it fails | Screen recording | Medium | | Not tested / Not tested |
| **G** | **Alarms and reminders** | | | | | | | |
| G1 | Reminder | Notifications and exact alarms allowed | "remind me to drink water in 5 minutes", lock the phone | Rings within a minute of the time | Photo with the time | Critical | | Not tested / Not tested |
| G2 | After a restart | Reminder in 15 min | Restart, don't open Bolo | Rings | Photo with the time | Critical | | Not tested / Not tested |
| G3 | Overnight | Reminder for the next morning | Leave the phone unplugged, Bolo closed from recent apps | Rings on time | Photo with the time | Critical | | Not tested / Not tested |
| G4 | Battery saver | P2's own battery saver on | G1 with 30 min | Rings, or Bolo had warned | Photo | High | | Not tested / Not tested |
| G5 | Not allowed | Exact alarms or notifications off | Save a reminder | Bolo says that it may be late or silent | Screenshot | High | | Not tested / Not tested |
| G6 | Deleted or done | Reminder in 5 min | Delete it in Plan | Doesn't ring | Note | High | | Not tested / Not tested |
| G7 | Timer | – | "set a timer for 2 minutes"; another, then "turn off the timer" | The first rings; the second stops | Screen recording | High | | Not tested / Not tested |
| G8 | Title on the lock screen | Titles hidden in You → Notifications | G1 | The title isn't on the lock screen | Photo | Medium | | Not tested / Not tested |
| **H** | **Update and everything else** | | | | | | | |
| H1 | 🔒 Update over v1.9.4 | v1.9.4 from the website, S saved, a reminder ahead, lock on | Install the signed new build over it | Records, settings, lock and reminder kept | Screenshots before and after | Critical | | Not tested / Not tested |
| H2 | Look | – | Every tab in light and dark, Bangla and English, largest text | Readable, nothing cut | Screenshots | Medium | | Not tested / Not tested |
| H3 | Money needs a tap | – | Type "spent 250 taka on lunch", close the card | Nothing saved | Screenshot | Critical | | Not tested / Not tested |
| H4 | Opposites | – | "turn off silent mode"; "don't call …" | Sound back on; no call | Screen recording | High | | Not tested / Not tested |
| H5 | Name | – | You and Bolo → Name → type → Save | Dialog closes normally | Screen recording | Medium | | Not tested / Not tested |
| H6 | Permissions | – | Turn each off in Android, then use its feature | Explained, no crash | Screenshots | Medium | | Not tested / Not tested |
| H7 | A day of use | Both phones | Use Bolo normally with made-up records for a day | No crash, no "isn't responding" | Notes | High | | Not tested / Not tested |
| **K** | **Encryption test app** (separate app, docs/42 § 42.7) | | | | | | | |
| K1 | Checks | Installed | Tap 1, then 2 | 11 PASS | "Copy the report" | Medium | | Not tested / Not tested |
| K2 | Speed | K1 | Tap 3 | Write down the numbers | Report | Medium | | Not tested / Not tested |
| K3 | Restarts | K1 | Close and open the app; restart the phone; open it | PASS, the phone restart is counted | Report | High | | Not tested / Not tested |
| K4 | New fingerprint or PIN | K1 | Change the phone's PIN, add a fingerprint, open the app | PASS: the key survives | Report | High | | Not tested / Not tested |
| K5 | Reinstall | Backup saved (4) | Uninstall, install, restore (5) | Every record the same | Report | High | | Not tested / Not tested |

Sign-out is hidden since 2027-01-02, so its rows (B4, B6, B7) are gone. They come back with it.

## 49.3 Can't be run today

| Rows | Why | What would help |
|---|---|---|
| A15, B2, B3, B5 | Bolo has no sign-in, so they need a phone that still has an old **test** account | If none exists: a test build that talks to the Firebase emulators on a computer, as `prototypes/firestore_cache_test` does |
| H1 | Needs a build signed with the release key | Your approval |

## 49.4 If time is short

A2, A5, A11, C1, C2, C4, C7, D3, D6, F2, G2, G3, H1 and H3, on both phones: about half a day, plus one night for G3.
