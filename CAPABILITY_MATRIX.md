# Bolo capability matrix

What Bolo can really do on an Android phone, and how sure we are. Updated **2027-01-01 (v1.9.5)**; sections name the version they were written for.

Status values (only these):

| Mark | Meaning |
|---|---|
| ✅ **Tested** | Implemented and tested (unit tests and/or the Android 17 emulator, release build) |
| 📱 **Needs phone** | Implemented, but it needs testing on a physical phone (real voice, real contacts, real WhatsApp…) |
| 🟡 **Partial** | Works in a limited form (the limit is written next to it) |
| ⛔ **Android blocks** | Android or Google Play doesn't allow normal apps to do this |
| 🔑 **Needs authorization** | Needs an outside account, key or approval first |
| ⏳ **Not yet** | Not implemented |

"Tested on the emulator" means: a release (obfuscated, R8-shrunk) x86_64 build of v1.2.0, typed commands, results checked against Android's own state (`dumpsys`, the camera service log, the Clock app's scheduled alarms…). Typed commands were used because the emulator has no microphone input.


## Product areas (shell, Plan v2, Finance v2 on main; budgets and savings on branch `feature/budgets-savings`; unreleased)

The app now has five areas: Home, Plan, Finance, Explore, You. Every capability listed in the app, with its status (45 available, 2 need setup, 33 coming soon), is in [docs/16 § 16.5](docs/16-product-structure-and-capabilities.md#165-capability-matrix-generated-from-the-registry-2026-12-02-budgets-and-savings), generated from the in-app registry. This matrix stays the detailed record of *how well* the working capabilities work on a phone.

| Capability | How | Status |
|---|---|---|
| Five-tab navigation, lazy tabs, Android back → Home | `AppShell` | ✅ Tested (widget tests) · 📱 phone check pending |
| Status pages for unbuilt capabilities (Coming soon / Needs setup) | `FeatureInfoScreen`, from the registry | ✅ Tested |
| "Try asking" suggestions on Home | fill the type box; checked against the real pipeline | ✅ Tested |
| "Summarize this PDF", "translate…", "help me prepare for my exam", "make a budget" | Bolo says it's planned and points to Explore (fallback path only) | ✅ Tested |
| Daily planner, Notes, Completed (Plan v2) | Plan tab tools; local records; notes on this phone only | ✅ Tested (unit + widget) · 📱 phone check pending |
| "Plan my day" / "আমার দিনটা সাজিয়ে দাও" / "aajker plan ta bolo" | today's plan from local records (`query_records`) | ✅ Tested (held-out set 6: 15/15) |
| "Take a note: …" / "নোট করো …" / "note koro …", "show my notes" | `add_note` (review sheet, saved only on Save, unlock needed), `show_notes` | ✅ Tested (held-out set 6: 15/15) · 📱 phone check pending |
| Income (Finance v2): card + Confirm, by voice "beton pelam 30000 taka" | local `incomes`; financial intent `add_income` | ✅ Tested (held-out set 7: income 18/18) · 📱 phone check pending |
| Part-payments of debts, payment history | card "amount paid back"; overpaying refused; history per debt | ✅ Tested (unit + widget) · 📱 phone check pending |
| Monthly reports | last 12 months, computed on the phone | ✅ Tested (unit + widget) |
| "How much did I earn this month?" | `query_records` `income_month` | ✅ Tested (held-out set 7: 6/6) |
| Budgets (monthly limit per category or overall; near/over warning on Finance) | local `budgets`; progress from this month's expenses | ✅ Tested (unit + widget) · 📱 phone check pending |
| Savings goals (put in / take out with Confirm, history) | local `savings_goals`, `savings_deposits` | ✅ Tested (unit + widget) · 📱 phone check pending |
| "Set a food budget of 6000 taka", "am I over budget?", "I want to save for a laptop", "how much have I saved?" | `show_budgets` (pre-filled editor), `show_savings`, `query_records` budget/savings status | ✅ Tested (held-out set 8: 36/36) |
| "Borrowed 5000 taka from Kamal" (no subject) | asks who owes whom (`add_ledger`), with the right name | ✅ Tested (practice set) |
| "What do I have today / tomorrow?", "কালকে আমার কী কী কাজ আছে?" | `query_records` `today_plan`, `tomorrow_plan` | ✅ Tested (practice set) |

## v1.9.5: accounts, backup, messages (unreleased, docs/45)

| Capability | How | Status |
|---|---|---|
| Sign out of an old account | You → App and account. Deletes nothing; no way to sign in again yet | ✅ Tested (fakes) · 📱 phone check pending |
| Create an account, sign in, reset a password | docs/47 | ⏳ Not yet |
| Delete an account | Explained in the app; needs a server function | ⏳ Not yet |
| Backup of everything kept on the phone, accounts included | Written file is read back | ✅ Tested (unit + widget) · 📱 reading back pending |
| Restore never deletes; says first what it replaces; refuses damaged files | `backup_service.dart` | ✅ Tested (unit + widget) |
| Number shown before a message; result only as seen on screen | docs/44 | ✅ Tested (unit) · 📱 WhatsApp and SMS apps pending |
| What each permission does, and how to turn it off | You → Phone access | ✅ Tested (widget) |

## v1.9.2: trust and reliability (unreleased, docs/39)

| Capability | How | Status |
|---|---|---|
| App lock, off by default, with the phone's fingerprint, face or PIN | You → Privacy and data; no new permission | ✅ Tested (unit + widget) · 📱 phone check pending |
| Named days, dates, "at 10", "in the morning"; unclear ones asked or noted on the card | on the phone, `date_words.dart` | ✅ Tested (practice set, not an accuracy score) |
| "Kamal ke 500 taka diyechilam": loan or spending? | asks, never guesses | ✅ Tested |
| Says when Android refused a reminder's alarm | `SaveResult.problem` | ✅ Tested (fakes) · 📱 phone check pending |
| Music turns down while Bolo speaks and comes back; a call stops Bolo | `SpeechFocus.kt` | 🟡 Partial: unit tests only · 📱 phone check pending |
| What is kept where, in plain words | You → Privacy and data | ✅ Tested (widget) |

## Ecosystem (docs/30–33, unreleased)

| Capability | How | Status |
|---|---|---|
| Search every function and setting (Bangla, English, Banglish) | on the phone; `feature_search.dart` | ✅ Tested (widget tests) · 📱 phone check pending |
| Premium, Business, Government plans | You → Plans describes the intention. No price, billing, accounts or cloud AI | ⏳ Not yet |
| Bolo Home (a physical Bolo for the home) | You → Bolo Home is a design concept with disabled controls. No device, pairing or connection exists | ⏳ Not yet |

## Phone access and background (v1.4.0)

Every item is opt-in: Android's own dialog/page on first use, or You → Phone access. Details and safety rules: [docs/16 § 16.13](docs/16-product-structure-and-capabilities.md), policy: docs/03.

| Capability | How | Status |
|---|---|---|
| "Where am I", "share my location", weather where you are | coarse location; share sheet (confirmed); weather rounded ~10 km | ✅ Tested (emulator, mock location) · 📱 phone check pending |
| "What's on my calendar today/tomorrow/this week"; events in the briefing | `READ_CALENDAR` | ✅ Tested (emulator, test calendar) |
| "Who called me", missed calls, "call back the last caller" | `READ_CALL_LOG`; call back confirmed | ✅ Tested (emulator, simulated call) |
| "Read my notifications", "who messaged me on WhatsApp" | notification access; OTPs, private apps, excluded contacts skipped | ✅ Tested (emulator, posted notifications) · 📱 real WhatsApp pending |
| "Read my latest SMS" | `READ_SMS`; OTP/PIN messages dropped on the phone | ✅ Tested (emulator SMS) |
| Money SMS: bKash/Nagad/Rocket/bank SMS → cards you confirm; optional alert | `READ_SMS`, `RECEIVE_SMS`; parser `money_sms.dart` | ✅ Tested (unit: 8 formats; emulator: bKash, Rocket, alert → screen → card → saved) · 📱 real bank formats pending |
| Screen control: back, home, recents, notifications, quick settings, screenshot, lock, read, scroll, tap by name | accessibility service (user-enabled); risky buttons/private apps/settings refused | ✅ Tested (emulator, Messages app) · 📱 phone check pending |
| Brightness up/down/%/max/min/auto | "Modify system settings" | ✅ Tested (emulator; value read back) |
| Keep running in the background | battery-optimisation dialog | ✅ Tested (emulator) |
| Hands-free back after a restart/update | notification → one tap | ✅ Tested (emulator, app update) · 📱 real reboot pending |
| "Ask Bolo" quick settings tile | `TileService` → Bolo listens | ✅ Tested (emulator) |
| Reading OTPs, sending SMS by itself, paying or confirming in other apps | — | ⛔ Never (by design) |
| Google Play listing with SMS / call log / accessibility | needs Google's declarations | 🔑 Needs authorization (docs/11 § 11.5 #21) |

## v1.5.0: insights, conversions, routines, several actions, find my phone, typing, backup

Details: [docs/16 § 16.14](docs/16-product-structure-and-capabilities.md). Held-out set 10: 65/66 (upper bound).

| Capability | How | Status |
|---|---|---|
| "Where is my money going?", "am I spending more than last month?", Finance → Insights | This month vs the same point last month, by category, what grew, income left, budgets; month-end estimate only after a week (labelled) | ✅ Tested (unit + emulator) |
| "৫ কাঠা কত বর্গফুট", "1 mon e koto kg", "10 kg to pounds", "100 °F in Celsius" | Bangladeshi land/weight units + metric/imperial, temperature, data, on the phone | ✅ Tested (unit + emulator) |
| "১২৫০০ কথায় লেখো" (cheque words) | Bangla (শত, হাজার, লক্ষ, কোটি) and English (lakh/crore) | ✅ Tested (unit + emulator) |
| Routines: "ঘুমাতে যাচ্ছি", "ghum theke uthlam", "মিটিংয়ে আছি", "porte boshchi", "meeting sesh" | Plan → Routines; ringer, brightness, pause music, torch off, Clock alarm/timer, briefing; silent → vibrate without DND access | ✅ Tested (emulator, ringer read back) |
| Several phone actions in one sentence ("torch jalao tarpor volume barao") | 2–3 complete phone actions, each checked on its own; never calls/messages; app-opening step only last | 🟡 Partial (phone actions only; records and messages in one sentence still need the AI planner) · ✅ Tested |
| "আমার ফোন কোথায়?" / "ring my phone" | Alarm sound at full alarm volume, also on silent, 30 s or "Found it"; volume restored | ✅ Tested (emulator) · 📱 by hands-free voice |
| "এখানে লেখো …" / "type …" into another app | Accessibility `ACTION_SET_TEXT` after a confirmation; never secret boxes, private apps, Settings; never presses Send | ✅ Tested (emulator, Messages) · 📱 Needs phone (other apps' boxes) |
| Backup & restore (You → Backup, "backup nao") | File the user saves via Android's picker; optional password (AES-256-GCM); restore adds/updates, never deletes | ✅ Tested (unit + emulator: backup, reinstall, restore) |

## Assistant features (v1.3.0)

| Capability | How | Status |
|---|---|---|
| Daily briefing ("good morning", "brief me") | Greeting + name, date + Bangla date, weather (if allowed), today's plan and yesterday's spending (only when unlocked), low battery | ✅ Tested (unit + emulator) |
| Bangla calendar date | Revised Bangladesh calendar (2019 rules), with the season | ✅ Tested |
| Weather for a city, today / tomorrow | Open-Meteo (no key); 33 known cities; only after "online answers" consent | ✅ Tested (unit + emulator, live) |
| Weather for the phone's location | v1.4: with the location permission, rounded to about 10 km | ✅ Tested (emulator, mock location) |
| "Who is / what is …" answers | Wikipedia (bn/en), topic only, after consent; otherwise the normal web search is offered | ✅ Tested (unit + emulator, live) · 🟡 quality depends on Wikipedia's first hits |
| General conversation, any question | Needs the conversational AI backend (docs/14 § 14.5) | 🔑 Needs authorization |
| Remember the user's name | "my name is …" with confirmation; Settings → You and Bolo | ✅ Tested |
| Coin, dice, random number | On the phone | ✅ Tested |
| Conversation shown as chat bubbles | Home screen, last 4 turns, pencil on the last request | ✅ Tested (emulator) |

## Voice, wake word, conversation

| Capability | How | Status |
|---|---|---|
| Custom assistant name | Settings → সহকারী; checked against the offline model's vocabulary | ✅ Tested (name check) · 📱 real-voice detection |
| Wake while the screen is off or locked | Vosk offline listener in a microphone foreground service (v1.1) | 📱 Needs phone. Only "Hey <name>" on its own; in another app it shows a notification instead of opening (PC test and limits: docs/37) |
| "Hey Nova" / "Hello Nova" | Only "Hey <name>" wakes Bolo; the name alone or "Hello <name>" does not (docs/37) | 📱 Needs phone |
| Name typed in Bangla script (নোভা) | The model is English; type the name in English letters (Nova). Saying it in Bangla is the same sound | 🟡 Partial |
| Arbitrary or Bangla-only wake words (enrollment) | Needs a Bangla keyword-spotting model; none suitable found yet | ⏳ Not yet |
| Doesn't wake itself from its own voice | The wake listener pauses while Bolo listens or speaks | ✅ Tested (unit) |
| Pause / stop listening | Notification "Stop" action; Settings switch; the mic is released | ✅ Tested |
| Works after reboot / after force-stop | Android 15+ forbids starting a microphone service at boot; force-stop stops everything | ⛔ Android blocks (open Bolo once after a reboot) |
| Phone fully powered off | — | ⛔ Impossible |
| Default assistant (long-press Home / assist gesture) | `ACTION_ASSIST` activity; Settings row opens Android's "Default digital assistant" screen | ✅ Tested (Bolo is listed by Android; the user chooses it) |
| Assistant overlay session over other apps (VoiceInteractionService) | — | ⏳ Not yet |
| Bangla and English speech recognition | Android's recognizer (bn-BD / en-US, user's choice). Since v1.2.1 Bolo waits up to 8 s for the first word (it gave up after 2.5 s before) and stops 2.5 s after the last word | ✅ (v1.1) · 📱 timing with a real voice · 🟡 no automatic language switching yet |
| Small talk: hello, salam, how are you, who are you, what can you do, thanks, bye, a joke | Answered on the phone (`chat` tool), in the user's language; no empty record card | ✅ Tested (unit + emulator) |
| Questions Bolo can't answer itself ("bangladesher rajdhani ki", "namaz er time koto") | Searched on Google (web search tool) when nothing else understood them; other unclear sentences get "didn't understand" with examples | ✅ Tested (unit + emulator) · 🔑 real answers need the AI |
| Reply in the user's language | Bangla script and Banglish → Bangla reply; English → English | ✅ Tested |
| Asks for missing details ("কী লিখব?") and uses the answer | Pending question in `CaptureController`; `fillSlot` | ✅ Tested (unit + emulator) |
| Cancel ("থাক", "বাদ দাও", "cancel") / ask once more if unclear | | ✅ Tested (unit + emulator) |
| Keeps listening for a follow-up after answering | Only while Bolo stays on screen; silence ends quietly | ✅ Tested (unit) · 📱 by voice |
| Interrupt Bolo while it speaks | Tap the robot | ✅ (v1.1) |
| Whisper speech recognition | Faster-Whisper on the user's own PC (GPU), through the Bolo keyboard (docs/17) | ✅ Tested (PC, live GPU) · 📱 on a phone |
| First-launch language choice | New installs: speaking language from the phone language + a one-time choice of both; updates keep their settings (v1.3 finalization) | ✅ Tested (unit/widget) · 📱 on a phone |
| App language button on the home screen (বাংলা / EN) | Same app-wide state as Settings; persists; the speaking language is a separate mic chip (v1.3, [docs/14](docs/14-assistant-conversation-and-voice.md)) | ✅ Tested (widget tests) · 📱 on a phone |
| English said with the Bangla recognizer ("রিমাইন্ড মি টু কল…") | Read as English when most words are known English words (v1.3) | ✅ Tested (unit) · 📱 real speech · 🟡 ~150-word list |
| Spoken number words ("দশটায়", "পাঁচশ পঞ্চাশ টাকা", "সাড়ে দশটা", "ten am") | Converted before a time/money unit only (v1.3) | ✅ Tested (unit) |
| See and correct what Bolo heard | "Heard: …" with a ✎ button after each voice request; Try again / Type after speech errors (v1.3) | ✅ Implemented · 📱 on a phone |
| "Actually, make it 11" / "change it to Friday" / "no, make it 300" | "Correct by voice" button on the card → one sentence → a new card (never revives a saved or cancelled card) (v1.3) | ✅ Tested (unit + widget) · 📱 by voice |
| Asks for a missing deadline or reminder time (voice) | "When is it due?" → "Friday" / "লাগবে না"; the draft is never lost (v1.3) | ✅ Tested (unit) · 📱 by voice |
| General conversation (explain, write, plan, brainstorm) | Interface + validation only; no provider connected | 🔑 Needs authorization (AI backend, docs/14 § 14.5) |

## Phone actions (tools)

All are in `app/lib/features/assistant/tools/tool_catalog.dart`. Accuracy of the offline router: **202/202** on the tuning set, **34/40 (85%)** on a held-out set it was never tuned on ([PROGRESS.md](PROGRESS.md#accuracy)).

| Tool | Example | How | Status |
|---|---|---|---|
| Flashlight on/off | "torch jalao", "টর্চ বন্ধ করো" | `CameraManager.setTorchMode`; state read back from Android's torch callback | ✅ Tested |
| Volume up / down / % / mute | "volume barao", "ভলিউম ৩০% করো" | `AudioManager`; level read back and spoken | ✅ Tested (Bolo said 33%, Android: 5/15) |
| Silent / vibrate / normal | "phone silent koro" | `AudioManager.ringerMode`; silent needs "Do Not Disturb access", which Bolo opens for the user | ✅ Tested (access screen) · 📱 vibrate/normal |
| Battery, charging, free storage | "battery koto ache", "storage koto baki" | `BatteryManager`, `StatFs` | ✅ Tested (matches `dumpsys`/`df`) |
| Time, date, day | "koyta baje" | Dhaka time | ✅ Tested |
| Calculator | "25 gun 4 koto", "15% of 200" | Local | ✅ Tested |
| Alarm | "সকাল ৬টায় এলার্ম দাও" | Clock app (`ACTION_SET_ALARM`, no UI). Repeating or further-away alarms become Bolo reminders. After midnight, "kal sokal" means the coming morning | ✅ Tested (Clock scheduled 06:00) |
| Turn off / see alarms | "alarm bondho koro" | Apps can't delete the Clock app's alarms: Bolo opens the alarm list (`ACTION_SHOW_ALARMS`) | ✅ Tested (unit + emulator) · ⛔ switching it off directly |
| Timer | "5 minute er timer", "timer bondho koro", "timer koto baki" | Bolo's own timer (v1.9.4), so it can be stopped; the Clock app when Bolo may not use exact alarms or notifications | 🧪 Automated tests; ringing not yet checked on a phone |
| Wi-Fi, Bluetooth, data, location, airplane, hotspot, DND, brightness | "wifi on koro" | Opens the panel/screen; Android 10+ doesn't let apps switch these themselves | ✅ Tested (Wi-Fi panel) · ⛔ direct switching |
| Directions | "dhanmondi kivabe jabo" | Google Maps navigation intent → geo: → web | ✅ Tested |
| Web search / weather | "google e search koro …", "ajker weather" | Search intent; **asks for consent first** and sends only the question (v1.3 finalization); no weather provider configured | ✅ Tested (unit) · 📱 by voice · 🟡 weather = search |
| Pause / resume / next / previous | "gaan thamao", "next song" | Media button events; pause/resume verified by "is music playing" | ✅ Tested ("nothing is playing") · 📱 with real playback |
| Camera / video | "camera kholo", "video record koro" | Camera intents | ✅ Tested |
| Open an app | "youtube kholo", "ফেসবুক খোলো", "facebook e jao" | Launcher search; ~60 popular apps said in Bangla are looked up by their English names (Android lists apps in English) | ✅ Tested |
| Play music | "arijit singh er gaan bajao", "youtube e natok chalao" | Music apps' play-from-search, or YouTube search | ✅ Tested (app chooser) |
| Call | "ammu ke call dao" | Contacts on the phone + memory; confirmed by tap or voice; `CALL_PHONE` or the dialer | ✅ Tested (number, memory) · 📱 real contacts |
| SMS | "rahim ke sms koro je …" | Messages app opens with the text; after the user confirmed it Bolo presses Send with Screen control on (v1.9.4), otherwise **the user taps Send** | ✅ Tested (tapping Send) · 📱 pressing Send |
| WhatsApp message | "আম্মুকে WhatsApp-এ মেসেজ দাও" | Asks what to write and where; WhatsApp chat opens with the text (click-to-chat link); after the user confirmed it Bolo presses Send with Screen control on (v1.9.4), otherwise **the user taps Send**. No WhatsApp → SMS, and Bolo says so | ✅ Tested (fallback) · 📱 with WhatsApp |
| Send WhatsApp/SMS without the user's tap | — | No public WhatsApp API; `SEND_SMS` is Play-restricted | ⛔ Android/Play blocks |
| Reply suggestions for WhatsApp messages, sent from the notification | NotificationListenerService + local LLM on the PC + RemoteInput after Send and a confirmation (opt-in, docs/17) | ✅ Tested (unit) · 📱 Needs phone with WhatsApp |
| Read WhatsApp messages aloud | — | ⏳ Not yet |
| Email draft | "sir ke email lekho je …", "write an email to my professor requesting…" | Draft built on the phone (template, **no AI**), user edits it, then it opens in the email app; the user taps Send | ✅ Tested (Gmail opened) · 📱 with an email account |
| AI-written emails, read/summarise Gmail | Needs the AI backend; Gmail API needs OAuth + Google verification | 🔑 Needs authorization |
| Save a contact | "rahim er number 017… save koro" | New-contact form, pre-filled | ✅ Tested |
| Remember who "Mom" is | "whenever I say mom, I mean…" or the "remember" box | On this phone only; Settings → Memory to see/delete | ✅ Tested |
| Money transfers, passwords, OTPs | "bkash e 500 taka pathao" | Recognised only to refuse | ✅ Tested (refused) |
| Reminders, tasks, expenses, ledger | (v1.0) | Drift database on the phone | ✅ (existing) |
| Who owes whom ("Karim borrowed 1000 from me", "করিম আমার কাছে ৫০০ পাবে", "rahim amake dhar dilo") | Subject/object rules in Bangla, Banglish and English; negation and repayments handled; unclear → Bolo asks, never guesses; direction shown as a sentence (v1.3 finalization) | ✅ Tested (unit/widget; held-out set 4 54/54, an upper bound) · 📱 by voice |
| Partial repayments | The ledger can only settle a whole entry; the card blocks a smaller repayment and explains | 🟡 Partial (needs a schema change, docs/11 § 11.5 #14) |
| Questions about my records | "how much did I spend this month?", "biggest expense", "আজ কী কী কাজ আছে", "which one first?", "kar kache koto pabo" | `query_records`: read-only, from the records on this phone, needs an unlocked phone (v1.3). Before: Google search | ✅ Tested (unit; repeating reminders included since the hardening) · 🟡 "which first" uses due dates only (no screen sets "important"), docs/14 § 14.6 |
| Several tasks in one sentence ("remind me…, email…, and call…") | Phone actions only since v1.5 ("torch jalao tarpor volume barao"); records and messages together still need the AI planner | 🟡 Partial |
| Explain / translate what's on screen | Assist context or MediaProjection, with consent | ⏳ Not yet |

## Brain, AI, security

| Capability | Status |
|---|---|
| Typed tool registry: every action declared with risk level, unlock rule, confirmation rule and argument schema; unknown or malformed calls rejected | ✅ Tested |
| Offline deterministic router (Bangla, Banglish, English) | ✅ Tested (accuracy above) |
| Communication tools need an unlocked phone and a confirmation | ✅ Tested |
| Unlock checks fail closed and are enforced where actions run (tool executor, record saver); no record details spoken or shown over the lock screen (v1.3 hardening) | ✅ Tested (unit/widget) · 📱 on a phone |
| AI safeguards before any provider: account isolation, guest gate in code, reply validation (no false "done"), tool allow-list, no records in AI context (v1.3 finalization) | ✅ Tested (unit) · 🔑 no provider connected |
| Duplicate protection (same action within 4 s refused) and no retry after a timeout | ✅ Tested |
| Results checked after acting where Android allows (torch, volume, ringer, media) | ✅ Tested |
| AI (Claude) for complex sentences, drafting and multi-step plans | 🔑 Needs authorization: Blaze plan + API key + deploy approval (ADR-12). The app falls back to the on-phone parser |
| Other AI providers (OpenAI-compatible, Gemini, on-device) | 🟡 One `CommandService` interface and (v1.3) one `ConversationalAi` interface; no provider connected |
| Records understood without the undeployed AI function | ✅ v1.3 default (`OnDeviceCommandService`); the AI path returns with `--dart-define=BOLO_AI_BACKEND=true` (proposed ADR-13) |
| Voice alone never authorises sensitive actions | ✅ (they are refused outright) |
| Speaker recognition | ⏳ Not yet (and never enough on its own) |
| Encrypted local database | 🟡 App-private storage; SQLCipher is an open decision (docs/11 § 11.4 #4). The new reply-help memory, writing profile, contact preferences and pairing token are AES-GCM encrypted with a Keystore key (docs/17) |

## AI keyboard and reply help (docs/17, branch `feature/ai-keyboard-communication`)

| Capability | How | Status |
|---|---|---|
| System-wide keyboard (English, Bangla, symbols) | `InputMethodService` | ✅ Tested (unit: layouts) · 📱 Needs phone |
| Voice dictation into any text field (Bangla, English, Banglish, mixed) | Keyboard 🎤 → PC Faster-Whisper (turbo detects the language, BuzzASR writes Bangla) → `commitText` | ✅ Tested (PC live: language 18/20 on real recordings; Kotlin client ↔ live server) · 📱 Needs phone · 🟡 one language per recording |
| Dictation without the PC | Android `SpeechRecognizer` fallback | 📱 Needs phone |
| Write for me / translate / fix grammar / edit by voice / undo | Local LLM (Ollama `qwen3.5:4b`) on the PC | ✅ Tested (mocked LLM) · 🔑 live LLM blocked on this PC by an Ollama 0.40.13 bug · 📱 Needs phone |
| Personal writing style, per-contact tone/language, exclusions | Encrypted profile sent with the user's own requests | ✅ Tested (unit/widget) |
| No mic/AI in password, PIN, OTP fields and private apps | `SecureFieldPolicy` | ✅ Tested (unit) · 📱 Needs phone |
| OTP/password/card text never sent, stored or suggested | `SensitiveText.kt` + `safety.py` | ✅ Tested (unit, both sides) |
| Emergency stop (mic, AI, reply help, wake word) | Keyboard ⏻ or Settings | ✅ Tested (widget) · 📱 Needs phone |
| Wake word that types into the focused field | Android doesn't let a hidden keyboard listen | ⛔ Android blocks |
| Send WhatsApp replies without the user | — | ⛔ By design and policy |

