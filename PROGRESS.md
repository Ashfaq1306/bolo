# Progress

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
