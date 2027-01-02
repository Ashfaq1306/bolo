# বলো Bolo

**A Bangla-first voice-to-action personal assistant for Bangladesh.**

The app is organised as one assistant with five areas: **Home** (talk to Bolo), **Plan**, **Finance**, **Explore** and **You**. Every capability shown in the app carries an honest status (available, needs setup, coming soon). Today 45 of the 80 listed capabilities work, 2 need setup and 33 are planned (Plan v2 added a daily planner, notes and completed history; Finance v2 added income, part-payments of debts and monthly reports; then budgets and savings goals); the rest are clearly marked as planned ([docs/16](docs/16-product-structure-and-capabilities.md)).
Speak naturally in Bangla, English, or a mix. Bolo turns the sentence into a reminder, task, expense, or money-owed record, checks it with you, and keeps working offline.

> *"kal sokal 10 tay rent dite hobe mone koriye dio"* → ⏰ Reminder · Friday 21 Nov, 10:00 AM → **Save**
> *"aaj lunch e 350 taka khoroch holo"* → 🍽️ Expense · ৳৩৫০ · Food → **Confirm**

| Status | |
|---|---|
| Stage | v1.9.5 in development, not released (public: v1.9.4). Readiness: [docs/48](docs/48-bolo-v1.9.6-validation-report.md); working roadmap: [docs/33](docs/33-bolo-ecosystem-development-roadmap.md) |
| Platforms | Android (Flutter) |
| Backend | Firebase (`bolo-bd`, region `asia-south1`): Auth, Firestore, Cloud Functions |
| AI | None connected: requests are understood on the phone. The Cloud Function for Claude is written but not deployed |

## Features

- 🎙️ **Voice or typed input**, with a live transcript and a GPU-shader **3D orb** that reacts to your voice
- 🤖 **Cute robot face:** LED eyes in a glass visor that blink, follow your finger and turn into loading rings while thinking; headphone ears; an antenna that pulses while listening; and an LED equalizer mouth that moves with your voice
- 🔊 **Talks back** in Bangla or English with the phone's own voice
- 🤖 **A real phone assistant:** say "Hey Bolo" (or your own name for it) even with the screen off or locked. It wakes up, asks "জি, বলুন", and can **call people** ("ammu ke phone dao", with confirmation), **play music** ("arijit singh er gaan bajao"), **open apps** ("youtube kholo"), and set reminders ("10 minute pore..."). The wake word runs **offline on the phone** (Vosk); nothing is recorded
- 🛠️ **Phone actions, offline (v1.2):** "torch jalao", "volume komao", "phone silent koro", "battery koto?", "সকাল ৬টায় এলার্ম দাও", "10 minute er timer", "wifi on koro" (opens the panel), "dhanmondi kivabe jabo", "google e search koro…", "gaan thamao", "camera kholo", "save 017… as Karim". Understood **on the phone**, with the result checked against Android ([CAPABILITY_MATRIX.md](CAPABILITY_MATRIX.md))
- 💬 **Talks back (v1.2.1):** "hello", "kemon acho", "tumi ke", "ki ki korte paro", "dhonnobad", "ekta joke bolo" get a spoken answer; questions it can't answer itself ("bangladesher rajdhani ki") are searched on Google
- 🤖 **Assistant features (v1.3.0):** "good morning" gives a daily briefing (date and Bangla date, weather, today's plan, yesterday's spending); weather for 33 cities; "who is…" answered from Wikipedia; it remembers your name; coin/dice; the conversation stays on screen as chat bubbles. Weather and Wikipedia work only after you allow online answers, and send only the city or the topic
- 📱 **Phone access, with your permission (v1.4.0):** "ami ekhon kothay achi", "amar location share koro", "aaj calendar e ki ache", "ke call dicchilo" / "call back koro", "notification gula pore shonao", "shesh sms ta poro", **money SMS** (bKash/Nagad/Rocket/bank SMS become expense/income cards you confirm), **screen control** ("screenshot nao", "phone lock koro", "pichone jao", "scroll down", read the app in front, "tap on next"), "brightness komao". Everything is asked with Android's own screen first and listed in **You → Phone access**; it's read on the phone only when you ask, never uploaded; OTPs, banking apps and send/pay buttons are off-limits. **In the background:** hands-free keeps listening, comes back with one tap after a restart, optional transaction-SMS alerts, and an "Ask Bolo" quick-settings tile
- 🚀 **New in v1.5.0:** **spending insights** ("taka kothay beshi jacche?", this month vs last month, month-end estimate), **conversions** ("৫ কাঠা কত বর্গফুট", "1 mon e koto kg", "১২৫০০ কথায় লেখো" for cheques), **routines** ("ঘুমাতে যাচ্ছি" → silent, dim, music paused; "class e dhukchi", "porte boshchi", "meeting sesh"), **several actions in one sentence** ("torch jalao tarpor volume barao"), **find my phone** ("amar phone kothay" rings loudly, even on silent), **type by voice** into any app ("ekhane likho ami aschi"; you press Send), and **backup & restore** to a file you keep (password optional)
- 🔐 **New in v1.9.2:** an optional **app lock** with the phone's own fingerprint or PIN, a plain privacy page, named days and dates ("next monday", "৫ জানুয়ারি"), and honest results when an alarm can't be set
- 🛡️ **New in v1.9.5:** backups that include everything kept on the phone, a restore that never deletes and says first what it replaces, and details and an off switch for each permission. Creating an account, signing in and deleting one are **not** possible yet ([docs/47](docs/47-bolo-account-lifecycle-security-design.md))
- 💬 **Messages and email that ask first:** "আম্মুকে একটা মেসেজ দাও" → "কী লিখব?" → "WhatsApp-এ পাঠাব, নাকি SMS-এ?" → "ঠিক আছে?" Then WhatsApp or SMS opens with the text and, if you switched Screen control on, Bolo presses Send for the message you confirmed; otherwise, and for email, **you tap Send**. Bolo remembers who "Mom" is if you want (Settings → Memory). Money transfers, passwords and OTPs are always refused
- 📅 **Calendar, 🧾 receipt scan:** a calendar intent and on-device text recognition (the photo is deleted right after)
- 🧠 **Intent and field extraction** for reminders, tasks/deadlines, expenses, receivables/payables, settling, and summaries
- ✅ **Confirmation card**: everything is editable, and **money is never saved without an explicit Confirm**
- 🕐 **Asia/Dhaka time** everywhere, with ambiguity handling for "৫টায়" (5 o'clock, but AM or PM?) and "kal" (yesterday or tomorrow?)
- 📴 **Offline**: records live on the device, reminders fire without internet, and requests are understood on the phone
- 💬 **Talk naturally (v1.3)**: ask about your own records ("how much did I spend this month?", "আজ কী কী কাজ আছে?"), correct a card by voice, record debts in either direction (Bolo asks "who owes whom?" when unsure), and web searches only after you say yes ([docs/14](docs/14-assistant-conversation-and-voice.md)). Bolo is **not** a general AI chat assistant yet: no AI provider is connected
- ⌨️ **Bolo keyboard + your own PC as the AI (v1.4.0, experimental):** a system-wide Android keyboard (English + Bangla) with voice typing in Bangla, English, Banglish and mixed speech, transcribed by **Faster-Whisper on your PC's GPU** and inserted where you type; ✨ write-for-me, translate, fix grammar and edit by voice with a **local LLM (Ollama)**; never in password/OTP fields or banking apps; ⏻ emergency stop. **WhatsApp reply help** suggests replies in your style; you edit, tap Send and confirm. Setup: [server/README.md](server/README.md) · design and status: [docs/17](docs/17-ai-keyboard-and-replies.md) · checklist: [DEV_CHECKLIST.md](DEV_CHECKLIST.md)
- 📊 **Daily summary** computed on the phone (no AI cost)
- 🔒 **Per-user isolation** enforced by tested Firestore rules, a server-side AI quota, and no audio storage
- ♿ Bangla-first UI with Bangla digits, the bundled Hind Siliguri font, screen-reader labels, and a reduce-motion fallback

## Install (Android)

**Download:** <https://github.com/Ashfaq1306/bolo/releases/latest/download/bolo.apk>. This link always points to the newest version, so it's the one to share.

(Very old 32-bit phones: `bolo-armv7.apk` from the same release page.) Open the file on the phone and tap **Install**. If Android asks, allow "Install unknown apps" for your browser.

**Updates are automatic to offer:** every time Bolo opens, it checks Firebase Remote Config. If a newer build exists, it shows **Update available**; one tap downloads it, and Android asks you to install it. Your data is kept: it is stored on the phone and an update doesn't touch it. Uninstalling deletes it, so make a backup first (You → Backup). Android never lets an app replace itself without that final tap.

**Without the AI server:** until the Cloud Function is deployed (Blaze plan plus an API key), Bolo understands commands with a free on-device rules parser (since the v1.3 work, without even trying the server; build with `--dart-define=BOLO_AI_BACKEND=true` once it is deployed). The card then says "Understood on your phone", so check it before saving.

### Publishing an update (team)

```powershell
./scripts/release.ps1 -NotesEn "What changed" -NotesBn "কী বদলেছে"
```

The script bumps the version, runs the tests, builds a signed APK, tags and pushes, uploads `bolo.apk` to GitHub Releases, and then updates Remote Config so every installed copy offers the update. Add `-Mandatory` for a security fix that old builds must install.

The release key lives **outside git** (`app/android/key.properties` points to it). Every update must be signed with the same key, so back it up in two places.

## Documentation

- Assistant: [BOLO_ARCHITECTURE.md](BOLO_ARCHITECTURE.md) · [CAPABILITY_MATRIX.md](CAPABILITY_MATRIX.md) · [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) · [PROGRESS.md](PROGRESS.md)

| # | Document |
|---|---|
| 1 | [Product requirements](docs/01-product-requirements.md) |
| 2 | [User journeys](docs/02-user-journeys.md) |
| 3 | [Feature specifications](docs/03-feature-specifications.md) |
| 4 | [System architecture](docs/04-system-architecture.md) |
| 5 | [Database schema](docs/05-database-schema.md) |
| 6 | [Security architecture](docs/06-security-architecture.md) |
| 7 | [Flutter project structure](docs/07-flutter-project-structure.md) |
| 8 | [Speech-to-text evaluation plan](docs/08-stt-evaluation-plan.md) |
| 9 | [API cost control](docs/09-cost-control.md) |
| 10 | [Milestones](docs/10-milestones.md) |
| 11 | [Risks & open decisions](docs/11-risks-and-open-decisions.md) |
| 12 | [AI accuracy & evaluation](docs/12-ai-accuracy.md) |
| 13 | [Phase 0 audit: guest data & migration design](docs/13-phase0-guest-data-audit.md) |
| 14 | [Assistant: languages, voice, conversation, AI design](docs/14-assistant-conversation-and-voice.md) |
| 15 | [Physical-device test checklist (v1.3)](docs/15-device-test-checklist.md) |
| 16 | [Product structure, navigation and capability registry](docs/16-product-structure-and-capabilities.md) |
| 17 | [AI keyboard, voice dictation and WhatsApp reply help](docs/17-ai-keyboard-and-replies.md) ([checklist](DEV_CHECKLIST.md), [PC server](server/README.md)) |
| 30–37 | Ecosystem audit, Bolo Home, design system, roadmap, reliability fixes (`docs/`) |
| 38 | [Bolo Home: multi-device foundation (design)](docs/38-bolo-home-multi-device-foundation.md) |
| 39 | [v1.9.2 upgrade report](docs/39-bolo-v1.9.2-upgrade-report.md) |
| 40 | [v1.9.2 security and privacy review](docs/40-bolo-v1.9.2-security-and-privacy-review.md) |
| 41 | [v1.9.2 testing report and phone checklist](docs/41-bolo-v1.9.2-testing-report.md) |
| 42–43 | Database encryption: [prototype](docs/42-database-encryption-prototype.md) and [migration proposal](docs/43-bolo-database-encryption-migration-proposal.md) (not in the app) |
| 44 | [Sending messages: security audit](docs/44-bolo-message-action-security-audit.md) |
| 45 | [v1.9.5 audit, permissions and release readiness](docs/45-bolo-v1.9.5-release-readiness.md) |
| 46 | [v1.9.5 testing report and phone checklist](docs/46-bolo-v1.9.5-testing-report.md) |
| 47 | [Accounts: sign-out, deletion, recovery](docs/47-bolo-account-lifecycle-security-design.md) |
| 48 | [v1.9.6 validation report and release readiness](docs/48-bolo-v1.9.6-validation-report.md) |
| 49 | [Phone test matrix](docs/49-bolo-v1.9.6-phone-test-matrix.md) |
| 50 | [Google Play assessment](docs/50-bolo-google-play-assessment.md) |
| ADR | [Architecture decision records (ADR-10+)](docs/adr/README.md) |

## Getting started (developers)

**Prerequisites:** Flutter **3.47.7** (the version CI pins; newer versions need build-file upgrades, see docs/11 R23), Node.js 22, Firebase CLI, Java 21 (for the emulators; Android Studio's bundled JBR works), and an Android emulator or phone.

```bash
# 1. Backend: install, build, run the Firebase emulators (free, local, mock AI)
cd functions
npm install
npm run build
cd ..
firebase emulators:start --only auth,firestore,functions --project bolo-bd

# 2. App: run against the emulators (in another terminal)
cd app
flutter pub get
flutter run --dart-define=USE_EMULATORS=true
```

In emulator mode the function uses a **free rule-based mock** (`functions/.env.local` → `MOCK_AI=true`) instead of Claude, so you can test the whole flow without an API key.

### Tests

```bash
cd app && flutter analyze && flutter test                                   # app
cd functions && npm test                                                     # function unit tests
firebase emulators:exec --only firestore --project demo-bolo "npm --prefix functions run test:rules"   # security rules
cd functions && npm run eval                                                 # AI accuracy (real API, ~$0.01)
cd server && uv run pytest -q                                                # PC server (keyboard AI), no GPU needed
cd app/android && ./gradlew :app:testDebugUnitTest                           # keyboard/AI Kotlin unit tests (after one flutter build)
```

### Deploying to production (one-time setup, done by the team)

1. Firebase console → **bolo-bd** → upgrade to the **Blaze** plan, and add a **budget alert** in Google Cloud Billing.
2. Firebase console → Authentication → enable the **Anonymous** and **Email/Password** providers.
3. Create an Anthropic API key, set a monthly spend limit, then run:
   ```bash
   firebase functions:secrets:set ANTHROPIC_API_KEY
   ```
4. Deploy:
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes,functions
   ```
5. Build the app for production (no `USE_EMULATORS`): `flutter build apk --release` (set up release signing first, see docs/06).

## Security notes

- Secrets live only in Google Secret Manager. Never commit `.env`, keystores, or service-account files (see `.gitignore`).
- `app/lib/firebase_options.dart` and `google-services.json` contain Firebase *identifiers*, not secrets. Protection comes from the security rules and App Check. Restrict the API key to the Android app in Google Cloud Console.
- Report security issues privately to the maintainers instead of opening a public issue.

## License

Not yet chosen. All rights reserved by the Bolo team until a license is added.
Font: Hind Siliguri, © Indian Type Foundry, [SIL Open Font License](app/assets/fonts/OFL.txt).
