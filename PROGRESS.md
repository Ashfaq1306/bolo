# Progress

## Unreleased: v1.9.6 validation (2027-01-02) — emulator only, no phone

No features. Version number unchanged. Report: [docs/48](docs/48-bolo-v1.9.6-validation-report.md). **Not ready to release:** the phone matrix ([docs/49](docs/49-bolo-v1.9.6-phone-test-matrix.md)) is still to be run.

- **Fixed:** Send in Google Messages on slow phones; honest words when the user presses Send first; the backup password and name dialogs broke while closing; the unstable voice test (the test was wrong, not the app).
- **Tried in separate test apps or emulators:** encryption with the Android Keystore, account deletion, Firestore's offline copy (stays readable after sign-out).
- **Founder's decisions, done:** sign-out is hidden until sign-in exists; after a typed request the microphone stays closed for Bolo's questions.
- **Proposed, not done:** clear the offline copy, a separate Google Play build ([docs/50](docs/50-bolo-google-play-assessment.md)).

**Checks:** analyze clean; `flutter test` **1045** passed at default load; Kotlin 68, 0 failed (3 skipped); `functions/` 29; rules 11; held-out sets as before; debug APK builds.

## Unreleased: v1.9.5 "Safe, honest, yours" (2027-01-01) — not tried on a phone

Version `1.9.5+19`. An audit of accounts, backups, messages and permissions, and fixes for what it found ([docs/45](docs/45-bolo-v1.9.5-release-readiness.md)).

- **Backups:** an old account's backup left out its notes, income, budgets and savings; restoring could delete a record. Both fixed. Damaged files are refused before anything is written, and the user first sees what will be replaced.
- **Messages:** the number is shown before the yes. "In the chat" is said only when the message was seen there; text in a message no longer counts as the chat's name or the Send button ([docs/44](docs/44-bolo-message-action-security-audit.md)).
- **Accounts:** old accounts can sign out; nothing is deleted. There is still no sign-in, sign-up or deletion ([docs/47](docs/47-bolo-account-lifecycle-security-design.md)).
- **Permissions:** what each one does, keeps and sends, and how to turn it off.
- **Proposals only:** database encryption ([docs/43](docs/43-bolo-database-encryption-migration-proposal.md)), account deletion.

**Checks:** analyze clean; `flutter test -j 3` **1033** passed (at default load one old, time-dependent voice test fails; it does in v1.9.4 too); Kotlin 66, 0 failed (3 skipped); `functions/` 29; held-out sets as before; debug APK builds. Details and phone checklist: [docs/46](docs/46-bolo-v1.9.5-testing-report.md).
## v1.9.4 (2026-12-31): released — v1.9.1 to v1.9.4

The founder asked to release the new version from `main`. It contains everything since v1.9.0 (the "Unreleased" sections below, down to v1.9.0). The database encryption prototype is not in the app. Only the APKs and the Remote Config update notice are published.

**Version** `1.9.4+18` (split APKs: versionCode 2018 / 1018), over the published 2014 / 1014. Signed with the same release key (certificate SHA-256 `e7011608…d306eae9`, checked with `apksigner` on both APKs).

**Checks (Flutter 3.47.7):** `flutter analyze` no issues; `flutter test` 1013 passed; CI on `main` (a015d5a) passed.

**Emulator (Android 17, API 37), arm64 release APKs**
- Installed the published v1.9.0, saved a ৳50 expense, then installed 1.9.4 over it. The expense, its category and the English setting were kept.
- Home, Plan, Finance and You open. "set a timer for 1 minute" started a timer and "turn off the timer" stopped it, inside Bolo.
- No crash, ANR or Flutter error in logcat.

**Not verified for this build:** any physical phone, voice and "Hey Bolo", a timer ringing, pressing Send in WhatsApp or SMS, app lock, reminders across the update, the 32-bit APK on a device.

## Unreleased: v1.9.4 "It does what you said" (2026-12-30) — not yet tried on a phone

Version `1.9.4+18`. Two bugs reported by the founder, and what a sweep of about 100 everyday sentences found besides.

| Said | Before | Now |
|---|---|---|
| "turn off the timer" | Asked how long the new timer should be | Bolo runs its own timers (`timers/bolo_timers.dart`), so it can stop them and say how long is left |
| "yes" to "Send … on WhatsApp?" | Opened WhatsApp; the user tapped Send | Presses Send (needs Screen control); SMS too |
| "turn off silent mode", "vibration off" | Switched it **on** | Ringer back on |
| "turn off focus mode", "sleep mode off" | **Started** it, or not understood | Back to normal |
| "cancel my reminder" | Proposed a **new** reminder | Says to delete it in Plan; adds nothing |
| "don't call Rahim", "alarm dio na" | Did it | Doesn't |
| "remind me to turn off the timer at 5" | Asked about a timer | A reminder |
| "turn off the music", "unmute" | Not understood | Works |
| "send hi to Rahim on whatsapp", "মেসেজ দাও আমি আসছি" | Asked for the words again | Understood |
| A spoken "হাসান" at a yes/no question | Counted as "yes" | Whole words only; "ok… no" is no |

**Timers** need notifications and exact alarms, like reminders. Without them the Clock app is used as before, and Bolo says that it can't stop that one: Android has no way to.

**Sending** (`SendRules.kt`): only after the user confirmed the words and the person; only when the text box holds exactly those words, the open chat is that person's, and there is one Send button; pressed once. "Sent" is said only when the box was emptied afterwards. Any doubt: the user taps Send, as before. No new permission.

**Checks:** `flutter analyze` no issues; `flutter test` **1013** passed; Kotlin 63 tests, 0 failed (3 skipped); `functions/` 29 passed; held-out sets as before; a debug APK builds. **Not run on a phone:** WhatsApp's and the SMS apps' real screens, and the timer's ringing.

**Known limits:** alarms in the Clock app still can't be switched off by Bolo (it opens the list); a timer can't be paused; a reminder can't be deleted by voice.

## Unreleased: v1.9.3 "Answers sooner" (2026-12-30) — delay fixes not yet tried on a phone

Version `1.9.3+17`. The founder ran v1.9.2 on a phone: everything looked right, but Bolo answered late when called. No timings or per-check results were recorded.

**Causes found by reading the code, and fixed:**

| Delay | Fix |
|---|---|
| Every reply searched all speech engines again | What worked is remembered and used at once; the search is done at launch, while nobody waits |
| A silent online voice cost 8 s, on **every** reply | At most 3 s once a voice on the phone is known, and the voice that worked is kept |
| The microphone was prepared only after the greeting | Prepared during it, and the greeting is short: "জি, বলুন।" / "Yes?" |
| Opened by "Hey Bolo", the app first restarted the wake listener, which competed for the microphone | The call is answered first |
| 2.5 s of silence before Bolo stopped listening (phones whose recogniser doesn't stop itself) | 1.6 s |

Voice check now lists "first sound after … ms" for each reply, so a remaining delay can be measured. The half second of silence after "Hey Bolo" is unchanged: shortening it risks waking uninvited (docs/37).

**Also:** "spent two hundred fifty on lunch" is understood; reminder text can be hidden in notifications (You → Notifications).

**Checks:** `flutter analyze` no issues; `flutter test` **926** passed; held-out sets as before; a debug APK builds. No Kotlin change since v1.9.2.

## Unreleased: v1.9.2 "Trust, intelligence and reliability" (2026-12-30) — the founder ran it on a phone

Version `1.9.2+16`. Report: docs/39. Security review and encryption proposal: docs/40. Tests and phone checklist: docs/41. Bolo Home foundation (design): docs/38.

- **Understanding:** named days, dates and plain clock times; unclear loans, times and subjects are asked; "don't remind me" makes nothing.
- **Honest saving:** a refused alarm or missing history is said; one card makes one record.
- **App lock** (optional, off), **privacy page**, **sound focus** for replies.
- **New icon and logo;** Bolo on Home is unchanged. Confirm stays in view. Four planned Bolo Home pages, as previews.

**Not changed:** schema, permissions, dependencies, rules, Remote Config, held-out sets, the feature registry (45 available, 2 need setup, 33 coming soon).

**Checks:** `flutter analyze` no issues; `flutter test` **922** passed; Kotlin 58 tests, 0 failures, 3 skipped; `functions/` 29 passed; a debug APK builds. **Not run:** emulator, `server/` and rules tests, release build. The phone checklist in docs/41 has no recorded results.

## Unreleased: Bolo listened uninvited (2026-12-30) — not run on a phone

Reported: Bolo opens and listens while the phone is used for something else. Causes, measurements and phone checklist: **docs/37**.

- **Wake word:** only "Hey Bolo" said on its own; everyday words like ভালো and বলো woke it before. Fewer false wakes, but it also misses more calls.
- **Phone in use:** a notification instead of opening; the microphone needs a tap.
- **Off means off:** "Stop listening" on the notification and the emergency stop survive reopening Bolo; the emergency stop now covers Bolo's own microphone.
- **Leaving Bolo** while it speaks or gets ready no longer opens the microphone afterwards. Neither can Recents or another app.
- The listener lets go of the microphone during calls and other recordings.

**Checks:** `flutter analyze` no issues; `flutter test` **831** passed; Kotlin 57 tests, 0 failures, 3 skipped; a debug APK builds. **Not run:** phone, emulator.

## Unreleased: v1.9.1 "Reliability & Ecosystem Foundation" (2026-12-30) — widget-tested, not run on a phone

Version `1.9.1+15`. Documents: multi-device preparation (docs/34, design only), audit (docs/35), testing report with a phone checklist (docs/36).

- **Voice tells the truth:** "Microphone is on" only once sound arrives (before that "Turning the microphone on…"); "Thinking" while an action runs; a mood face no longer hides listening or speaking.
- **Microphone:** stopping, or leaving the app, while listening is still starting now really cancels it; before, the microphone could open afterwards. Two quick taps start one session. A hands-free session outlasts a long reply.
- **New logo and app icon** (docs/32 § 32.13): a "b" that is a speech bubble with Bolo's face. Launcher, themed icon, launch screen, status bar, welcome, version card. All drawn from one piece of code.
- **Bolo Home:** a six-step pairing preview, labelled on every step. Still `comingSoon`; it connects to nothing.
- **Error screen** follows the chosen theme.
- **Start-up:** Firebase and the notification plugin can no longer hold the launch screen (`core/startup.dart`, docs/35 § 35.3). Without Firebase a guest goes straight in, a phone used with an account is asked first, and the one-time check for old guest data waits.

**Not changed:** schema, permissions, dependencies, Kotlin code, `functions/`, `server/`, rules, Remote Config, held-out sets, the feature registry.

**Checks:** `flutter analyze` no issues; `flutter test` **825** passed (812 before the start-up fix); a debug APK builds; Kotlin 51 tests, 0 failures, 3 skipped (before the start-up fix, which has no Kotlin changes). **Not run:** phone, emulator, `functions/` and `server/` tests.

## Unreleased: silent spoken replies (2026-12-29) — test build works on the founder's phone

Reported from a real phone: replies are shown but not heard. On 2026-12-30 the founder installed the test build and reported it works perfectly; no per-check results (languages, interruption, Bluetooth) or voice report were recorded, so which fault below caused it on that phone is not known. You → Assistant → **Test Bolo's voice** reports it.

- **Faults in `voice_reply.dart`:** only the phone's default speech engine was asked for a voice, and "none" was remembered until restart, so every reply was skipped without a word; an engine error was neither logged nor shown, and `speak()` then never ended (flutter_tts `awaitSpeakCompletion`).
- **Now:** other installed engines are tried (Google's first), an engine that stopped answering is started again, a failed reply is retried with a voice on the phone, every request ends, and Home says when a reply could not be heard. Bangla is still never read with an English voice.
- **Interruption:** a stopped or replaced reply no longer opens the microphone for its old request.
- **Logs:** `Bolo voice:` events and codes only, never the text. The Voice check report adds speech engine, media volume, mute and sound outputs.

**Checks:** `flutter analyze` no issues; `flutter test` **796** passed. Kotlin `:app:testDebugUnitTest`: 51 tests, 0 failures, 3 skipped. A release-mode test APK builds (2026-12-30; separate ID `bd.bolo.bolo_app.voicetest`, debug key, made from a temporary copy). **Not run:** an emulator, a release-signed build, update over existing data.

## Unreleased: conversation and Bolo Home pass (2026-12-29) — widget-tested, not run on an emulator or phone

Evolves the design pass below; same identity, same version number (1.9.0+14). Presentation only: no change to understanding, saving, data, permissions, dependencies, the feature registry or held-out sets.

- **Conversation:** Bolo is small with its words beside it, so replies get the room. A new reply scrolls into view (its beginning, if longer than the screen).
- **Listening:** Bolo keeps its place, and a line says which language it listens for and how to finish, instead of a greyed-out language button.
- **Briefing:** tapping it opens the daily planner.
- **Bolo Home (still a concept, `comingSoon`):** a table of drawings shows the same signs in the app and on the device (docs/31 § 31.9). The ten disabled controls are grouped: everyday, privacy, looking after it.

**Checks (Flutter 3.47.7):** `flutter analyze` no issues; `flutter test` **778** passed (774 before this pass). **Not run:** `functions/` tests (no Node on this PC's path), Kotlin tests, `server/` tests, an APK build, TalkBack, any phone.

## v1.9.0 (2026-12-29): released — v1.7 to v1.9 and the ecosystem design pass

The founder asked to release the new version from `main`. It contains everything since v1.6.0: v1.7.0, v1.8.0, v1.9.0 and the ecosystem design pass (sections below). `assistantChat` is still not deployed; only the APKs and the Remote Config update notice are published.

**Version** `1.9.0+14` (split APKs: versionCode 2014 / 1014), over the published 2011 / 1011. Signed with the same release key (certificate SHA-256 `e7011608…d306eae9`, checked with `apksigner` on both APKs).

**Checks (Flutter 3.47.7)**
- `flutter analyze`: no issues.
- `flutter test`: 773 passed, 1 failed on the first run. `tool_contract_test` compares bytes, and this Windows checkout had `tool_contract.ts` with CRLF line endings. With LF (as in git) it passes; no content changed.
- CI on `main` (412f694): passed.

**Emulator (Android 17, API 37), arm64 release APKs**
- Installed the published v1.6.0, saved a ৳50 expense, then installed 1.9.0 over it. The expense, its category and the English setting were kept.
- Home, Plan, Finance, Explore and You open in the dark theme. "how much did I spend this month" answered ৳50 (1 entry).
- No crash, ANR or Flutter error in logcat.

**Not verified:** any physical phone, voice input, the light theme on a device, the 32-bit APK on a device, reminders across the update.

## Ecosystem design pass (2026-12-29) — released in v1.9.0

The founder's brief "Next-Level AI Ecosystem". Documents: audit (docs/30), Bolo Home device architecture (docs/31, a proposal), design system (docs/32), roadmap (docs/33). Version number unchanged (1.9.0+14).

**Not changed:** `app/lib/data/`, Drift schema, Android files and permissions, dependencies, `functions/`, `server/`, Firestore rules, Remote Config, held-out sets. Nothing was deployed or released.

**Changed in the app**
- **Light theme is warm ivory** (it was lavender-white); dark stays obsidian and plum. This replaces a v1.8 decision, so `v18_design_test.dart` was updated.
- **Bolo on Home** has the icon's face and speech-bubble ribbon on the glass sphere. The blue folds are gone. Still no frames when idle or with reduced motion.
- **Home:** Bolo shrinks once a conversation starts. While listening it grows, shows "Microphone is on" and large live words, and the summary steps back. Today shows the plan, then one spending line instead of four tiles.
- **Finance:** to-receive and to-pay totals side by side.
- **Plan, Finance, You:** "Coming to Bolo" moved below the user's own content.
- **You:** a short list of pages instead of twelve cards in one page. The cards are the same. Waiting inbox sentences appear on top.
- **Bolo Home** (`FeatureId.boloHome`, coming soon): a concept page. No device code, no fake values.
- **Second pass, same day (docs/32 § 32.10–32.11):**
  - Home: large headline on a violet glow, a one-line briefing from the day's real reminders and tasks, a search button and four labelled shortcuts.
  - Search finds every function and setting. Explore is the full catalogue with area chips.
  - A result or tile of You opens its exact page. "Needs setup" leads straight to the switch.
  - Plans page: Free, Premium, Business, Government. A concept, with nothing for sale.
- **Fixed:** Home failed to draw a reminder in Bangla at 2× text on a small phone; the version card and home-city row ran off the screen, the version card even at normal text size in the test font.

**Tests:** new `ecosystem_design_test.dart`.

**Not done:** phone, emulator and TalkBack checks; an APK build; pairing, account and device screens (designed only).

## v1.9.0 (2026-12-16): Bolo as a conversational assistant, glass-orb design — built and emulator-checked, not released, not tested on a phone

The founder's brief: build the design from the new reference pictures in `asset/`, make Bolo "a fully proper AI assistant" that works like a human assistant, and make it look premium. The founder chose **"Both"** (on-phone conversation now, cloud AI prepared but off) and **"Orb + robot"** (the glass orb is Bolo's voice, the robot stays its face). The founder **waived G0/G1 for docs/20 Phases 2–4** on 2026-12-16, recorded in docs/20 § 20.16.

Nothing has changed in:
- `app/lib/data/` or the Drift schema;
- Android permissions, the manifest or `pubspec.lock`;
- Firestore rules, Remote Config or the feature registry;
- held-out sets (scores unchanged).

Nothing was deployed.

**Conversation (docs/20 Phases 2–4, on the phone)**
- **Time periods in record questions:** today, yesterday, this/last week, last 7 days, this/last month, and any named month up to 12 months back, in bn/en/Banglish, optionally by category. Answers come only from local records; anything older is declined, never guessed (`records_period.dart`).
- **Follow-ups:**
  - "and last month?" / "আর খাবারে?" reuse the last question;
  - "no, call it X" / "na, Rahim ke" change only the title or person on the open card (never the amount or intent);
  - "start over" / "নতুন করে শুরু" or the new **New chat** button forget the conversation, never records.
- **Bolo's questions never trap the user:** a clear new request drops the open question, and Bolo says so ("Okay, I've left that question. Nothing was saved.").
- **AI turns** (only in a build with `BOLO_AI_BACKEND=true`):
  - labelled "Bolo AI", never styled as a done action;
  - max 4,000 characters (dropped, never cut), and only the first 400 spoken;
  - failures say why (offline, limit, not available, server, timeout, phone locked) instead of a silent fallback;
  - a lock boundary (`GuardedConversationalAi`) refuses unless the phone is unlocked, fail-closed.

**Cloud AI prepared, not deployed: `assistantChat`** (`functions/src/chat/`)
- Auth required; shared quota with parseCommand; Zod-checked request.
- Structured output with proposals limited to a **generated tool contract** (`tool_contract.ts`, kept in sync by `app/test/tool_contract_test.dart`). No private phone tools and no record writes.
- Server-side checks drop unknown arguments, "I've done it" claims and over-long replies, and the phone re-validates.
- `claude-opus-5-5` at low effort with server-side refusal fallback, as a placeholder until docs/20 § 20.8.
- Usage-only logs.
- App client `CloudConversationalAi` is used only when `cloudAiEligibleProvider` allows it, so it is off for guests and in normal builds.
- No key, no billing, no deploy.

**Design (from `asset/reference_AI_bot.jpeg` and the other references)**
- **Glass orb** (`bolo_orb.dart`), drawn in code: soft iridescent folds in a glass sphere with a rim light. It reacts to listening (opens with the mic level), thinking (turns faster), speaking (breathes), and success/clarify/error (rim tint). Battery and motion rules match the robot: still when idle, and never animated with reduced motion.
- **Home:** greeting and date line, large headline "How can I help you today?" / "আজ কীভাবে সাহায্য করতে পারি?", the orb, and a "Your activity" section. With large text the headline is left out so Bolo stays in view.
- **Floating pill navigation** with a stadium indicator; the robot face stays on the Home tab and beside replies.
- **Full-screen welcome:** soft waves, the robot, "Your smart **assistant** is ready to help" with the accent word in violet, the privacy line, both language choices and "Get started". Still one step, with no permission prompts.

**Tests changed by decision:**
- `voice_conversation_test` "an AI failure falls back quietly" now expects the failure message (docs/20 G8);
- the Home test looks for the orb (`boloOrb`) instead of the robot.

**Version** `1.9.0+14`. Remote Config is unchanged.

**Checks (Flutter 3.47.7, Java 21, Node 22)**
- `flutter analyze`: no issues.
- `flutter test`: **693 passed**, 0 failed (58 more than v1.8: period answers, follow-ups, conversation control, the tool contract, the orb and the v1.9 screens).
- Kotlin `:app:testDebugUnitTest`: 51 tests, 0 failures, 3 skipped as before.
- `npm test` (functions): **29 passed**, 10 of them new for `assistantChat`. `tsc` builds.
- Tuning set 461/461. Held-out scores are unchanged: set 2 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, 8 36/36, 9 60/60, 10 65/66. Debt dev 45/45. Fixtures are unchanged from HEAD; set 10's SHA-256 is still `1f8b069b…e61`.

**Emulator (Android 17, API 37, debug x86_64, 2026-12-16)**
- **Install:** installed over the earlier build. The emulator came up without v1.8's test data (started without saving its snapshot), so update-over-data was **not** re-checked.
- **Welcome screen:** shown in Bangla; "শুরু করুন" leads to Home.
- **Home:** checked in bn and en, dark theme: headline, orb, activity cards (৳০) and pill nav.
- **Typed conversation:**
  - "how much did I spend in November" gave "No expenses recorded in November.";
  - "and this month" gave "You have no expenses recorded this month." (correct: ৳০);
  - **New chat** cleared both turns and showed "নতুন করে শুরু হলো। আপনার সব তথ্য আগের মতোই আছে।".
- **ANR:** one at cold boot, at 01:58 during the first-run screen. System load was 23 and CPU pressure ~90%, `system_server` was skipping frames at the same moment, and the app's threads were all idle afterwards. No ANR on the next launch. It still needs watching on a real phone.

**Not verified:** any physical phone; the light theme on the emulator (widget tests only); voice input on the emulator; `assistantChat` against the real API (not deployed, no key); a release-signed build.

## v1.8.0 (2026-12-16): premium visual identity and the new violet icon — built and emulator-checked, not released, not tested on a phone

The founder's brief asked for a new dark and light identity (obsidian, plum and violet, away from the blue), a Bolo assistant matching the founder's **new app icon** (`asset/app icon.png`, replaced by the founder), and further AI upgrades. Gates **G0** (written phone results) and **G1** (independent held-out set 11) are still not met, so, as in v1.7, nothing changes how Bolo understands, routes, asks, corrects, confirms or saves. The 2027 launch audit is in [docs/22](docs/22-launch-readiness-2027.md). Since v1.7.0 nothing has changed in `app/lib/data/`, the parser or router, Android permissions, the manifest, `pubspec.lock`, functions, Firestore rules, Remote Config or the feature registry.

**Changed**
- **Launcher icon from the founder's new artwork.** Adaptive foreground (5 densities, art scaled into the safe zone over `#18025E`, checked under circle, squircle and square masks), legacy icons (5 densities) and the 512 px icon are all generated from `asset/app icon.png`. The adaptive background is `#18025E`. The monochrome themed icon and the notification icon (`ic_stat_bolo`) are unchanged.
- **Design system (`core/theme.dart`).**
  - Dark theme: obsidian `#0B0912` background; surfaces `#0E0B17`, `#110D1B`, `#191326`, `#20182F` and `#2A2040`; text `#F7F4FC` and `#B8B1C7`; outlines `#6D5A91` and `#2C2340`.
  - Dark primary: lavender-violet `#A78BFA` with dark-plum text. White on `#8B5CF6` is only 4.2:1, so `#8B5CF6` is kept for glows.
  - Light theme: `#F7F5FA` background, white cards, lavender secondary surfaces `#F0ECF7` and `#E9E3F3`, text `#211B2B` and `#655E72` (the brief's `#716A7D` fell under 4.5:1 on the deepest surface), primary `#7950D9`, container `#E8DFFF`.
  - New tokens: `BoloGradients` (the icon's ribbon, magenta to violet to indigo, and the voice button), `Motion` (durations and curve) and `IconSizes`. Status and money colours were re-tuned for both themes; all pass WCAG AA (≥ 4.5:1), as before.
- **Bolo redrawn from the new icon.** The head is mirrored to the icon's pose (headphone on the left, antenna upper left). It has a lavender-white helmet and a dark visor with a violet rim, and the headphone cup glows violet. The speech-bubble ribbon runs from magenta at the tail to violet to indigo. The microphone now appears only while listening, because the new icon has none. Sparks and the "?" moved to the upper right, clear of the antenna. States, animation budget and reduced motion are unchanged.
- **Home:** a still violet aura with a faint magenta lift and fewer, finer stars, painted once with no animation. The voice button uses the brand gradient with a soft glow and turns the live colour while listening.
- **First run:** the language dialog now introduces Bolo (the character, "Welcome to Bolo") with one privacy line ("Without an account, your records stay only on this phone. Bolo never records audio."), then both language choices. Still one step, and no new permission prompts.
- **Native screens:** the splash and window background are obsidian, with the icon on `#18025E` on Android 12+. The AI keyboard accent and the reply-review bubble moved from blue `#4F7CFF` to violet (colours only).
- **Tests updated for the founder's decision:** v1.6's "dark theme is indigo #011A62" and v1.7's "launch screen uses bolo_indigo" now check obsidian. The same checks remain with the new values.

**Version** `1.8.0+13`. Remote Config is unchanged.

**Checks (Flutter 3.47.7, Java 21)**
- `flutter analyze`: no issues.
- `flutter test`: **635 passed**, 0 failed. That is 621 from v1.7.0 plus 14 in `v18_design_test.dart`: icon sizes and colour, no blue-heavy dark surfaces, lavender light surfaces, the character in both themes, and the first-run dialog in bn/en × dark/light at 1.5× text.
- Kotlin `:app:testDebugUnitTest`: 51 tests, 0 failures, 3 skipped as before. `npm test`: 19 passed.
- Tuning set 461/461. Held-out scores are unchanged: set 2 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, 8 36/36, 9 60/60, 10 65/66. Debt dev 45/45. Set 10's SHA-256 is still `1f8b069b…e61`.

**Emulator (Android 17, API 37, debug x86_64, 2026-12-16)**
- **Update over data:** installed over the v1.7.0 build. The ৳50 expense from v1.7 testing was still there (Home and Finance).
- **Theme preference:** Light was chosen, the app reinstalled, and `settings.themeMode` stayed `light`.
- Checked the new splash, and Home, Plan and Finance in dark, plus Home in light.
- Typed "remind me to call Ashfaq tomorrow at 10am" at 00:44: the card proposed "call Ashfaq", Wednesday 16 December, 10:00 AM (the existing "before 5 AM, tomorrow = the coming morning" rule). Cancelled; nothing was saved.
- **Existing parser finding** (not a v1.8 change, gated by docs/20 Phase 4): a bare "at 10" with no am/pm isn't read as a time. It stays in the title, and the card proposed 10 PM. The user sees and can fix it before Save.

**Not verified:** any physical phone; a release-signed build; the reference images named in the brief (not available to Claude; the brief's written description and the new icon were used instead).

## v1.7.0 (2026-12-15): visual pass — built and emulator-checked, not released, not tested on a phone

The founder's brief asked for a full redesign, an assistant drawn from the app icon, and AI upgrades. The audit found most of the redesign already in v1.6.0, so this pass fixes what v1.6 left behind. The AI items (follow-ups, corrections, clarification, period answers) are docs/20 Phases 2–4. When asked, the founder chose to keep them gated by **G0** (written phone results) and **G1** (held-out set 11 by an independent author), so nothing changes how Bolo understands, routes, asks, corrects, confirms or saves (D11 waiver, visual only). Since v1.6.0 nothing has changed in `app/lib/data/`, Android permissions, the manifest, `pubspec.lock`, functions, Firestore rules, Remote Config or the feature registry, and the launcher icon is untouched.

**Changed**
- **Bolo redrawn to match the app icon** (`features/voice/bolo_character.dart`, painter only; states, motion budget and reduced motion unchanged). The proportions, shading and colours now follow `assets/icon/bolo_icon_512.png`: a large glossy helmet, a wide dark visor with a glowing rim, thicker glowing eyes and smile, a big headphone with a glowing ring and headband, shoulders and neck, and the icon's microphone, which is always there and lights up while listening. The saturated speech-bubble ring passes behind the head and in front of the shoulders, with its tail at the lower left. Yellow sparks still appear only after a confirmed success.
- **Tool tiles** on Plan, Finance and You (`FeatureTools`): an even grid of equal tiles replaces the ragged wrapping pill buttons. It is 3 across, or 2 on narrow phones and with large text.
- **Launch screen** is brand indigo `#011A62` on every Android version (Android 12+ splash included), so there's no white flash before the first frame.
- **Status-bar and navigation-bar icons follow Bolo's theme.** On the Light theme they were white on a light background.
- **Find my phone** shows Bolo calling out (the speaking face) instead of a bell that pulsed forever, even with reduced motion on. Restyled with theme typography.
- **Conversation:** Bolo's face shows once per run of its replies, and same-speaker turns sit closer together.
- The note review sheet and the update dialog, the last two screens v1.6 left untouched, now use the design tokens and the Bolo badge.

**Version** `1.7.0+12`. Remote Config is unchanged (it's updated only after a release).

**Checks (Flutter 3.47.7)**
- `flutter analyze`: no issues.
- `flutter test`: **621 passed**, 0 failed. That is 593 from v1.6.0, none changed, plus 28 in `v17_design_test.dart`.
- `npm test`: 19 passed. Kotlin `:app:testDebugUnitTest` (Java 21): 51 tests, 0 failures, 3 live-server tests skipped as before.
- Tuning set 461/461. Held-out scores are unchanged: set 2 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, 8 36/36, 9 60/60, 10 65/66. Debt dev 45/45. Set 10's SHA-256 is still `1f8b069b…e61`.

**Emulator (Android 17, API 37, debug x86_64 build, 2026-12-15)**
- Installed over an existing 1.5.0 debug install (no records in it).
- Checked the indigo splash, and Home, Plan, Finance and You in the Dark and Light themes.
- Typed "cha 50 taka": the confirmation card appeared and the expense was saved only after Confirm (Finance showed ৳50 under Food).
- "amar phone kothay" opened the new Find my phone screen, and "Found it" stopped it.
- No Flutter error or Bolo crash in logcat.

**Not verified:** any physical phone, and a release-signed build (`key.properties` isn't on this PC).

## v1.6.0 (2026-12-15): released — the visual redesign (PR #14)

The founder asked to release the app to all devices. This release is the v1.6 redesign from PR #14 (design system, Light/Dark/Follow-phone theme, the Bolo character from the app icon, restyled screens) and nothing else. It falls under D11 (docs/20 § 20.15): G0 was waived for the visual redesign only, and Phases 2–4 stay blocked. Since v1.5.0 nothing has changed in `app/lib/data/`, Android permissions, `pubspec.lock`, functions, Firestore rules or the feature registry. The only `pubspec.yaml` change removes the orb shader.

**Version** `1.6.0+11` (split APKs: versionCode 2011 / 1011 / 4011), over the published 2010. Signed with the same release key as v1.5.0 (certificate SHA-256 `e7011608…d306eae9`, checked with `apksigner` on the old and new APKs).

**R (docs/20 § 20.12), Flutter 3.47.7**
- `flutter analyze`: no issues.
- `flutter test`: **593 passed**, 0 failed (560 in v1.5.0).
- `npm test`: 19 passed.
- Kotlin `:app:testDebugUnitTest`: 51 tests, 0 failures, 3 live-server tests skipped as before.
- Tuning set 461/461. Held-out scores are the same as v1.5.0: set 2 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, 8 36/36, 9 60/60, 10 65/66. Debt dev 45/45.
- No status changed in `feature_registry.dart`.

**Emulator (Android 17, API 37), 2026-12-15**
- Installed the published v1.5.0 `bolo.apk` (SHA-256 matches its release notes) and added an expense, an income, a "they owe me" debt and a reminder by typing.
- Then installed the 1.6.0 arm64 release APK over it. Every record and total was unchanged: ৳250 spent, ৳30,000 income, Rahim ৳500, the reminder for 16 December 10:00 with its alarm still scheduled.
- After the update a new expense saved through Confirm.
- The Light theme applied (You → Appearance).
- No crash, Flutter error or ANR in logcat.
- Home briefly shows ৳0 in its tiles until the records load (under a second).

**Not verified:** any physical phone. D11 asked for device checks before release. Only the emulator was used, and the founder chose to release.

## v1.5.0 (2026-12-06): insights, conversions, routines, several actions at once, find my phone, type by voice, backup — includes v1.4.1's fixes

The founder asked: "make it more advance, you test it yourself, make more and more advance in the highest level, then update it". Built on `main` with the teammate's v1.4.1 reliability fixes (PR #12), which ship in this release. Details: [docs/16 § 16.14](docs/16-product-structure-and-capabilities.md).

**New**
- **Spending insights:** Finance → Insights and by voice ("taka kothay beshi jacche?", "am I spending more than last month?"): this month vs the same point last month, by category, what grew, income left, budgets over/near, and a labelled month-end estimate (only after a week with ≥ 5 expenses).
- **Conversions:** Bangladeshi land and weight units (কাঠা, বিঘা, শতাংশ, মণ, সের, ছটাক, ভরি) plus metric/imperial, temperature, data; **numbers in words** for cheques (Bangla and English, lakh/crore).
- **Routines** (Plan → Routines): night, morning, meeting/class/prayer, focus, back to normal; steps the user switches on (ringer, brightness, pause music, torch off, Clock alarm/timer, briefing).
- **Several phone actions in one sentence** (2–3; never calls or messages).
- **Find my phone:** alarm sound at full alarm volume (also on silent) and vibration, until "Found it" or 30 s.
- **Type by voice** into the app in front, after a confirmation; never secret boxes; never presses Send.
- **Backup & restore** (You → Backup): a file the user saves via Android's picker, optional password (AES-256-GCM); restore adds/updates, never deletes. Answers docs/18 § 18.4.

**Fixed (found by testing)**
- Text to type was the number-normalised transcript ("পাঁচ" → "5"): found by held-out set 10; capture now types the user's own words.
- Banglish routine requests ("ghumate jacchi", "meeting sesh") were answered in English.
- Reminder titles kept "remind koro"; "4 tay electric bill" became "lectric bill" (an older title-cleaner bug: the optional "e" after a time ate the next word's first letter).

**Version** `1.5.0+10` (split APKs: versionCode 2010 / 1010 / 4010), over the published 2008. Includes v1.4.1 (`1.4.1+9` was never published).

**Checks (Flutter 3.47.7, Java 21):** `flutter analyze`: no issues. `flutter test`: **560 passed** (535 on main: +24 `v15_features_test.dart`, +1 held-out set 10 scorer; registry counts and statuses updated where features shipped). Kotlin `:app:testDebugUnitTest`: +4 `BackupCryptoTest`, all passed (3 live-server tests skipped as before).

**Held-out set 10** (66 sentences, 22 per style, 12 negatives), committed before any router change (`a60b8ad`), SHA-256 `1f8b069ba5a348c55eb0af5a1e87aaf4e795823dacf9858e89ad2e7a6a620e61`, scored once: **65/66** (bn 21/22, en 22/22, banglish 22/22). Same author as the rules: an upper bound. Earlier sets unchanged (tuning 461/461 with 51 new development cases; held-out 2: 33/40, 3: 49/52, 4: 54/54, 5: 45/45, 6: 36/36, 7: 35/36, 8: 36/36, 9: 60/60; debt dev 45/45).

**Emulator (Android 17, release x86_64 build, 2026-12-06)**
- Update from the published v1.4.0 with made-up records (3 expenses, income, a reminder): every record and total the same after the update.
- docs/19 A2: fresh install, force-stopped 10 times during the first launch (0.3–2 s), then opened normally (no database error screen).
- Insights screen and voice answer; "5 katha koto square feet", "1 mon e koto kg", "100 °F in Celsius", "15750 taka kothay likhe dao".
- "volume komao tarpor koyta baje" (both done); night, morning (with briefing) and back-to-normal routines (ringer mode read back from Android: vibrate → normal).
- Find my phone: an alarm-usage player started; "পেয়েছি" stopped and released it; alarm volume back to its earlier level.
- Type by voice into a Messages conversation: the text appeared in the box; nothing was sent.
- Backup with a password (file starts with `BOLOENC1`, no readable text) → uninstall → reinstall → restore: a wrong password was refused; all 5 records back; the reminder rescheduled.

**Not verified:** any physical phone (real voice, hands-free "find my phone" from across a room, typing into WhatsApp and other apps' boxes, OEM skins); docs/19's phone checklists for v1.4.1; restricted-settings behaviour for link installs.

## v1.4.1 (2026-12-04): reliability fixes, test candidate not yet built — not released, not tested on a phone

Audit and two reviews: [docs/18](docs/18-v1.4-reliability-audit.md). Build/install/test handoff: [docs/19](docs/19-v1.4.1-test-handoff.md).

**Fixed (each reproduced by a failing test first)**
- Interrupted database upgrade or first launch could never finish ("index … already exists" on every launch; the obvious recovery, clearing data, deletes guest records). Indexes are now created only if missing, in `onUpgrade` and `onCreate`. No schema change.
- Finance tab, budget warnings and Home kept last month's numbers after midnight on the 1st while Bolo ran in the background: "today" now moves at Dhaka midnight and on resume.
- Deleting a savings goal left its deposits in the monthly report: they're tombstoned with it, and goals deleted by v1.4.0 are excluded.
- Screen control checked the label the user said, not the button actually pressed (a price inside "Place order"); now checks the pressed node and everything in it, refusing above 60 nodes.
- Two quick taps on Save could save two reminders with two alarms.

**Version** `1.4.1+9` (split APKs: versionCode 2009 / 1009). Remote Config unchanged (build 8). The release-signed candidate must be built on the release PC (docs/19 § 19.2), **not** with `release.ps1`.

**Checks (Flutter 3.47.7, Java 21):** `flutter analyze`: no issues. `flutter test`: **535 passed, 0 failed, 0 skipped** (491 before: +37 `migration_safety_test`, +7 `reliability_v14_test`; no existing test changed). Kotlin `:app:testDebugUnitTest`: 47, 44 passed, 3 skipped (live PC server), 0 failed. Release-flag build on the review PC: builds (debug-signed, discarded). No router rule changed, no held-out set touched.

**Not verified:** any physical phone; the emulator procedures in docs/19 § 19.5 A.

## v1.4.0 (2026-12-04): released — teammate's v1.4 work + AI keyboard (PR #5) + phone access and background

The founder asked: "release this, test it yourself, make it more advanced; it can take access of any user's phone by their permissions and run in the background". Asked about the Google Play-restricted kinds, they chose SMS, call history and accessibility control too (docs/11 § 11.5 #21).

**In this release**
- Teammate's work since 1.3.0 (PRs #7–#10): five tabs, Plan v2, Finance v2, budgets and savings goals.
- PR #5 (AI keyboard, PC speech/LLM server, WhatsApp reply help), merged after its CI and an emulator run.
- **Phone access** (docs/16 § 16.13): where am I / share location / weather where you are; calendar events; call history and call back; read notifications; read SMS; **Money SMS** (bKash/Nagad/Rocket/bank SMS → cards the user confirms, optional alert); **screen control** (back, home, recents, notifications, quick settings, screenshot, lock, read the app in front, scroll, tap by name); brightness; **You → Phone access** screen listing every permission with its purpose and status.
- **Background:** battery-allowlist dialog; hands-free notice after a restart or update (one tap turns it back on); money-SMS alert; "Ask Bolo" quick-settings tile.

**Fixed (found by testing as a user)**
- "Summarize this document" said "Sorry, I can't do that yet" instead of "that's planned": the chat tool rejected the `planned` kind (PR #7). Now validated; a test checks it through the registry.
- Banglish requests with "gula/pore/shonao/dekhao/kothay…" were answered in English: added those words to the Banglish detector.
- The Privacy card said speech is sent to an AI service; in this build nothing is (no AI connected). It now says so (the old text stays for AI-backend builds).
- Hands-free text said "after a restart open Bolo once"; it now describes the notice.

**Checks (Flutter 3.47.7):** `flutter analyze`: no issues. `flutter test`: **491 passed** (464 on main + PR #5 before: +25 in `phone_access_test.dart`, +1 held-out set 9 scorer, +1 planned-reply validation; registry counts updated). Kotlin compiles (`:app:compileReleaseKotlin`).

**Held-out set 9** (phone access, 60 sentences, 20 per style, 12 negatives), committed before any router rule (`90f9c85`), SHA-256 `f9f2cf53f37884b028d33661abcc6c300090580a8659f43265d4308a71693e62`, scored once: **60/60**. Same author as the rules: an upper bound. Earlier sets unchanged (tuning 410/410 with 58 new development cases; held-out 2: 33/40, 3: 49/52, 4: 54/54, 5: 45/45, 6: 36/36, 7: 35/36, 8: 36/36; debt dev 45/45).

**Emulator (Android 17, release x86_64 build)**
- Upgrade 1.3.0 → 1.4.0 with real data (expenses, debts, reminder, task, settings): all kept; schema 1 → 4 migration ran.
- Teammate's features: plan my day, notes, income card, part-payment card, budget editor pre-filled, savings, monthly report, AI keyboard screen.
- Location (mock Dhaka): "আপনি এখন ঢাকা এলাকায় আছেন"; share sheet with the map link; weather for the phone's position.
- Calendar (test calendar): today's events in Bangla and English. Call history (simulated missed call): list, missed, call back → confirm → Android's call permission → call placed.
- Notifications: Android's access page opened by Bolo, enabled, read aloud; an OTP notification skipped. SMS: latest read, verification-code SMS skipped. Money SMS: bKash and Rocket SMS found, bKash added through the card ("সেভ হয়েছে"); alert posted for a new SMS (no amount shown) and its tap opened Money SMS.
- Screen control (enabled in Accessibility): read the Messages app, tapped "Use Messages without an account", screenshot saved, scroll, back, notification shade, recents, lock; refused Android Settings and "tap on send".
- Brightness: "Modify system settings" page, then 15 % and 80 % (read back). Battery dialog → allowlisted. App update with Bolo in the background → "Hands-free is off" notice → tap → listening again. Quick tile → Bolo listens.

**Not verified:** a physical phone (real voice, real bKash/bank SMS formats, real WhatsApp, a real reboot); Android 13+'s "restricted setting" block for link-installed apps (adb installs aren't restricted; the Phone access screen explains the fix); Play Store declarations (not filed).

## Budgets and savings goals (2026-12-02): merged (PR #10), released in v1.4.0

Built on main after Finance v2 was merged (PR #9, `7ee39d7`). Details: [docs/16 § 16.12](docs/16-product-structure-and-capabilities.md).

- **Budgets** (Finance → Budgets): a monthly limit per category or for all spending; under / near (80 %) / over from this month's real expenses, said in words; the Finance tab warns when a budget is near or over. A budget never blocks spending.
- **Savings goals** (Finance → Savings goals): target, optional deadline, put money in or take it out (amount, then Confirm; never more out than saved), history, "Reached". The monthly report shows what was put into savings. Bolo never moves money.
- **By voice:** "set a food budget of 6000 taka" opens Budgets with the editor pre-filled (saved only on Save); "am I over budget?", "how much is left in my food budget?"; "I want to save for a laptop"; "how much have I saved?". Unlock needed; not AI-proposable.
- **Schema 3 → 4**: adds `budgets`, `savings_goals`, `savings_deposits` only (tested from the exact v3 SQL and against a fresh install). No Firebase, rules, functions or dependency change.
- Registry: 29 available, 2 need setup, 36 coming soon. Finance now lacks only Insights.
- **Fixed on the way:** the savings amount dialog used its text controller after disposing it (would have thrown on phones; found by a widget test); the Finance tab's category bars overflowed with 2× text on a 320 dp screen (older bug).

**Changed test expectations (stated reasons):** budgets and savings goals are no longer "coming soon", so (1) the shell and Finance v2 registry tests list them as available and use Insights as the coming-soon example; (2) the "make a monthly budget for me → that's planned" case was replaced by a test that it now opens Budgets and is no longer called planned; (3) the v2 migration test expects the latest version.

**Held-out set 8** (budgets and savings, 36 sentences, 12 per style), committed before any router change (`b744b4b`), SHA-256 `70a97a71ffe8031c0680fe05e87808b7fa604abb87c4cab88f92cb158e050384`, scored once: **36/36** (bn 12/12, en 12/12, banglish 12/12; show_budgets 9/9 incl. pre-fill, budget_status 6/6, show_savings 6/6, savings_status 6/6, negatives 9/9). Same author as the rules: an **upper bound**. Other sets unchanged: tuning **352/352** (333 + 19 new cases), held-out 1 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, 7 35/36, debt dev 45/45.

**Checks (Flutter 3.47.7):** `flutter analyze`: no issues. `flutter test`: **454 passed, 0 failed, 0 skipped** (437 before: +16 in `budgets_savings_test.dart`, +1 held-out set 8 scorer, +1 "budgets now open Budgets", −1 retired "budgets are planned" case). `flutter build apk --debug`: built. Physical phone: not yet checked.

**Not done:** Finance insights; sync of budgets/goals for registered accounts (Phase 2).

## Finance v2 (2026-12-02): merged to main (PR #9)

Built on main after Plan v2 was merged (PR #8, `117e7cf`). Details: [docs/16 § 16.11](docs/16-product-structure-and-capabilities.md).

- **Income**: a new money record (salary, business/sales, freelance, gift, other), by voice ("beton pelam 30000 taka") or the Finance tab, always through the card and **Confirm**. Local to the phone for every user. "How much did I earn this month?" is answered from it.
- **Part-payments**: the repayment card has an editable "amount paid back". Less than owed lowers what is still owed (the entry stays open, and the card says how much remains); more than owed is refused. Each payment is kept in the entry's history (tap a debt on the Finance tab, or "Record a payment"). Before, the card **blocked** part-payments. The Settle button now goes through the saver too.
- **Monthly reports** (Finance tab → Monthly reports): any of the last 12 months, from real records only.
- **Schema 2 → 3**: adds `incomes` and `ledger_payments` only (tested from the exact v2 SQL and against a fresh install). No Firebase, rules, functions or dependency change.
- Registry: Income, Repayments, Monthly reports available (27 available, 2 need setup, 38 coming soon).
- **Robustness:** if income can't be read, Bolo's other record answers still work (before, one failing read would have failed them all).

**Changed test expectations (stated reasons):** (1) `debt_direction_test`: "a partial repayment cannot settle the whole entry" checked that the card blocked part-payments. It now checks the new behaviour: the amount owed goes from ৳400 to ৳300 and the entry is **not** settled. A new test checks that overpaying is blocked. (2) The shell tests listed Income and Monthly reports as not available, and used Income as the "Coming soon" example; they now use Budgets. (3) The Plan v2 migration test expected v1 to upgrade to version 2; it now expects the latest version.

**Held-out set 7** (Finance v2, 36 sentences, 12 per style), committed before any parser change (`633073e`), SHA-256 `b04ab4c11168ab30ac444f9b3c73d06ee4ea6bfe613edff40eed310b7507c1db`, scored once: **35/36** (bn 12/12, en 11/12, banglish 12/12; income 18/18, income questions 6/6, negatives 11/12). The miss: "Borrowed 5000 taka from Kamal" → `add_ledger` (the existing debt rules ask who owes whom; safe side; not tuned). Same author as the rules: an **upper bound**. Other sets unchanged: tuning **333/333** (319 + 14 new cases), held-out 1 33/40, 3 49/52, 4 54/54, 5 45/45, 6 36/36, debt dev 45/45.

**Checks (Flutter 3.47.7):** `flutter analyze`: no issues. `flutter test`: **437 passed, 0 failed, 0 skipped** (415 before: +20 in `finance_v2_test.dart`, +1 held-out set 7 scorer, +1 overpayment test). `flutter build apk --debug`: built. Physical phone: not yet checked.

**Not done:** budgets, savings goals, insights; income/payment sync for registered accounts (Phase 2); the AI backend's schema doesn't know `add_income` (AI off).

## Plan v2 (2026-12-02): merged to main (PR #8)

Built on main after the product shell was merged (PR #7, `6a4bad1`). Details: [docs/16 § 16.10](docs/16-product-structure-and-capabilities.md).

- **Daily planner** (Plan → Daily planner): overdue, today in time order, any-time tasks, tomorrow's count, all from the user's own reminders and tasks. Ticking does what the Tasks screen does; repeating reminders aren't tickable there.
- **Notes** (Plan → Notes): write, edit, pin, search, delete with confirmation and Undo; on this phone only (also for registered accounts). New Drift table `notes`, **schema 1 → 2** (only adds the table; tested from the exact v1 SQL).
- **Completed** (Plan → Completed): finished tasks (with "Mark as not done", which also puts a future alarm back) and done reminders.
- **By voice:** "plan my day" (and Bangla/Banglish) → today's plan from local records; "take a note: …" → a review sheet, saved only on Save; "show my notes". Both note tools need an unlocked phone and aren't AI-proposable.
- Registry: Daily planner, Notes, Completed are now **available** (24 available, 2 need setup, 41 coming soon). Plan tab shows them as tool buttons above "Coming to Bolo". Bolo's "what can you do" answer mentions them.
- **Changed test expectation (stated reason):** the shell test that listed Notes and Completed as "not available" now lists them as available, because they now exist. One new tuning case ("what's my day like") was corrected to expect the briefing, which is how v1.3 deliberately handles that phrase.

**Held-out set 6** (Plan v2, 36 sentences, 12 per style), written and committed before any router change (`2ad39e3`), SHA-256 `c85adb87a70b093b9f4c11bd8e9ccdc6618b7b50994d87a2720f0793c80e3727`, scored once: **36/36** (bn 12/12, en 12/12, banglish 12/12; plan_day 15/15, add_note 12/12, show_notes 3/3, negatives 6/6). Same author as the rules: an **upper bound**. Never tune on it. Other sets unchanged: tuning **319/319** (294 + 25 new development cases), held-out 1 33/40, 3 49/52, 4 54/54, 5 45/45, debt dev 45/45.

**Checks (Flutter 3.47.7):** `flutter analyze`: no issues. `flutter test`: **415 passed, 0 failed, 0 skipped** (389 before: +25 in `plan_v2_test.dart`, +1 held-out set 6 scorer). `flutter build apk --debug`: built. Physical phone: not yet checked (planner/notes on a real device, the voice note sheet, upgrade of an existing v1 database on the phone).

**Not done:** notes sync (Phase 2), voice reading of notes, calendar view, routines/habits/goals.

## Product shell (2026-12-02): merged to main (PR #7)

Bolo is now organised as one assistant with five areas: **Home, Plan, Finance, Explore, You** ([docs/16](docs/16-product-structure-and-capabilities.md)). Built on v1.3.0 (`origin/main` a4d4925).

- **Kept as they were:** Home assistant, reminders and tasks (now the Plan tab), expenses and debts (Finance), all settings (You), the lock-screen view, the wake word, the pipeline and confirmation, guest local-only data.
- **New:** a capability registry (67 entries: 21 available, 2 need setup, 44 coming soon), the Explore screen, a "Coming to Bolo" strip on Plan/Finance/You, honest status pages, "Try asking" suggestions on Home, a Home → Explore link, and "that's planned" answers for document summaries, PDFs, translation, study planning and budgets. Tabs are built only when first opened; Android back returns to Home first; wide screens get a navigation rail.
- **Fixed on the way:** Tasks section headings overflowed at 2× text on a 320 dp screen.
- **Found, not changed:** in English, "What do I have today?" isn't recognised (offered as a web search), although Bolo's own help text suggests it. Fixing it means changing the router, which should be done with a new held-out set first (CLAUDE.md). Home suggests "What's my plan for today?", which works.
- **Not done (by design):** no new record types (income, notes…), no AI provider, no external services, no subscriptions, no Firebase, rules or schema changes.

**Checks (Flutter 3.47.7):** `flutter analyze`: no issues. `flutter test`: **389 passed, 0 failed, 0 skipped** (354 before: +35 in `assistant_shell_test.dart`; no existing test or expectation changed; held-out sets untouched). `flutter build apk --debug`: built (`app-debug.apk`; existing Gradle/Kotlin plugin warnings only). Physical phone: not yet checked.

## v1.3.0 (2026-12-01): released — v1.3 work + assistant features ("make it advanced like Jarvis")

Released at the founder's request ("it is not working perfectly, test it and make it advanced like Jarvis"). It contains everything in the two v1.3 sections below (teammate's PR #4) plus the features here. Details: [docs/14 § 14.19](docs/14-assistant-conversation-and-voice.md).

**Found by testing the v1.3 release build on the emulator as a user** (36 typed phrases, before any change):

| Said | v1.3 before | Now |
|---|---|---|
| "shuvo shokal", "amar nam …", "flip a coin", "roll a dice", "ekta golpo bolo" | "দুঃখিত, ঠিক বুঝতে পারিনি…" | Briefing, name, coin, dice, a short story |
| "ki koro", "amar nam ki", "what is my name", "who is …", "what is photosynthesis", any weather question | "Shall I search Google?" | Small talk, the saved name, Wikipedia, Open-Meteo |
| "kal sokal 8 tay uthiye dio" (wake me) | A reminder card | A Clock alarm (when that is the next 8:00) |
| "youtube e gaan chalao" | YouTube searched for "youtube e" | YouTube searched for "bangla gaan" |
| "amar kaj gula dekhao" | "Didn't understand" | The open-task list |
| Any spoken answer | A snackbar that vanished after 5 s | Chat bubbles under the robot (last 4 turns) |

**New:** daily briefing, Bangla calendar date, weather (33 cities), Wikipedia answers, the user's name, coin/dice/random number, "who made you", "what are you doing", stories, good-night replies, the chat view, Settings → "You and Bolo" (name, weather city, online answers). Weather and Wikipedia are **off until the user agrees** (one-time, revocable; only the city or the topic is sent; granting needs an unlocked phone).

**Checks (Flutter 3.47.7):**
- `flutter analyze`: no issues. `flutter test`: **354 passed, 0 failed** (327 before: +25 in `jarvis_features_test.dart`, +1 briefing-language test, +1 held-out set 5 scorer).
- **Held-out set 5** (45 sentences, written before the features, SHA-256 `2b2b592b0db314bc2617c4ea88aae5da12cc88efc4c82d00d372ac2409193095`, scored once): **45/45**. Written by the same author as the rules: an **upper bound**. Never tune on it.
- Tuning set **294/294** (2 weather cases now expect `weather`). Held-out set 3: **49/52** (44 before). Held-out set 2: **33/40** (32 before; "tomake ke banaise" now gets the new "creator" answer where the set expects "who", counted as a miss).
- **Changed test expectations**, each for a stated reason: "bangladesher rajdhani ki" now becomes `lookup` (Wikipedia first, then the same search offer) in 3 tests; the dataset scorer counts `lookup` as the expected `web_search` for the same reason, with the search text = the user's words.
- **Android 17 emulator, x86_64 release build 1.3.0 (4007) installed over the v1.3 build**, starts without errors:
  - Weather: the consent sheet appears first; after "yes": "ঢাকায় এখন ২১°, আকাশ পরিষ্কার। আজ ১৯° থেকে ২৮°…" (live Open-Meteo); "sylheter weather kemon", "kal ki brishti hobe", "how hot is it in dubai" ✔
  - "shuvo shokal" → greeting, date + "বাংলা ১৬ অগ্রহায়ণ ১৪৩৩", Dhaka weather, "আজকের জন্য বলোতে কিছু লেখা নেই", "দিনটা ভালো কাটুক!" ✔
  - Wikipedia (live): "who is rabindranath tagore" (English), "padma bridge somporke bolo" and "sheikh mujibur rahman ke" (Banglish → the Bangla article) ✔; "bangladesher rajdhani ki" → nothing clearly matching → the Google search offer ✔
  - "my name is Rafi" → "Shall I call you Rafi?" → yes → "hello" → "হ্যালো, Rafi! …"; Settings shows the name, the city and the switch ✔
  - Coin, dice, random number, "ki koro", "who made you", a story, "good night", the Bangla date, the alarm, YouTube, the task list ✔
- **Not verified:** real speech on a physical phone (still the main gap, docs/15), the wake word with these features over the lock screen, slow or no internet on a real network.

## v1.3 finalization (2026-12-01): branch `release/v1.3-hardening`, not released

On top of the v1.3 work and hardening below. **No physical-device testing yet** ([docs/15](docs/15-device-test-checklist.md)); not release-ready until it is done.

- **Debt direction (docs/14 § 14.14).**
  - Root cause: direction was chosen by keyword *presence* ("owe" inside "b-orr-owe-d"; "পাব" inside "পাবে"; "pabe" unknown).
  - New `debt_direction.dart`: subject/object rules, negation first, repayments, partial-repayment amounts.
  - `add_ledger` ("who owes whom?") instead of guessing: by voice Bolo asks; the card has nothing preselected; the saver refuses it.
  - The direction is shown as a sentence on the card. Partial repayments are blocked instead of settling the whole entry.
- **Held-out set 4** (54 debt sentences, frozen by hash *before* the parser change; tuning on a separate 45-case dev set): **54/54** (bn 18/18, en 18/18, banglish 18/18; every group 100 %). Same author as the rules, so an **upper bound** (R35).
  - Set 3: original **52/60**, de-duplicated **44/52**, after the debt fix **47/52** (no longer blind for debts).
  - Set 2: **32/40** (unchanged). Tuning set: **294/294**.
- **AI readiness (no provider connected):**
  - F2: account isolation of the conversation;
  - F4: guest cloud AI gated in code (a build flag is not enough);
  - F11: AI replies rejected if empty, too long, malformed or claiming a completed action;
  - F12: tool allow-list;
  - F15: context without the current sentence, duplicates or record answers.
- **Web search asks first**, sends only the user's original question, and says results come from the web (F14).
- **Languages:** new installs get the phone's language as the speaking language (if bn/en) plus a one-time choice of both languages. Updates keep what users had.
- **Money said aloud:** "12 taka 50 poisha", not "12.50"; no doubled "taka".
- **UI audit** (320×568 at 1.5×/2× text, bn/en): the confirm sheet now scrolls. `VoiceConfirmSheet` and `CallSheet` no longer use `ref` in `dispose()` (it threw when the sheets closed).
- **Checks (Flutter 3.47.7):**
  - `flutter analyze`: no issues.
  - `flutter test`: **327 passed, 0 failed, 0 skipped** (249 before: +17 debt, +27 AI readiness/consent/language defaults, +32 layout, +2 dataset scorers).
  - `flutter build apk --debug`: built.
- **Changed test expectations, each because of an approved rule:**
  - F11: an over-long AI reply is rejected, not cut.
  - F15: the AI context no longer repeats the current sentence.
  - The AI-seam tests now declare a registered user (F4).
- **Protected (unchanged):** `pubspec.lock`, Firebase config, functions, Firestore rules/indexes, database schema and migrations.

## Unreleased (v1.3 work, 2026-12-01): language fix, voice understanding, conversation foundation

Not committed, not released (the version is still 1.2.1+6). Details: [docs/14](docs/14-assistant-conversation-and-voice.md).

| Problem | Root cause (verified in code / by running the router and parser) | Fix |
|---|---|---|
| The home-screen বাং/EN button didn't change the app language; Settings did | The button wrote the **speech recognizer** locale (`speechLocaleProvider`), not the UI locale | Home toggle → `localeProvider` (same as Settings); speaking language = separate labelled mic chip |
| "দুঃখিত, ঠিক বুঝতে পারিনি" for normal requests | (1) English speech with the `bn-BD` recognizer arrives in Bangla letters; (2) number words ("দশটায়", "পঞ্চাশ টাকা"); (3) "10 a.m."; (4) questions about own data went to Google; (5) every unknown sentence first went to the undeployed AI function (offline → Inbox) | Transcript preparation; `query_records`; on-device parsing by default (proposed ADR-13) |
| No follow-ups | Each sentence was independent | Corrections of the last card; one follow-up question for a missing deadline/time (voice) |

- New: `transcript_normalizer.dart`, `records_query.dart`, `assistant/conversation/` (context, follow-ups, `ConversationalAi`), `LanguageSettings`, `AppLanguageToggle`, `SpeechLanguageChip`, "Heard: … ✎", Try again / Type after speech errors, mic released when the app goes to the background.
- **Checks (Flutter 3.47.7):** `flutter analyze`: no issues. `flutter test`: **203 passed** (139 before + 64 new). Tuning set 294/294; **held-out set 2: 32/40 (unchanged, not tuned)**. `flutter build apk --debug`: built.
- **Not verified:** anything with a real voice or a physical phone (the emulator has no mic input), text overflow at large font sizes, the summary-notification language refresh on a device.
- **Approved hardening (same day), docs/14 § 14.11:**
  - Lock-screen privacy (F1/F1b): no record details spoken or shown before a verified unlock; the saver refuses to write while locked; a locked session starts with an empty context.
  - Fail-closed unlock, enforced in the executor (F3/F5).
  - Repeating reminders in record answers and the daily summary (F7).
  - Expiring questions (F9) and bounded follow-up listening (F10).
  - Checks: `flutter analyze` no issues; `flutter test` **233 passed, 0 failed, 0 skipped** (203 before: +28 hardening, +1 held-out-set-3 scorer, +1 from splitting one correction test). That test's expectation changed **because of the approved rule** "a cancelled proposal must never become saveable": the old version expected a new card after a cancel. `flutter build apk --debug`: built.
  - **Held-out set 3**, written before tuning: 44/52 (bn 16/18, en 13/16, banglish 15/18), not tuned; 2 wrong-direction ledger misses (R34).
  - ~~Voice corrections are now dormant in the UI~~ → **"Correct by voice" button** on proposed cards (docs/14 § 14.4). `flutter test`: **249 passed, 0 failed, 0 skipped** (+16 in `voice_correction_test.dart`); analyze clean; debug APK built.
- `dart format` was run on new files only; the existing code isn't formatter-clean and reformatting it would hide the real changes.

## v1.2.1 (2026-12-01): fixes from testing 1.2.0 like a user

1.2.0 was reported "not working properly". Testing the release build on the emulator as a fresh user (and a list of 72 everyday phrases) found these problems, now fixed:

| Problem in 1.2.0 | Cause | Fix |
|---|---|---|
| Tapping the robot often ended in "কিছু শুনতে পাইনি" (didn't hear anything) | The speech plugin's 2.5 s pause timer starts when the mic opens, so anyone who paused before speaking was cut off (log: stopped 2.4 s after start) | No plugin pause timer; Bolo waits up to 8 s for the first word and stops 2.5 s after the last one (`speech_service.dart`) |
| "hello", "tumi ke", "ki khobor", "thank you", "what can you do" opened an empty expense/reminder form saying "didn't understand" | Nothing handled small talk; everything unknown became a record card | New `chat` tool: Bolo answers (bn/en); "bye"/"ok"/"thanks" end the conversation |
| Questions ("bangladesher rajdhani ki", "namaz er time koto") opened an empty form, or told the clock time | No fallback for questions; "time koto" matched the clock | Unknown questions are searched on Google; questions about prayer/train/match times are not read as the clock |
| Other unknown sentences opened an empty form | — | "দুঃখিত, ঠিক বুঝতে পারিনি…" with examples; the form still opens when there is an amount, time or date |
| "kal sokal 7 tay alarm dao" at 1:27 AM became a reminder for the day after | "kal" = tomorrow by the calendar | Before 5 AM, "kal" means the coming morning (alarms and reminders) |
| "alarm bondho koro" asked "what time should I set the alarm for?" | Any "alarm" sentence set an alarm | Turning off / listing alarms opens the Clock app's alarm list (apps can't delete alarms) |
| "ফেসবুক খোলো", "ইউটিউব খোলো" (Bangla speech) found no app | Android lists apps by English names | ~60 popular apps said in Bangla/Banglish are looked up by their English names |
| Every search showed a "Complete action using Google / Chrome" chooser | The search intent matched several apps | The Google app is asked first; the chooser/browser only if it's missing |
| "dhonnobad", "hello" were answered in English | Banglish small-talk words weren't recognised as Banglish | Banglish words added; short "hello"/"ok"/"thanks" are answered in the app's language |
| "facebook e jao", "youtube e natok dekhao", "ekta selfie tulbo", "brightness barao", "2 joog 2 koto", "doodh kinte hobe", "kar kache koto taka pabo", "rahim ke whatsapp e bolo ami late" | Missing phrasings | Added |

### Verified results

- `flutter analyze`: no issues. `flutter test`: **139 passed**.
- <a id="accuracy-121"></a>**Router accuracy**
  - Tuning set: **277/277** (202 + 35 cases for this release's fixes + held-out set 1, which had been looked at, folded in).
  - **Held-out set 2** (40 new phrasings written before running them, scored once, not tuned): **32/40 = 80%**. Misses: "aaj ki din" and "dhanmondi 27 jabo kivabe" (Google search instead), "amar pin number ta bolo", "biriyani ranna korar recipe", "tomake ke banaise", "onek dhonnobad tomake", "আচ্ছা ঠিক আছে", "shuvo shondha" ("didn't understand"). All fail safely (search or "didn't understand", never a wrong action). They stay unfixed until set 2 is folded in and set 3 is written.
- **Android 17 emulator, release build installed over 1.2.0** (data kept, starts without errors):
  - Tap the robot and stay silent: listening now lasts 5.3 s (Google's own no-speech limit) instead of being cut at 2.4 s.
  - "hello" → "হ্যালো! আমি বলো। বলুন, কী করতে পারি?" · "tumi ke", "kemon acho", "dhonnobad", "ekta joke bolo", "what can you do" → spoken answers, no record card ✔
  - "bangladesher rajdhani ki" → Google search opens directly (no "Complete action using" chooser) ✔ · "office er presentation" → "দুঃখিত, ঠিক বুঝতে পারিনি…" ✔
  - "kal sokal 7 tay alarm dao" at 01:58 → "ঘড়ি অ্যাপে সকাল ৭:০০-এ এলার্ম দেওয়া হলো।" ✔ · "alarm bondho koro" → Clock alarm list ✔ · "brightness barao" → Display settings with the brightness slider ✔
  - "youtube e natok dekhao" → YouTube results for "natok" ✔ · "facebook e jao" → "facebook নামে কোনো অ্যাপ পাইনি" (not installed on the emulator) ✔
  - "doodh kinte hobe" → task card ✔ · "lunch 350" → expense card (amount kept) ✔
  - Wake word switched on: tapping the robot still gets the microphone, and the wake listener resumes afterwards ✔
- **Not verified here**: real Bangla speech (the emulator has no voice input), Bangla app names spoken on a phone (unit-tested), a phone with Facebook installed.

## v1.2.0 (2026-11-30): assistant tools, conversation, memory

Branch `phase4-assistant-tools`; checkpoint tag before the work: `checkpoint/pre-phase4-assistant` (v1.1.2).

### Completed

- **Audit** of the existing app ([BOLO_ARCHITECTURE.md](BOLO_ARCHITECTURE.md#audit-summary-2026-11-30)).
- **Tool registry**: 20 tools with risk level, unlock rule, confirmation rule and argument schema; malformed or unknown calls rejected; sensitive requests refused.
- **Offline router** for Bangla, Banglish and English. Phone actions no longer wait for the (undeployed) AI and work offline.
- **New phone actions**: flashlight, volume, silent/vibrate, battery/storage, time/date, calculator, Clock alarms and timers, settings panels, directions, web search, media buttons, camera, save contact, SMS and WhatsApp drafts, email drafts. Call/play/open now go through the same layer.
- **Conversation**: Bolo asks for missing details and listens for the answer, cancel words, one retry, follow-up listening, replies in the user's language.
- **Honest results**: torch, volume, ringer and media state re-read from Android; handed-off actions say the user finishes them (e.g. tap Send).
- **Memory**: "when I say Mom I mean…" / a "remember" box in the contact picker; Settings → Memory to view and delete.
- **Default assistant** row in Settings (opens Android's chooser; Bolo is listed there).
- Fix: the yes/no listener no longer asks for the microphone when the user typed.
- Bangla text normalisation (য়/ড়/ঢ় in either Unicode form).

### Changed files

New: `lib/features/assistant/tools/*` (types, catalog, router, executor, bridge, phrases, run_tool, email_draft, providers), `lib/features/assistant/memory/*`, `android/.../DeviceTools.kt`, `test/assistant_tools_test.dart`, `test/conversation_test.dart`, `test/fixtures/assistant_commands.json`, `test/fixtures/assistant_commands_heldout.json`, the four root documents.
Changed: `capture_controller.dart`, `home_screen.dart`, `assistant_actions.dart`, `assistant_settings_card.dart`, `settings_screen.dart`, `on_device_parser.dart`, `bangla_digits.dart`, `MainActivity.kt`, `AndroidManifest.xml`, `app_en.arb`, `app_bn.arb` (+ generated localizations), `docs/03`.

### Verified results

- `flutter analyze`: no issues. `flutter test`: **131 passed** (was 101).
- <a id="accuracy"></a>**Router accuracy**
  - Tuning set (`assistant_commands.json`, 202 commands; 50 in Bangla script, the rest Banglish and English): **202/202**. It was written alongside the router and fixed against, so it is a regression guard, not an accuracy estimate. The first run scored 195/202; the 7 misses were real bugs (e.g. "সকাল" read as "কাল" = tomorrow) and were fixed.
  - Held-out set (`assistant_commands_heldout.json`, 40 new phrasings, scored once with no changes): **34/40 = 85%**. Misses: "volume ektu barai dao", "show me the way to new market", "skip this song", "instagram e jao", "ammake ekta phone dao", "rahim ke whatsapp e bolo je…". These are left unfixed on purpose: the held-out set must stay unseen. The AI path (plan step 4) is meant to cover this kind of variation.
- **Android 17 emulator, release build** (typed commands; results checked against Android):
  - torch on/off: CameraService log "Torch … turned on/off" ✔
  - "volume komao" → Bolo "৩৩%", Android 5/15 ✔ · battery 100% ✔ · storage 7.1 GB free (df: 7.0 G) ✔ · time ✔ · calculator (bn, en) ✔
  - "সকাল ৬টায় এলার্ম" → Clock scheduled 2026-12-01 06:00 ✔ · "5 minute er timer" → Clock timer, and it rang ✔
  - "wifi on koro" → Wi-Fi panel ✔ · directions → Google Maps ✔ · search → search app chooser ✔ · camera ✔ · "youtube kholo" ✔ · "play shape of you" → music app chooser ✔
  - "gaan thamao" with nothing playing → "এখন কিছু বাজছে না।" ✔ · bKash/"send money" → refused (bn/en) ✔ · "phone silent koro" → opens Do Not Disturb access ✔ · save contact → pre-filled form ✔
  - "rahim ke whatsapp e message dao je meeting 5 tay" → contacts permission → picker → "remember" → confirmation "এই ফোনে WhatsApp নেই, তাই SMS-এ দিচ্ছি। rahim-কে SMS-এ "meeting 5 tay" পাঠাব। ঠিক আছে?" → Yes → Messages opened with the text, not sent ✔; second time the remembered contact was used ✔; "No" → "ঠিক আছে, বাদ দিলাম।", nothing opened ✔
  - email → contact picker → draft sheet → Gmail opened (no account on the emulator, so the draft itself wasn't visible) ✔
  - Settings: default-assistant row; Android lists "বলো Bolo" as a digital assistant ✔ (not selected: that's the user's choice)
- **Not verified here**: real-voice wake word, voice yes/no, real contacts, WhatsApp, pause/next with real playback, vibrate mode on a real phone.

### Remaining tasks

See [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) (next: physical-phone validation, explicit state machine, WhatsApp notification replies, AI tool calling).

### Known limitations

- Wake names must be English-vocabulary words; no wake after a reboot until Bolo is opened once; no wake when the phone is off.
- Android 10+ doesn't let apps switch Wi-Fi/Bluetooth/data/location; Bolo opens the panel.
- WhatsApp, SMS and email are prepared, never sent automatically.
- Email drafts are simple templates until the AI is deployed (the sheet says so).
- No multi-step sentences yet; no screen awareness; weather = web search.
- The router misses some phrasings (held-out 85%); unrecognised sentences fall through to the record parser / AI.

### External credentials needed

| For | What | Who |
|---|---|---|
| AI understanding, AI email drafts, multi-step plans | Firebase Blaze + `ANTHROPIC_API_KEY` secret + approval to deploy functions (ADR-12) | founders |
| Gmail read/send | Google Cloud OAuth client + restricted-scope verification | founders (later) |
| Play Store release | Play Console account, data-safety form, permission declarations | founders |

### Physical-phone test checklist

Install from the release link, then:

1. Settings → সহকারী: name "Bolo", switch on "বলো বললে সাড়া দেবে", allow microphone + notifications, and the two "allow" rows.
2. Lock the phone, wait 10 s, say "Bolo" from 1 m, then 3 m, with the TV on and off. Note misses and false wakes for 10 minutes of normal talk.
3. Say: "torch jalao", "volume komao", "battery koto?", "সকাল ৬টায় এলার্ম দাও", "১০ মিনিটের টাইমার".
4. Say "আম্মুকে একটা মেসেজ দাও" → answer "আমি বাসায় আসছি" → "WhatsApp-এ" → "হ্যাঁ". WhatsApp should open with the text; do not send unless you want to.
5. Say "ammu ke call dao" → pick the contact, tick "remember" → say "না". Then "call mom": the remembered contact should appear.
6. Play music in any app, then say "gaan thamao" and "next song".
7. Settings → Default assistant → choose Bolo; long-press Home: Bolo should open.
8. Report the results (and any wrong reply) in a GitHub issue.
