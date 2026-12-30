# 14. Assistant: language, voice, conversation and AI (v1.3 work)

Status: **implemented on branch `release/v1.3-hardening`, not released, not merged** (2026-12-01). It builds on v1.2.1 ([PROGRESS.md](../PROGRESS.md)) and the tool layer in [BOLO_ARCHITECTURE.md](../BOLO_ARCHITECTURE.md).

Labels used below: **Implemented** = in the code and covered by automated tests only (**no physical-device test has been done for any v1.3 work**; the checklist is [docs/15](15-device-test-checklist.md)). **Proposed** = a decision or change awaiting founder approval (e.g. ADR-13, the fixes in § 14.11). **Future design** = written down, no code. An architecture and security review of this work is in **§ 14.11**; where it found the text below inaccurate, the text was corrected.

## 14.1 Three languages that must never be mixed up

| Concept | Provider (single source of truth) | Stored as | Changed by |
|---|---|---|---|
| **App (UI) language**: menus, buttons, Settings, messages | `localeProvider` (`core/providers.dart`) | `settings.locale` = `bn` \| `en` | Home-screen toggle (top right) **and** Settings → App language |
| **Speaking language**: what the recognizer listens for | `speechLocaleProvider` | `settings.speechLocale` = `bn-BD` \| `en-US` | Mic chip under the robot ("কথা বলবেন: বাংলা") **and** Settings → Speaking language |
| **Conversation language**: what Bolo answers in | none (per sentence) | — | Follows what the user said: Bangla script and Banglish → Bangla, English → English (`replyLanguage`). Short "hello/ok/thanks" use the app language |

An English interface with Bangla speech (or the reverse) is supported. Changing the app language never changes the recognizer, and changing the recognizer never changes the app. Unknown stored values fall back to `bn` / `bn-BD`.

**First launch (Implemented, v1.3 finalization; `settings/language_defaults.dart`):**
- **New install** (no saved preference *and* no device identity): the speaking language follows the phone's language when Bolo supports it (Bangla → `bn-BD`, English → `en-US`, otherwise `bn-BD`). A one-time dialog then lets the user choose **both** languages separately (it reuses `LanguageSettings`).
- **Existing install (update):** no dialog. The current effective speaking language is written down (the old default was `bn-BD`), so no update can silently change it. A stored choice is never changed.
- The app-language default stays `bn` (docs/11 § 11.3 #8). Reply language still follows what the user said.
- Caveat: someone updating from a very old build with no saved preference and no Phase-1 database would be treated as new. They get the dialog with the phone-language suggestion preselected, which is an explicit choice, not a silent change.

### The language-switch bug (fixed)

- **Symptom:** the Bangla/English button on the home screen didn't change the app language. Settings did.
- **Root cause:** the home button (`বাং | EN`, no label) wrote `speechLocaleProvider`, the *speech recognizer's* language, not the UI locale. The UI state was always app-wide and persistent. The two controls were bound to different concepts.
- **Side effect that hurt voice:** users who tapped `EN` to get an English UI silently switched the recognizer to `en-US`. Bangla speech then came back garbled; see § 14.3.
- **Fix:** the home toggle (`AppLanguageToggle`) now writes `localeProvider`, the same state as Settings (`LanguageSettings`). The speaking language is a separate, labelled mic chip (`SpeechLanguageChip`). When the language changes, the daily-summary notification is rewritten in the new language.
- **Tests:** `test/localization_test.dart` covers both controls, sync, navigation, restart, independence from the speaking language, ARB key parity, and no untranslated or Latin-only Bangla strings.

### Localization audit (2026-12-01)

- All UI text comes from `app_en.arb` / `app_bn.arb` (233 keys). Both files have exactly the same keys, and no Bangla value is a copy of the English one. This is enforced by tests.
- Intentionally not translated: the language names (`বাংলা`, `English`, `EN`), shown in their own script; user content (record titles, contact names); technical ids.
- Bangla text uses the bundled Hind Siliguri font. Numbers and dates go through `localDigits` / `DhakaTime.format*`. Bangla is left-to-right; there are no RTL assumptions in the code.
- **Not verified here:** text overflow at 200 % font size and on small screens with the new chip and buttons. This needs a device or designer check (M5 accessibility audit).

## 14.2 The voice pipeline

```
mic ─► Android SpeechRecognizer (speech_to_text, one locale per session)
      │  failures classified: permission · recognizer missing · language not installed ·
      │  network · mic busy · silence · no match · service error   (speech_service.dart)
      ▼
 transcript (original kept, shown as "Heard: …" with a ✎ correct button)
      ▼
 prepareTranscript()                                     command/transcript_normalizer.dart
   • "Bolo, …" / "hey Bolo …" removed (the verb "bolo" = "say" is kept)
   • "10 a.m." → "10 am"
   • number words before a time/money unit: "দশটায়" → 10টায়, "পাঁচশ পঞ্চাশ টাকা" → 550,
     "সাড়ে দশটায়" → 10:30, "দেড় হাজার" → 1500   ("একটা গান" is left alone)
   • englishReading: English said to the Bangla recognizer ("রিমাইন্ড মি টু কল…") spelled
     in English again, only when ≥ 60 % of the words are such words (see order below)
      ▼
 CaptureController.submit()                              command/capture_controller.dart
   1. answer to a pending tool question (slot filling, v1.2)
   2. answer to a pending record question ("When is it due?")            § 14.4
   3. correction of the last proposal ("actually, make it 11")            § 14.4
   4. routeCommand() on the prepared text: phone tools, small talk, own-records questions;
      if nothing matched, routeCommand() on the English reading (if there is one)
   5. record parser on the prepared text (on the phone by default; the AI function only
      with BOLO_AI_BACKEND); if "unknown", the on-device parser on the English reading
   6. conversational AI, if one is connected (none is)                    § 14.5
   7. a question → web search (§ 14.12); anything else → an honest "didn't understand"

 Note (review finding F6): the English reading is routed to phone tools in step 4,
 *before* the Bangla record parser runs in step 5. So "only when the normal reading
 understood nothing" holds for the router, not for the record parser.
      ▼
 ToolCall → runTool() → registry validation → unlock / confirmation → ToolExecutor
 ParsedCommand → (one follow-up question, voice only) → confirmation card → CommandSaver(userConfirmed: true)
```

### Why users kept hearing "Sorry, I didn't understand" (root causes)

These were found by running the real router and parser on the brief's example sentences, before any change.

| # | Cause | Effect | Fix |
|---|---|---|---|
| 1 | The recognizer language was wrong for what was said. The default is `bn-BD`, and the unlabelled home button switched it (§ 14.1) | English speech arrived as Bangla letters ("রিমাইন্ড মি টু কল রহিম টুমরো…"); nothing matched, so "দুঃখিত, ঠিক বুঝতে পারিনি" | A visible, labelled mic-language chip; the English reading of Bangla-script English (fallback only) |
| 2 | Spoken numbers as words | "রিকশা ভাড়া পঞ্চাশ টাকা", "দশটায়" were `unknown` or lost the time | Unit-gated number-word conversion with compound sums |
| 3 | Google's English recognizer writes "10 a.m." | The time was not found | "a.m./p.m." normalised |
| 4 | Questions about the user's own data | "How much did I spend this month?" and "আজ কী কী কাজ আছে" opened a Google search | `query_records` tool (§ 14.6) |
| 5 | Every unrecognised sentence went first to the undeployed `parseCommand` function | Wasted round trip. Offline or on a slow network (20 s timeout) the request was parked in the Inbox with "You're offline" | Records are parsed on the phone unless built with `--dart-define=BOLO_AI_BACKEND=true` (proposed ADR-13) |
| 6 | No general conversation | "I'm feeling overwhelmed…" opened an empty record card | An `overwhelmed` small-talk answer; general conversation needs the AI (§ 14.5) |

The speech-error messages themselves were already classified (permission, network, language not installed, mic busy, silence, no match). New: after any speech error the home screen offers **Try again** and **Type instead**. After every voice request it shows **what was heard, with a ✎ button** to correct it. The corrected text is sent as a new request; the original is never altered.

### Microphone lifecycle

- One session at a time: `toggleListening` ignores taps while thinking, and a repeated final result is acted on once (tested).
- When the app goes to the background, listening is cancelled and the mic released (`cancelListening`), without acting on half a sentence. A pending "When is it due?" keeps its draft and shows the card on return.
- The wake-word listener is still paused while Bolo listens or speaks (v1.1/v1.2 behaviour, unchanged).

### What the speech recognizer can and can't do (be honest about this)

- Android's `SpeechRecognizer` takes **one locale per session**. There is no reliable mixed Bangla+English recognition. With `bn-BD`, English words usually come back in Bangla letters; with `en-US`, Bangla comes back as rough Latin text or a "no match".
- **Banglish** (Bangla spoken, Latin typed) is a *typing* style. Spoken Banglish is simply Bangla speech, so `bn-BD` is the right setting for it.
- Recognition quality, offline availability and the Bangla language pack depend on the phone and on Google's speech services. **None of this was measured in this work**: the emulator has no microphone input, and the unit tests use scripted transcripts. They prove the pipeline, not real-world accuracy. The evaluation in [docs/08](08-stt-evaluation-plan.md) is still to be run.
- Automatic language detection (Android 14+ extras) and a cloud/Whisper provider stay future work behind the existing `SpeechService` interface.

## 14.3 Text input and voice are one assistant

Typed and spoken requests go through the same `submit()`, the same router, parser, tools, validation and confirmation. The only differences: voice requests may get one follow-up question (typed ones open the card directly, where every field is editable), and voice conversations keep listening for a follow-up.

## 14.4 Conversation context

`assistant/conversation/conversation_context.dart`, `follow_up.dart`.

| Boundary | What | Lifetime | Where |
|---|---|---|---|
| **Current conversation** | Last 12 turns (user + Bolo), each ≤ 500 chars; the last record proposal | Memory only. Reset after 5 min idle or an app restart. The proposal can be corrected for 3 min, and is forgotten the moment it is saved | `conversationProvider` |
| **Long-term memory** | Only what the user explicitly teaches ("Mom" = this contact) | Until the user deletes it (Settings → Memory) | `ContactAliasStore` (v1.2) |
| **Records** | Reminders, tasks, expenses, ledger | Database (Drift for guests) | repositories |
| **Temporary AI context** | *Designed:* the recent turns + the current text, sent per request | One request | § 14.5 |

**Lifetimes and limits (Implemented, verified in code):**

| Item | Starts | Ends |
|---|---|---|
| Conversation turns | each user request / Bolo reply | 5 min without activity (`idleExpiry`), app restart; max 12 turns |
| Last proposal (correctable) | a record proposal is made | 3 min (`proposalExpiry`), or as soon as its card **closes, saved or cancelled** (hardening F1/F8). A cancelled proposal never comes back |
| Tool question ("কী লিখব?") | Bolo asks | answered; the listening session ends; the mic can't start; **2 min** (`questionExpiry`); max **2 asks** (1 retry), then cancelled |
| Record question ("When is it due?") | Bolo asks (voice only) | answered / skipped; silence, a speech error or a mic that can't start → the card opens with the draft; **2 min** → dropped and the next text is a new request; max **2 asks** |
| Follow-up listening after a tool answer | a tool result with status done / failed / unsupported, by voice | silence, "bye/ok/thanks", a handed-off action, **2 "didn't understand" in a row**, or **5 automatic re-listens** (`FollowUpBudget`); tapping the robot or the wake word starts a fresh budget |

**What a correction can and cannot change (Implemented):** only the date, time (keeping AM/PM for a bare hour) or amount of the **last** proposal, while it is still open. It cannot change the record type, title, person or category. It never edits a saved record, and never revives a cancelled one.

**Correct by voice (Implemented 2026-12-01):** cards Bolo proposed (reminder, task, money; not manual entry) have a **"মুখে বলে ঠিক করুন / Correct by voice"** button.
- **The button:** closes the card, keeps the user's edits, says "What should I change?", and listens for **one sentence**. No cue word is needed ("11 te koro", "শুক্রবার", "300").
- **Understood:** a new card with the change opens, which still needs Save or Confirm.
- **Not understood, or silence, or the mic can't start:** the same card comes back to edit by hand ("I couldn't catch the change").
- **"থাক" / "cancel":** dropped.
- **Leaving the app, a locked wake session, or 2 minutes:** forgotten.

A *cancelled* card is still never revived: the window exists only between the tap and the next sentence. Every card, including the corrected one, goes through the unlock gate. Code: `startCorrection` / `_answerCorrection` (capture_controller.dart), `showProposalCard` (confirmation_sheet.dart), `_correctByVoice` (home_screen.dart). Tests: `test/voice_correction_test.dart`.

**Isolation (Implemented):**
- A wake-word session **over the lock screen** starts with the context cleared, together with any open question (F1).
- The context has an **owner** (`guest` or `account:<uid>`, from `registeredUidProvider`). When it changes (sign-in, sign-out, another account), `CaptureController.accountChanged` clears turns, the last proposal, tool and record questions, a voice correction and listening. Understanding still running for the previous owner is dropped when it returns (F2).
- A guest's anonymous Firebase uid changing does **not** change the owner: guest data belongs to the device (ADR-11).
- Today the context is never sent anywhere.

Implemented behaviours (all on the phone, no AI):

- **Corrections**: "Remind me to call Rahim tomorrow at 10" → card → "actually, make it 11" → a new card at 11:00 tomorrow. A bare hour keeps AM/PM ("kal rat 10 tay…" → "na, 11 tay" = 23:00). "change it to Friday" moves the date. "no, make it 300" changes an amount. Without a cue word ("actually / no / make it / না / বরং …"), only a bare time or day counts as a correction. So "coffee 80 taka" after "lunch 250" is a new expense, not a change.
- **One missing detail (voice only)**: a task without a deadline → "When does it need to be done by?" → "Friday" / "শুক্রবার" / "লাগবে না". A reminder without a time → "What time should I remind you?" → "রাত ৯টায়". An unclear answer is asked once more; silence or a second miss opens the card with the draft unchanged. **The draft is never lost.**
- Weekdays in English, Banglish and Bangla ("next monday", "শুক্রবার").
- Not implemented: "What time would you like to be reminded?" as a *second* question for tasks; multi-step plans; resolving "it"/"that" to anything other than the last proposal.

Safety: a correction or answer only changes the **proposal**. Saving still needs the tap on the card (`CommandSaver(userConfirmed: true)`), and money still needs Confirm. After a save, "make it 11" cannot create a second record.

## 14.5 Conversational AI: architecture and what it needs

**Implemented (client side only):** `assistant/conversation/conversational_ai.dart`

- `ConversationalAi` interface: `respond(context, text, lang) → AiTurn(reply?, proposal?)`. It is provider-independent.
- `NoConversationalAi` is the default. `available == false`, so Bolo never pretends: unclear input gets "I didn't understand, and I can't chat about everything yet…", and questions are searched on the web as before.
- `checkAiTurn()` validates every model turn on the phone. Replies are trimmed and capped at 1,000 characters. A proposed tool must exist, pass the registry's schema, and not be `sensitive`. The model may not smuggle text through `assistant_reply` as a proposal. Proposals then go through the normal `runTool` path (unlock, confirmation, duplicate guard, honest results).
- `assistant_reply` tool: speaks an AI-written reply; changes nothing.
- Tests use a fake provider: context is passed, invalid/sensitive/unknown proposals are dropped, failures fall back quietly.

**Personal information in conversation text.** Bolo never *attaches* records, contacts, aliases or memory to an AI request. But the user's own words are personal data in themselves: "remind me to call Dr. Karim about my test results", "Rahim owes me 5000". Anything said or typed, and the recent turns, would reach the AI provider when one is connected. The privacy notice and consent must say this; "no personal data is sent" would be false.

**Validation layers for AI tool proposals (required design):**

| Layer | Where | Status |
|---|---|---|
| 1. Server: the model's tool call is checked against a Zod schema generated from the **same** tool contract as the app (ids, argument types, enums, ranges, max lengths); unknown/sensitive tools and `assistant_reply`-as-tool are rejected; only an allow-list of AI-proposable tools passes | `assistantChat` | **Future design**, not implemented |
| 2. Client: `checkAiTurn()` re-validates with `toolRegistry.validate()`, drops sensitive/unknown/malformed tools and `assistant_reply` as a proposal, caps reply text | `conversational_ai.dart` | **Implemented**, tested with a fake provider |
| 3. Execution: `runTool()` validates **again**, asks for missing details, enforces unlock and confirmation, duplicate guard, honest results | `run_tool.dart`, `tool_executor.dart` | **Implemented** (v1.2) |

Layer 2 accepts only tools on the explicit allow-list `aiProposableTools` (F12, implemented). It **excludes** money/passwords/OTP, memory writes (`remember_contact`), Bolo's own small talk (`chat`) and `assistant_reply`. Unknown tools are rejected, as are tools with arguments the registry doesn't accept (wrong type, enum, range or length, or extra keys such as `_confirmed`). Confirmation, unlock and risk always come from the registry, never from the model. The AI has no path to create records; if one is added, it must produce a `ParsedCommand` that goes through the confirmation card.

**`assistant_reply` boundaries (Implemented):** produced only by `_askAi()` from an AI reply. The router, the slot-filling and `unknownFallback` never produce it; a model proposing it as a tool is dropped.

**Reply validation (F11, implemented on the phone):** a reply is **rejected** (never shortened or rewritten) when it is:
- empty;
- longer than 1,000 characters;
- carrying control characters;
- **claiming that an action happened** ("Done, I've saved it", "has been recorded", "সেভ করেছি", "pathiye disi"). Suggestions ("Shall I set a reminder?") pass.

When text and a tool come together, only the tool is kept, so a reply can't announce a result before it exists. Only `ToolResult`s from the executor report completed actions. Three things are kept apart: **suggestions** (AI text), **proposals** (a validated `ToolCall` or a record card, waiting for the user) and **completed actions** (executor results, the saver's "saved"). Future server-side checks should mirror these rules.

**Context sent to an AI (F15, implemented):** `ConversationContext.forAi()`:
- Recent turns, oldest first, at most 12, idle reset after 5 minutes.
- The same turn twice in a row is kept once.
- The current sentence is **not** repeated in the context; it is sent as `text`.
- Turns Bolo spoke **from records** (record-question answers, card summaries with amounts and people) are marked `private` and never included.

**Anonymous Firebase auth as the AI quota identity (risks):**
- Anyone can create unlimited anonymous accounts (a reinstall, cleared data, or a script), so a per-uid quota is bypassable without App Check and a global ceiling (R24).
- The uid changes on reinstall/clear data: quota resets, and usage history isn't tied to a person.
- Anonymous accounts accumulate in `bolo-bd` (automatic cleanup is disabled by decision, ADR-12).
- The uid is a stable pseudonymous identifier for this install; server logs must keep hashing it and never store text.
- It must stay a **token only** (ADR-11): the AI function may never read or write records under an anonymous uid.
- Current behaviour (Implemented, v1.1 onward): the app signs in anonymously at every start (`_startSession`), creating an anonymous account on new installs, although default builds now call no cloud function. It is still used by the legacy guest migration, which only works with the *old* anonymous uid (F13).

**Guest cloud AI stays disabled (F4, implemented):** the flag is no longer enough. `cloudAiEligible()` needs the flag (`aiBackendFlagProvider`) **and** an entitled user:
- **A registered account is entitled.**
- **A guest is entitled only if `guestCloudAiApproved` is changed in code.** It is `false`, and changing it is a reviewed decision (docs/11 § 11.5 #3), not a build setting.

Both `parseCommand` (via `commandServiceProvider`) and `ConversationalAi` (`_askAi`) go through this check. With the flag off, nothing about the account is even read.

**Locked sessions (future rule):** a wake-word session over the lock screen must not send earlier turns to an AI, and should start with an empty context (F2).

**Not implemented (needs approval):** a real provider. Required work:

1. **Backend function** `assistantChat` (Cloud Functions, `asia-south1`, next to `parseCommand`). Input: `{text ≤ 500, lang, turns ≤ 12 × 500 chars}`. Output: `{reply?, tool?: {id, args}}`, validated with Zod against the **same tool list** (export `tool_catalog.dart`'s ids and arg schemas to a shared JSON, checked by a test on both sides). Uses the Anthropic SDK's tool use; the model only proposes.
2. **Secrets & cost:** `ANTHROPIC_API_KEY` in Secret Manager (exists in the code, not set). Per-user daily quota (reuse `quota.ts`). Global daily ceiling. `maxInstances`. Budget alerts. Anthropic spend limit. App Check before any public use (R6, R24).
3. **Privacy:** the client attaches nothing but the conversation turns: no records, contacts, aliases or memory. The turns themselves can contain personal information the user said (see above). Answers about records stay on the phone (`query_records`). The onboarding/privacy text must say that text goes to the AI provider (R11). Nothing is logged except counts.
4. **Guests:** guest AI use contradicts nothing in ADR-11 only if the anonymous session is a quota token and **no record leaves the phone**. Whether guests may use cloud AI at all is open (docs/11 § 11.4 #7).
5. **Client:** an implementation of `ConversationalAi` that calls the function with a 20 s timeout and maps errors (quota, offline, server) to the existing messages. Then enable it with a build flag, like `BOLO_AI_BACKEND`.
6. **Streaming** (optional): Cloud Functions callable streaming, or plain HTTPS with SSE; the UI would show partial text. Not needed for v1.

## 14.6 Questions about the user's own records (`query_records`)

Read-only tool, risk `low`, **needs an unlocked phone**, no confirmation. (Implemented.)

**What "unlocked" means (verified in code, after hardening):** Android's `KeyguardManager.isKeyguardLocked` is false. `unlock_gate.dart` reads it **fail-closed**: an error, a timeout (2 s) or a missing answer counts as locked, and the bridge itself now returns "locked" when Android can't answer (F3). `runTool` asks the user to unlock (`ensureUnlocked`: `requestDismissKeyguard`, then a fresh check). `ToolExecutor.run` checks again, non-interactively, before running any `needsUnlock` tool, whoever proposed it (F5). Bolo has no app-level lock of its own: a phone without a screen lock, or one kept unlocked by Smart Lock, counts as unlocked. The answer is shown **and spoken aloud** when voice replies are on, so people nearby can hear amounts.

**Fields used, checked against the current model (`records/models.dart`) and repositories:**

| Model | Fields read | Exists | Notes |
|---|---|---|---|
| `Reminder` | `title`, `remindAt`, `repeat`, `done` | ✅ | Only pending, non-deleted reminders of the current owner are loaded. A repeating reminder stores its *first* time in `remindAt`; since the hardening, "today" and "upcoming" use its computed occurrence (`reminder_occurrence.dart`), as does `DailySummary` (F7, fixed) |
| `TaskItem` | `title`, `dueAt`, `highPriority`, `done` | ✅ | `highPriority` is stored (and mapped to Firestore `priority`) but **no current screen sets it**; only migrated data can have it. So "which first?" is in practice by due date only |
| `Expense` | `amountPoisha`, `spentAt`, `note` | ✅ | `note` is the card's title; may be empty (then no description is said) |
| `LedgerEntry` | `direction`, `person`, `amountPoisha`, `settled` | ✅ | Only open (unsettled, non-deleted) entries |

Guests read the local Drift database; registered pre-Phase-2 accounts read Firestore (the existing repository). Each read times out after 5 s and is reported as "took too long". It answers: spent today / last 7 days / this month, the biggest expense this month, today's plan (reminders today + tasks due or overdue), open tasks, upcoming reminders, money owed to me / by me, and "which one first?".

"Which first?" is a deterministic ranking: overdue → due today → marked important → nearest due date. Bolo says that this is all it is based on. Empty data is said as such ("You have no expenses recorded this month."); nothing is estimated. The executor gets a `RecordsReader` (a snapshot from the same repository the screens use, so Drift for guests). It never gets the repository, never writes, and nothing leaves the phone.

**Money said aloud (Implemented, v1.3 finalization):**
- Amounts are spoken as words with their unit: "1,500 taka", "12 taka 50 poisha" (`Money.spoken`). Never "12.50", which voices read as a decimal.
- The card templates no longer append a second "taka".
- Answers shown as "৳1,450.50" are spoken via `Money.speakable`.
- Stored values (integer poisha) and what the screen shows are unchanged.
- Nothing about a record is spoken while the phone is locked (F1). "Saved" is said only after the saver succeeds, and money cards still need Confirm.

## 14.7 Personal memory (design; no new storage built)

**Contact aliases (Implemented, v1.2) are not general memory.** What they are:
- A map *word → contact* ("Mom" → name + phone and/or email), created only when the user ticks "remember" in the contact picker or says "whenever I say Mom, I mean…".
- Stored in app-private SharedPreferences (`assistant.contactAliases`), **not** in Drift. They have no `owner_scope`, tombstones or sync fields, are not tied to an account (kept across sign-in changes), and are not uploaded.
- Viewed and deleted in Settings → Memory. They are excluded from Android backup (`allowBackup=false`).
- They are used only to resolve who to call/message. They are never sent to an AI.

**General-purpose memory (Future design, not built):** preferences, facts and routines the user explicitly asks Bolo to remember. It needs the schema below, owner scoping, and separate consent before any AI may see it.

Proposed next step, local-only for guests:

- A `memories` table (Drift, versioned migration with tests): `id, owner_scope, kind (preference|fact|routine), text ≤ 200, created_at, updated_at, deleted_at, source = explicit`.
- Created **only** by an explicit "remember that…" plus a confirmation card. Never inferred automatically from conversations. Sensitive categories (health, religion, finances beyond records, passwords) are refused or need a second confirmation.
- Settings → Memory: list, edit, delete one, clear all, and a "memory off" switch (stops both creating and using memories).
- Use: preferences (reply style, default reminder time) applied on the phone. Sending memories to a cloud AI needs a separate consent and the § 14.5 backend.
- Registered-account sync of memories waits for Phase 2 sync (ADR-10).

## 14.8 Tool/action safety (unchanged rules, new tools)

| Tool | Risk | Confirm | Unlock | Writes? |
|---|---|---|---|---|
| `query_records` (new) | low | no | **yes** | no (read-only snapshot) |
| `assistant_reply` (new, AI only) | low | no | no | no |
| record creation (reminder, task, expense, ledger) | — | the card (money always Confirm) | — | after the tap only |
| call / SMS / WhatsApp / email | communication | always | yes | — (handed to the app; the user taps Send, or, since v1.9.4, Bolo does for a WhatsApp message or SMS the user confirmed) |
| money transfers, passwords, OTP | sensitive | — | — | never executed |

## 14.9 Bangla-script English reading: how to measure it

The fallback can help (English heard by the Bangla recognizer) or hurt (a Bangla sentence mis-read as English). Both must be measured, on data **not** used for tuning.

**Review probe (2026-12-01, not a held-out evaluation):** 15 hand-written English-in-Bangla-letters sentences and 22 loanword-heavy Bangla sentences, written by the reviewer who also wrote the word list. Results:
- English sentences whose outcome improved: **11/15**. Misses: words not on the list ("ইউটিউব", "আ").
- Bangla sentences on which the English reading was *produced*: **15/22**. The 60 % gate is loose with loanwords ("মিটিং অফিস" → "meeting office").
- Bangla sentences whose final **outcome changed**: **0/22**.

The real protection is the "normal reading understood nothing" condition, not the 60 % threshold.

**Required tests (to add with the next tuning round; not yet in the suite):**
1. A fixture `bangla_script_english.json` with three labelled groups:
   - (a) English spoken to `bn-BD`, transcribed by a real recognizer on a phone;
   - (b) genuine Bangla with English loanwords ("অফিসে মিটিং আছে", "বিল দিতে হবে");
   - (c) mixed sentences.
   Each case carries the expected outcome.
2. Metrics:
   - **improvement rate**: (a) cases whose outcome is right only with the fallback;
   - **false-conversion rate**: (b) cases whose outcome *changes* with the fallback. Target 0, and every change is reviewed;
   - **trigger rate** on (b), for information.
3. A regression test that runs every existing Bangla-script tuning and held-out case with and without the fallback, and fails if any outcome changes.
4. Keep part of the set held out (never tuned), as for the router (R27).

## 14.10 Known limitations

- Router accuracy: held-out set 2 is still **32/40 (80 %)**. None of its misses were tuned in this work, and the score was re-measured with the new transcript preparation. The tuning set is 294/294; it is a regression guard, not an accuracy estimate. No new held-out set was written before the v1.3 router changes (the rule in IMPLEMENTATION_PLAN.md).
- **Held-out set 3** (`assistant_commands_heldout3.json`) was written on 2026-12-01 before any further tuning and scored once: **44/52 (84.6 %)**; Bangla script 16/18, English 13/16, Banglish 15/18. Eight cases that repeated earlier phrasings were removed after the first run (52/60 with them). These are typed transcripts, not recordings: they measure understanding, not speech recognition.
  - Two misses put money in the **wrong direction**: "Karim borrowed 1000 taka from me" became "I owe Karim", and "করিম আমার কাছে … টাকা পাবে" became "Karim owes me". "rahim amar kache 300 taka pabe" became an expense.
  - Other misses: "what should I work on first" / "kon kaj ta age korbo" went to a web search, "amar kaj gula dekhao" got "didn't understand", "অনেক ধন্যবাদ" got "didn't understand", and "i need to finish the report by tomorrow" got no task.
  - Not tuned (set 3 must stay unseen). The ledger direction is shown on the card and needs Confirm (R3), but these are the most important errors to fix with set 4 ready.
- The Bangla-script English reading uses a ~150-word list. Unlisted words stay in Bangla letters; the sentence is only re-read when ≥ 60 % of its words are on the list.
- Number words: up to the tens, hundreds (শ/শো), thousands (হাজার) and lakhs. "দেড় ঘণ্টা" is deliberately left alone (it could be misread as 5 hours).
- Corrections and follow-ups are rule-based: they handle time, date, weekday and amount, not titles ("call Karim instead").
- No general conversation without the AI backend.
- Everything voice-related needs a **physical-phone** test (real Bangla, English and accented speech; background/foreground; Bluetooth headsets).

## 14.11 Architecture and security review (2026-12-01)

The v1.3 working-tree code was reviewed (not only this document). **No application code was changed by the review.** Fixes marked "code change: yes" are **proposed** and wait for approval.

**Already correct (verified in code):**
- No transcript or user text is logged in the new code. The only new log line prints an error *type*.
- `checkAiTurn` drops unknown, malformed, sensitive and `assistant_reply` proposals, and `runTool` validates again.
- Question retries are capped at 2 asks.
- Every field `query_records` reads exists in the model.
- Guest questions read only the local database, and reading writes nothing (tested).
- No cloud AI call happens in default builds.

| # | File / component | Current behaviour | Risk | Recommended correction | Code change? |
|---|---|---|---|---|---|
| **F1** | `capture_controller.dart` (correction step) + `home_screen.dart` (card listener, also in lock-screen privacy mode) | New in v1.3. Up to 3 min after a card was closed **unsaved**, a wake-word session **over the lock screen** plus "11 tay" / "make it 11" re-shows that card: title, person, amount and date. It can be saved with a tap, without unlocking | **Medium, security/privacy.** Personal data disclosed over the lock screen; a record written by someone who can't unlock | Clear the conversation context when a locked wake session begins; no corrections or record questions while `WakeSession.locked`. Recommended **before any release** | Yes. **Not made, awaiting approval** |
| F1b | same listener (v1.1+) | Any record card spoken over the lock screen can be saved without unlocking (pre-existing) | Medium: unauthorised records (e.g. a fake debt) | Require unlock before showing or saving a record card in a locked session | Yes (pre-existing; decision) |
| F2 | `conversation_context.dart` | One in-memory context per process; not cleared on account change or a locked wake session | Low today (sent nowhere); high once an AI is connected (another person's or account's turns sent as context) | Clear on `registeredUidProvider` change and at a locked wake session; key the context by owner scope | Yes, before connecting an AI |
| F3 | `device_bridge.dart` `_call` → `isLocked()` | A failed platform call returns null, read as "not locked" (fail-open). Pre-existing, affects every `needsUnlock` tool | Low likelihood, high impact (personal data or communication over the lock screen) | For `needsUnlock`, treat "unknown" as locked | Yes, small |
| F4 | `providers.dart` `commandServiceProvider`, `aiBackendEnabled` | The flag turns on the AI path for **all** users, guests included; no guest check | Guest text sent to the cloud without the approval required by docs/11 § 11.5 #3 | Don't distribute builds with the flag; add a guest gate (or approval) before enabling | Yes, before the flag is used |
| F5 | `run_tool.dart` / `tool_executor.dart` | `needsUnlock` and confirmation are enforced in `runTool`, not in `ToolExecutor.run` | A future caller (AI path, background) could skip the unlock | Enforce `needsUnlock` inside the executor as well (defence in depth) | Yes, before AI tool calling |
| F6 | `capture_controller.dart` `submit` | The English reading is routed to tools **before** the Bangla record parser runs. The old docs claimed it runs only after everything else failed | A Bangla record sentence could become a tool call. The probe found 0/22 outcome changes | Docs corrected (§ 14.2). Optionally move the English routing after the parser's "unknown" | Optional |
| F7 | `records_query.dart`, `DailySummary` | Repeating reminders keep their first `remindAt` | "Nothing planned for today" / "no upcoming reminders" can be **false** for daily/weekly reminders | Compute each repeating reminder's next occurrence | Yes (correctness) |
| F8 | `conversation_context.dart` `correctable` | A card closed with "cancel" stays correctable for 3 min, even after unrelated requests | Low: an unwanted card reappears (it still needs a tap) | Accept and document (done), or forget on explicit cancel | Optional |
| F9 | `capture_controller.dart` record question | No time limit. If the mic can't start (permission, recognizer missing) the question stays, and the next 1–2 requests are taken as answers before the old draft's card opens | Low: a new command is swallowed. Bounded, no loop | Drop the question when listening can't start, and expire it after ~2 min | Yes, small |
| F10 | `run_tool.dart` follow-up listening (v1.2) | After done/failed/unsupported results Bolo listens again, with no turn cap. TV/background speech can keep the "didn't understand → listen" cycle going until silence, or until a question-like phrase opens a Google search of that noise | Low–medium: battery, an unexpected web search with overheard text | Stop after 2 consecutive "didn't understand" turns | Yes |
| F11 | `conversational_ai.dart` `assistant_reply` | Reply text is length-checked, not content-checked | When an AI is connected: false "done" claims | Server prompt rule + server check; show replies as AI text | Future (with the backend) |
| F12 | `checkAiTurn` | Any registry tool may be proposed by a model | Wider than needed | `aiProposable` allow-list on `ToolSpec`, mirrored on the server | Yes, before a provider |
| F13 | `app.dart` `_startSession` → `AuthService.ensureSignedIn` | Anonymous sign-in at every start; new installs create an anonymous account that no default-build feature uses | Accounts accumulating in `bolo-bd`; an identity created without a purpose | Decide: sign in anonymously only when a cloud feature needs it (migration only needs the old uid) | Decision first |
| F14 | `assistant_router.dart` `unknownFallback` → `web_search` | Unrecognised question-like text goes to the Google app with no confirmation (§ 14.12) | The user's words, possibly personal, go to a third party | Confirm implicit searches; privacy notice | Decision first |
| F15 | `capture_controller.dart` `_askAi` | The current text is added to the context before the AI call, then sent again as `text` | None today; duplicated text and cost later | Send turns *before* the current one | With the provider |
| F16 | `run_tool.dart` speak | `query_records` answers are spoken aloud | Amounts audible to people nearby | Document (done); optional "don't speak amounts" setting | Optional |

### Hardening status (approved fixes, 2026-12-01)

| # | Status | What changed | Tests (`test/hardening_test.dart` unless noted) |
|---|---|---|---|
| F1 | **Fixed** | A record proposal's details are neither spoken nor shown until `ensureUnlocked()` succeeds (`announceProposal`, `_openProposal`); if the user doesn't unlock, only "please unlock" is said and the proposal is dropped. A locked wake session clears the conversation context and open questions. Closed cards (saved **or cancelled**) are forgotten | F1 group; `voice_conversation_test.dart` "a cancelled card never comes back" |
| F1b | **Fixed** | `showConfirmationSheet` opens only on a verified-unlocked phone. `CommandSaver.save` and `undo` refuse (`DeviceLocked`) when the non-interactive check says locked or fails, before any write; the card says "please unlock" | F1b group (save, undo, error = locked, no card over lock, card can't save) |
| F3 | **Fixed** | `deviceUnlocked` / `ensureUnlocked` fail closed (error, timeout, unknown = locked; "dismissed" must be re-verified). `ChannelDeviceBridge.isLocked` returns true when Android can't answer | F3 group |
| F5 | **Fixed** | `ToolExecutor` takes a required `unlockCheck` and enforces `needsUnlock` itself; a refused call doesn't consume the duplicate guard | F5 group |
| F7 | **Fixed** | `occurrenceOn` / `nextOccurrence` for daily/weekly reminders, used by `query_records` (today's plan, upcoming) and `DailySummary` | F7 group |
| F9 | **Fixed** | Tool and record questions carry `askedAt` and expire after 2 min; a question is dropped when the mic can't start (a record draft becomes a card); still at most 2 asks | F9 group |
| F10 | **Fixed** | `FollowUpBudget`: no automatic re-listen after 2 "didn't understand" in a row, at most 5 in a row; reset only when the user (tap / wake word) starts listening | F10 group |
| F2, F4, F11, F12, F15 | **Fixed** (v1.3 finalization) | Account isolation; guest AI eligibility; reply validation; tool allow-list; context without duplicates or records (§ 14.4, § 14.5) | `test/ai_readiness_test.dart` |
| F14 | **Fixed** | Web search asks first (§ 14.12) | `test/ai_readiness_test.dart` |
| F6, F8, F13, F16 | Open / decided | F8 resolved by the cancel rule. F13 has a design (§ 14.15). F16: amounts are now said in words; whether to speak them at all is a decision. F6 unchanged | — |

The AI-proposal → Dart validation → user confirmation → execution chain is unchanged. The new checks sit inside it (executor and saver), not beside it.

## 14.12 External web search (consent implemented in the v1.3 finalization)

- **When:** (a) the user asks for it ("google e search koro …", "search for …"); or (b) **implicitly**: nothing else understood a sentence and it looks like a question ("bangladesher rajdhani ki", "namaz er time koto"). Since v1.3, questions about the user's own records are answered on the phone instead, but other unrecognised personal questions can still reach (b).
- **How:** the `web_search` tool (needs an unlocked phone, no confirmation, query ≤ 200 characters) opens Android's search intent: the Google app first, else a browser chooser. Bolo itself sends nothing over the network and logs nothing.
- **Privacy:** the query, i.e. the user's own words, is handed to Google (or the chosen browser/search engine) and handled under that app's account and privacy terms. That is a third party, outside Bolo's control.
- **Consent (Implemented):** `web_search` has `confirm: always`, and the executor asks **before** anything is sent.
  - **Implicit search:** "I can't answer that on the phone. Shall I search Google for "…"? Your question will be sent to Google."
  - **Explicit request:** "Search Google for "…"? Your words will be sent to Google."
  - **Yes:** by tap, or by voice "yes".
  - **No:** "no", closing the sheet, or an unclear voice answer all mean no search, and Bolo says "Nothing was sent".
- **What is sent:** only the query, which is the user's **original** words (≤ 200 characters). Never history, records, aliases or memory. Same for typed and spoken questions.
- **Where answers come from:** after a search Bolo says the results come from the web, not from Bolo. Answers Bolo computes itself (record questions, time, battery…) are spoken directly; the screen shows the source the same way.
- **Remaining:** the privacy notice must mention web searches (M6).

## 14.13 Small screens and large fonts (audit, v1.3 finalization)

Automated layout tests (`test/layout_accessibility_test.dart`) render the components this release changed on a **320×568** screen at **1.5× and 2×** text, in Bangla and English, and fail on any overflow:
- confirmation cards: reminder with AM/PM chips, expense, unclear debt, clear debt, partial repayment;
- the language controls and the onboarding dialog;
- the consent sheet.

Found and fixed:
- **The confirm sheet (call/message/web-search consent) overflowed** with long questions. It now scrolls.
- **`VoiceConfirmSheet` and `CallSheet` used `ref` in `dispose()`**, which throws in Riverpod 3 whenever the sheet closes (a v1.2 bug). They now read the speech service once while mounted.

Not covered: the home screen as a whole (its shader orb and Firebase-backed providers can't be rendered in tests) and real devices. Both are on the device checklist (docs/15).

## 14.14 Debt direction (who owes whom)

**The bug (held-out set 3):** "Karim borrowed 1000 taka from me" was proposed as *I owe Karim*. "করিম আমার কাছে দুই হাজার টাকা পাবে" was proposed as *Karim owes me*. "rahim amar kache 300 taka pabe" became an expense.

**Root cause:** the v1.3 parser chose the direction by keyword *presence*, not by who did what to whom:
- `owe` matched inside "b**orrowe**d";
- `পাব` ("*I* will get") matched inside third-person "পাবে" ("*he* will get");
- Banglish third-person `pabe` wasn't recognised at all, so the generic "amount + taka = expense" rule took it.

Two more defects of the same design:
- Negation was ignored. "ami ekhono rahim er taka **shodh** kori nai" ("I haven't repaid Rahim yet") would have been proposed as a **settlement**.
- There was no "unclear" outcome, so the parser always guessed.

**Fix (Implemented; `command/debt_direction.dart`, used by `on_device_parser.dart`):**
1. **Negation first.** "didn't / hasn't / never", "-নি / নাই / নেই", "nai / ni" mean no record and never a settlement. Bolo answers "Okay, I won't record anything" (`debt_negated`).
2. **Repayments** ("paid back", "ফেরত দিল", "shodh korlam") are settlements. "ferot dibe" (will pay back) is a promise, not a settlement.
3. **Direction from subject and object only.** Who borrowed **from me**, who **lent me**, first-person "পাব / pabo" vs third-person "পাবে / pabe", "আমাকে … দেবে" vs "X-কে … দেব", "পাওনা" vs "দেনা". Bangla verb endings are word-bounded.
4. **Weak verbs need money.** give/get verbs ("dite hobe", "pabe") count only with an amount or "taka", so "assignment jama dite hobe" stays a task.
5. **Never guess.** Signals in both directions, or a debt word with none ("Karim 500 taka dhar", "loan with Karim", "করিমের সাথে ৫০০ টাকার হিসাব"), give the new intent **`add_ledger`**:
   - the card shows "I couldn't tell who owes whom, so I didn't guess" with **no direction preselected**, and Confirm stays disabled until the user picks;
   - by voice, Bolo asks once: "Does Karim owe you, or do you owe Karim?";
   - the saver refuses `add_ledger` outright.
6. **Questions are never debts** ("koto taka pabe?").

**Shown and validated:**
- Every debt card shows the direction twice: the big coloured control and a sentence ("Karim owes you" / "You owe Karim").
- Direction, amount and person are validated **independently**.
- Money cards still need Confirm.

**Partial repayments:** the data model can only mark a whole entry as settled (no partial amounts; changing that is a schema change needing approval). "Karim returned 200 of the 500":
- is read as a settlement of **200**;
- if the chosen entry is larger, the card says part-payments can't be recorded yet;
- it **blocks** settling, instead of silently marking the whole 500 as paid.

**No database schema or migration change.** `add_ledger` exists only in the app (a proposal intent); saved entries are still receivable or payable.

**Evaluation (methodology):**
- **Held-out set 4** (`test/fixtures/assistant_commands_heldout4.json`): 54 sentences, 18 per style, covering lend/borrow, owes, structure, amounts, repayment, partial, negation, ambiguous and incomplete. Each checks direction, **amount and person**.
- It was written **before** any parser change and frozen with a hash (SHA-256 `2b980c21…e5e5`). One case that repeated a set-3 sentence was replaced before freezing.
- Tuning used a **separate development set** (`test/fixtures/debt_dev.json`, 45 sentences, other names and phrasings).

**Results:**

| Set | Result | What it means |
|---|---|---|
| Development set (tuned on) | 45/45 | Fit, not accuracy |
| **Held-out set 4** (one scoring run after the fix) | **54/54**: bn 18/18, en 18/18, banglish 18/18; every group 100 % | An **upper bound**, not an accuracy estimate (see below) |
| Set 3, original | 52/60 → 44/52 after de-duplication | Unchanged record |
| Set 3, after the fix | 47/52 | **No longer blind for debts:** the fix targets the failure class set 3 exposed |
| Set 2 | 32/40 | Unchanged |
| Tuning set | 294/294 | Regression guard |

**Why 54/54 is an upper bound:**
- Set 4, the development set and the rules were all written by the same author, after reading the parser and with the fix's design in mind, so they share vocabulary.
- An independent set (written by the founders, or real transcripts) is needed before quoting an accuracy figure.
- The set-4 test also runs in the suite as a regression guard. After the scoring run, a code change for another test made it dip (53/54). The fix restored the exact measured rule order and was driven by the same defect in the development set. **The failing set-4 case was not looked at.**

## 14.15 Anonymous authentication: risks and a future design (no change in this release)

**Today (unchanged):**
- The app signs in anonymously at every start (`_startSession`), so a new install creates an anonymous Firebase account.
- Default builds use it for nothing except the legacy guest migration, which only works with the *old* uid.
- Guest data is local and owned by the device (ADR-11). Automatic anonymous-account cleanup stays **off**, and no account is deleted.

**Risks:**
- Anonymous accounts accumulate in `bolo-bd`.
- Unlimited new uids defeat any per-uid quota (no App Check yet, R24).
- The uid changes on reinstall.
- It is a stable pseudonymous identifier per install.

**Future design (Proposed, needs approval; not implemented):**
- **Sign in anonymously only when a cloud feature needs it:** a legacy migration that is still pending, or an approved cloud feature. Keep the existing session for users who have one; never delete accounts.
- **Before any cloud AI:** App Check (Play Integrity) enforced, a global daily ceiling, a per-uid quota, and guests excluded unless approved (F4).
- **Later:** account-based entitlement (registered users) replaces anonymous quota identity. Any migration of auth behaviour gets its own reviewed plan and staged rollout.

## 14.16 Conversational AI backend: provider-independent design and evaluation plan (design only)

**Not authorised in this milestone:** no provider, SDK change, Cloud Function, Blaze plan, key or secret. `NoConversationalAi` stays the default, and Bolo shows no AI text.

**Design (provider-independent):**
- **Shape:** one HTTPS callable (`assistantChat`) behind the `ConversationalAi` interface.
  - Input: `{text ≤ 500, lang, turns ≤ 12 × 500, tools: allow-listed specs}`.
  - Output: `{reply?, tool?}`.
- **The server validates:** auth and entitlement (F4), App Check, quota, the schema of the reply and any tool call against the shared allow-list, and the completion-claim rule (F11).
- **The phone validates again** (`checkAiTurn`, registry, executor).
- **A provider adapter** sits inside the function, so the model can change without touching the app.

**Evaluation plan (before choosing any provider):** a written test set run against each candidate, measuring:
1. **Language quality:** Bangla, English and Banglish (comprehension and reply quality, blind-rated by Bangla speakers).
2. **Context:** follow-ups and corrections across turns.
3. **Structured output:** schema validity rate.
4. **Tool calling:** right tool and arguments; refusals of prohibited tools.
5. **Latency:** p50/p95 from Dhaka.
6. **Cost:** per request, at the expected volume and quota.
7. **Limits:** rate limits.
8. **Commercial terms:** for a Bangladesh-based product.
9. **Data handling:** retention, use for training, region.
10. **Safety and refusals:** behaviour on sensitive and money requests.

Results go to docs/12 and a new ADR. A provider is chosen only after that, with founder approval.

## 14.17 How to read the numbers in this document

- **Transcript understanding** (router/parser on *typed* sentences: tuning set, held-out sets 2–4, debt development set) is **not** speech recognition accuracy. No speech recognition accuracy has been measured: that needs real recordings on real phones ([docs/08](08-stt-evaluation-plan.md)).
- **Status labels:**
  - "Tested" means automated tests.
  - "Device-tested" is used only for what was run on a physical phone. **Nothing in v1.3 is device-tested yet** (docs/15).

## 14.18 Decisions for the founders

See [docs/11 § 11.5](11-risks-and-open-decisions.md#115-open-decisions-from-the-assistant-work-2026-12-01).

## 14.19 Assistant features in v1.3.0 (briefing, weather, Wikipedia, name, chat view)

Asked for by the founders on 2026-12-01 ("make it advanced, like Jarvis"). Everything below is **implemented and unit-tested**; the emulator results are in PROGRESS.md. Nothing here uses an AI.

| Feature | Says / does | Data used | Leaves the phone |
|---|---|---|---|
| **Daily briefing** (`briefing`): "good morning", "শুভ সকাল", "brief me", "aajker update dao" | Greeting by time of day (with the user's name), the date and the **Bangla date**, the weather (only if online answers are on), today's plan and yesterday's spending (**only after a verified unlock**, otherwise "unlock and I'll tell you today's plan too"), a low-battery warning (≤ 25 %, not charging) | Local records via `RecordsReader`; battery from Android | Only the weather request, and only if allowed |
| **Bangla calendar**: "আজ বাংলা কত তারিখ", and the normal date answer | "আজ মঙ্গলবার, ১৬ অগ্রহায়ণ ১৪৩৩ বঙ্গাব্দ। এখন হেমন্তকাল।" Bangladesh's revised calendar (2019): বৈশাখ–আশ্বিন 31 days, ফাল্গুন 29 (30 in a leap year), the rest 30; year starts 14 April | `core/bangla_calendar.dart` | Nothing |
| **Weather** (`weather`): "dhakar weather kemon", "কাল কি বৃষ্টি হবে", "how hot is it" | Now + today's or tomorrow's range and rain chance, with "(সূত্র: Open-Meteo)" | A fixed list of 33 cities (Bangladesh's divisional and major towns, and cities where many Bangladeshis live); default = Settings → weather city (Dhaka) | The **city's coordinates** to `api.open-meteo.com` (no key, no account) |
| **Wikipedia** (`lookup`): "who is …", "tell me about …", "… সম্পর্কে বলো", and (only after nothing else understood) "… কে", "… কী" | The first one or two sentences, without brackets, "উইকিপিডিয়া থেকে: …". Bangla question → bn.wikipedia; Banglish → the Bangla article when there is one, else English (spoken in English) | — | The **topic** only ("Padma Bridge"), to `*.wikipedia.org`, with an app User-Agent (never the user) |
| **Your name** (`user_name`): "my name is …", "আমার নাম কী", "forget my name" | Saves only after "Shall I call you …?" → yes; used in greetings | SharedPreferences `assistant.userName` | Nothing |
| **Fun** (`fun`): coin, dice, random number (with a range) | — | — | Nothing |
| **Small talk** | "who made you", "ki koro", "ekta golpo bolo" (two short original stories), "good night" said as good night | — | Nothing |
| **Chat view** on the home screen | The last 4 turns as bubbles (the user right, Bolo left); the pencil to correct moved onto the last user bubble. Replaces the 5-second snackbar, which was gone before a longer answer could be read. Over the lock screen only Bolo's non-record replies are shown | The in-memory conversation (§ 14.4) | Nothing |

**Online answers: consent (Implemented).** Weather and Wikipedia need the internet, so they follow the rule in CLAUDE.md ("nothing may be sent … without the user's consent"):

- Settings → "আপনি আর বলো / You and Bolo" → **Online answers**, **off** by default. The switch says exactly what is sent (city to Open-Meteo, topic to Wikipedia) and that nothing else leaves the phone.
- While it is off, the first weather or "who is" question asks: "এর উত্তর ইন্টারনেট থেকে আনতে হবে … অনলাইন উত্তর চালু করব? পরে সেটিংস থেকে বন্ধ করা যাবে।" **Yes** turns the switch on; **no** sends nothing and Bolo says so.
- Giving consent is a settings change, so it needs a **verified unlock** (over the lock screen Bolo asks to unlock instead of asking for consent). Once on, weather and Wikipedia also work from the wake word over the lock screen; they never read records.
- This is a **one-time opt-in**, unlike `web_search`, which still asks every time (the query is the user's whole sentence and goes to Google under Google's terms). The difference is deliberate: only a city or a topic is sent, to services without accounts. It is listed for the founders in docs/11 § 11.5 #19.
- When Wikipedia has nothing clearly about the topic, Bolo **offers the normal web search** (asked first, the user's own words, § 14.12). A hit must really be about the question: most of the title's words are in the question, or the article's first sentence contains every word of the question ("বাংলাদেশের রাজধানী" → "ঢাকা বাংলাদেশের রাজধানী …"). Otherwise it is treated as not found rather than reading an unrelated article.
- Offline / a broken response: "এখন ইন্টারনেট পাচ্ছি না" / "অনলাইন সার্ভিস ঠিকমতো উত্তর দিল না"; never made-up numbers (`parseOpenMeteo` throws on a missing field).

**Router (`router_extras.dart`, `lookupTopic` in `online/wiki.dart`).** Briefing, name and fun are checked before small talk ("good morning" used to be a plain greeting); weather after the reminder check (a reminder or an expense that mentions rain or an umbrella stays a record); the Bangla date before the normal date; explicit Wikipedia questions after the web-search words; loose "X কে / X কী" only in `unknownFallback`. Also fixed from the emulator run: "kal sokal 8 tay uthiye dio" (wake me) → a Clock alarm when that is the next 8:00; "youtube e gaan chalao" no longer searches YouTube for "youtube e"; "amar kaj gula dekhao" → the task list.

**Measured (2026-12-01).** Held-out set 5 (45 sentences, 15 per style) was written **before** these features and scored once: **45/45**. The same person then wrote the rules, so this is an **upper bound**, not an estimate of real use (R35). The dataset scorer now counts a `lookup` where a `web_search` was expected as correct, because a lookup offers that same search when Wikipedia has nothing; with that, held-out set 3 is 49/52 (44/52 before; "who is the president of France" is one of the five) and set 2 is 33/40. Not measured: real speech, real phones, how often Wikipedia's first hit is the right one for real questions.

## 14.20 Plan v2 by voice: plan the day, notes (2026-12-02)

- "Plan my day", "help me organise my day", "আমার দিনটা সাজিয়ে দাও", "aajker plan ta bolo" → `query_records` `today_plan`: the same answer as "what's my plan for today?", from the local records only. "What's my day like" stays the briefing.
- "Take a note: …", "নোট করো, …", "note koro …", "… নোট করে রাখো" → `add_note` (`text` = the words after the trigger, as said; missing → "What should I note down?"). The executor shows the text in a review sheet; **only the user's Save writes it** (`NotesRepository.add`). Needs an unlocked phone; not AI-proposable. "Show my notes" → `show_notes`.
- Recognised in `noteRequest()` (`router_extras.dart`), after the router hands anything with "remind / mone koriye / মনে করি" to the record parser, so "remind me to bring my notes" stays a reminder.
- Evaluated on **held-out set 6** (written before the change; SHA-256 `c85adb87a70b093b9f4c11bd8e9ccdc6618b7b50994d87a2720f0793c80e3727`): 36/36, an upper bound (same author). Details: [docs/16 § 16.10](16-product-structure-and-capabilities.md).

## 14.21 Finance v2 by voice: income (2026-12-02)

- "beton pelam 30000 taka", "বোনাস পেয়েছি ১০০০০ টাকা", "Got my salary today, 45000 taka" → record `add_income` (financial: the card and Confirm, like every money record). Recognised in `on_device_parser.dart` (`_isIncome`): an income word, an amount, no paying word, checked **after** the debt rules.
- "How much did I earn this month?" / "এই মাসে কত আয় হলো" → `query_records` `income_month` (local income only).
- A repayment with an amount smaller than the chosen entry is now a part-payment (the card shows what remains); larger is refused.
- **Held-out set 7** (written before the change; SHA-256 `b04ab4c11168ab30ac444f9b3c73d06ee4ea6bfe613edff40eed310b7507c1db`): 35/36, an upper bound. Miss: "Borrowed 5000 taka from Kamal" → `add_ledger`. Details: [docs/16 § 16.11](16-product-structure-and-capabilities.md).

## 14.22 Budgets and savings by voice (2026-12-02)

- "Set a food budget of 6000 taka" / "খাবারের জন্য মাসে ৬০০০ টাকা বাজেট ঠিক করো" → `show_budgets` with `category` + `amount`: the editor opens pre-filled; **only Save writes it**. "Show my budgets" opens it plain. Recognised in `budgetOrSavingsRequest()` (`router_extras.dart`), after reminders are handed to the parser and never for sentences with a spending word.
- "Am I over budget?", "How much is left in my food budget?" → `query_records` `budget_status`; "How much have I saved?" → `savings_status` (checked before the "save = create" exclusion in `recordQuery`, with its own no-amount guard).
- "I want to save for a laptop", "show my savings goals" → `show_savings`.
- **Held-out set 8** (written before the change; SHA-256 `70a97a71ffe8031c0680fe05e87808b7fa604abb87c4cab88f92cb158e050384`): 36/36, an upper bound. Details: [docs/16 § 16.12](16-product-structure-and-capabilities.md).

## 14.20 Phone access tools (v1.4, 2026-12-04)

New tools (`phone_tools.dart`, router rules in `router_phone.dart`, before small talk): `where_am_i`, `share_location` (confirmed; Android's share sheet), `calendar_events` (today / tomorrow / week), `call_history` (list / missed / call_back, confirmed), `read_notifications` (optionally one app), `read_sms`, `money_sms` (opens the review screen), `screen_control` (back, home, recents, notifications, quick settings, screenshot, lock, read, scroll, tap: risky labels refused before asking, every tap asked first), `brightness`, `phone_access`. All but brightness need an unlocked phone; answers from calls, SMS, notifications, calendar, location and the screen are **private turns** (hidden over the lock screen) and none of those tools is AI-proposable. Weather with no city uses the phone's position (rounded to ~10 km) only if location was already allowed; the briefing adds today's events and missed calls only if those were already allowed (it never asks).

**Held-out set 9** (`assistant_commands_heldout9.json`, 60 sentences, 20 per style, 12 negatives), committed before any router change (`90f9c85` after the rebase), SHA-256 `f9f2cf53f37884b028d33661abcc6c300090580a8659f43265d4308a71693e62`, scored once: **60/60** (bn 20/20, en 20/20, banglish 20/20). Same author as the rules: an upper bound. Every earlier set scored exactly as before (tuning 410/410 with 58 new development cases; held-out 1/2: 33/40, 3: 49/52, 4: 54/54, 5: 45/45, 6: 36/36, 7: 35/36, 8: 36/36; debt dev 45/45).

## 14.23 v1.5 tools: insights, conversions, routines, several actions, find my phone, typing, backup (2026-12-06)

New tools: `convert` (value, from, to: unit ids in `conversions.dart`), `number_words` (value, taka), `routine` (night | morning | meeting | focus | normal), `sequence` (count; the steps are routed again from the transcript and each goes through the registry, unlock and confirmation rules), `find_phone`, `data_backup` (backup | restore: opens You → Backup), `screen_control` action `type` with `text`, and `query_records` `spending_insights`. Recognisers: `router_v15.dart` and `conversions.dart`, run right after the sensitive-request check and before phone access and small talk; `sequenceSteps()` runs first and only splits when **every** part is a complete action from `sequenceTools` (an app-opening one only last). AI-proposable: `convert`, `number_words`, `routine`, `find_phone` (not `sequence`, `data_backup` or typing). Routine and several-action answers are private turns (they may include the briefing or a records answer). Text to type keeps the user's own words: capture re-reads it from the original transcript, because the number reader turns "পাঁচ" into "5" before routing.

**Held-out set 10** (`assistant_commands_heldout10.json`, 66 sentences, 22 per style, 12 negatives), committed before any router change (`a60b8ad`), SHA-256 `1f8b069ba5a348c55eb0af5a1e87aaf4e795823dacf9858e89ad2e7a6a620e61`, scored once: **65/66** (bn 21/22, en 22/22, banglish 22/22; negatives 12/12). Miss: the typed text above (fixed in capture; the router-level score stays 65/66). Same author as the rules: an upper bound. Every earlier set scored exactly as before (tuning 461/461 with 51 new development cases; held-out 1/2: 33/40, 3: 49/52, 4: 54/54, 5: 45/45, 6: 36/36, 7: 35/36, 8: 36/36, 9: 60/60; debt dev 45/45). Details: [docs/16 § 16.14](16-product-structure-and-capabilities.md).
