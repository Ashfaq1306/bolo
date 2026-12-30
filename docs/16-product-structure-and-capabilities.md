# 16. Product structure, navigation and capability registry

Status: product shell (PR #7), Plan v2 (PR #8, § 16.10), Finance v2 (PR #9, § 16.11) and budgets and savings goals (PR #10, § 16.12) merged 2026-12-02; phone access (§ 16.13) added 2026-12-04 (**released in v1.4.0**); insights, conversions, routines, several actions at once, find my phone, type by voice and backup (§ 16.14) added 2026-12-06 (**v1.5.0**).

This document describes what Bolo *is structured to become*, and, separately and precisely, what of it works today. Where the two differ, the app says so on screen (§ 16.4).

## 16.1 Product identity

- **Bolo**, a personal AI assistant. Bangladesh first, global later. Bangla, English and Banglish; voice and text.
- Tone: friendly, calm, helpful, honest. Bolo is a digital assistant: it never presents itself as a person, and never claims feelings or abilities it doesn't have.
- Tagline (use sparingly, e.g. store listing, onboarding): *"Your AI. Your Everyday Companion."* It is **not** shown in the app yet.
- "AI" today means on-device understanding (ADR-13). No AI provider is connected to `ConversationalAi` (CLAUDE.md). The structure below prepares for one; it doesn't pretend one exists.

## 16.2 Information architecture

Five primary destinations (bottom bar on phones, navigation rail at ≥ 720 dp):

| Tab | What it is | Built from |
|---|---|---|
| **Home** | The assistant: greeting, voice orb, text input, conversation, follow-up questions, "Try asking" suggestions, today's summary, link to Explore | `HomeScreen` (unchanged behaviour + suggestions + Explore link) |
| **Plan** | Reminders and tasks (working); tool buttons for Daily planner, Notes and Completed (Plan v2); the "Coming to Bolo" strip for the rest | existing `TasksScreen` with `TabHeader` |
| **Finance** | Monthly expenses with categories, debts and dues (working), plus the strip | existing `MoneyScreen` with a header |
| **Explore** | Everything else Bolo helps with, in five groups, each with an honest status | new `ExploreScreen` |
| **You** | Language, speaking, assistant, profile, memory, account, privacy, about (working), plus the strip | existing `SettingsScreen` with a header |

Rules:
- Existing screens were **not** redesigned or replaced by placeholders. Each gained an optional `title` and `header`; nothing else changed in them, except one accessibility fix (Tasks section headings no longer overflow at 2× text on 320 dp).
- Over the lock screen the shell is not shown at all (unchanged: only the robot, no tabs, docs/14 F1).
- The wake word always brings Home forward (`shellTabProvider`).

## 16.3 Navigation behaviour

- One source of truth for the visible tab: `shellTabProvider` (`features/shell/feature_widgets.dart`). Not persisted; Bolo opens on Home.
- **Lazy tabs**: a tab's page is built the first time it's opened, then kept in an `IndexedStack`, so scroll position and state survive switching. Nothing for Plan/Finance/Explore/You is built at startup (tested).
- **Android back**: on Plan/Finance/Explore/You, back returns to Home; on Home it leaves the app. Pages pushed over a tab (feature pages, sheets) pop first and return to the tab they came from (tested).
- No nested navigators: feature pages are ordinary routes on the root navigator.

## 16.4 Capability registry and availability states

`app/lib/features/shell/feature_registry.dart` is the **only** place a capability's status is written. Badges, the Explore list, the tab strips, the feature pages and the assistant's "that's planned" answer all derive from it.

Each entry: stable id (`FeatureId`, string key like `document_summaries`), group (which tab lists it), status, icon, destination, setup requirement, permissions. Names, descriptions and "Try saying" examples are localized in `feature_text.dart` through exhaustive `switch`es, so a new id without text in both languages doesn't compile.

| Status | Meaning | What opening it does |
|---|---|---|
| `available` | Implemented and ready | Opens the real feature (its tab or its own screen, `feature_pages.dart`), or for ask-Bolo features a page with a real example and **Ask Bolo** (→ Home). No badge is shown: "Coming soon" never sits on something that works |
| `beta` | Implemented, experimental | Page with a Beta label, an honest explanation, and **Open**. (No feature uses it today) |
| `comingSoon` | Visible, not operational | Page: what it will do, "This is planned and doesn't work yet…", and **no action button** |
| `requiresSetup` | Works after something is turned on | Page explaining the setup and **Open settings** (→ You) |
| `unavailable` | Deliberately not supported | Page explaining the limitation. (No feature uses it today) |

Honesty rules (enforced by tests in `test/assistant_shell_test.dart`):
- Nothing that isn't available shows records, numbers or results. No sample or invented data anywhere.
- Every available entry has a way in; every ask-Bolo entry has an example in both languages, and **each example is run through the real offline pipeline** (router → record parser → fallback) and must reach the capability it illustrates.
- Home's "Try asking" suggestions are likewise checked against the pipeline. Tapping one only fills the type box; nothing runs until the user sends it, and records still need the confirmation card.
- A tab's strip never lists something that works on that tab.
- Permissions are listed for information only; Bolo never requests one because a section is visible.

**Finding things (2026-12-29):** Explore lists all 80 capabilities by area, working ones as tiles and planned ones folded. The search (Home and Explore) finds functions and settings, not records, by Bangla, English or Banglish words, on the phone (`feature_search.dart`). A new capability needs its everyday words there.

`security_privacy` includes the optional app lock and the privacy page since v1.9.2 (docs/40).

Changing a status is a product decision: update this table and `CAPABILITY_MATRIX.md` in the same change.

## 16.5 Capability matrix (from the registry, 2026-12-29: v1.5 list + Bolo Home concept)

45 available · 2 need setup · 33 coming soon · 0 beta · 0 unavailable (80 total).

**Plan**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `tasks` | Tasks | ✅ Available | Plan tab | — |
| `reminders` | Reminders | ✅ Available | Plan tab | notifications |
| `upcoming` | Upcoming | ✅ Available | Plan tab | — |
| `daily_planner` | Daily planner | ✅ Available | Own screen (from its tab) | — |
| `notes` | Notes | ✅ Available | Own screen (from its tab) | — |
| `completed` | Completed | ✅ Available | Own screen (from its tab) | — |
| `calendar` | Calendar | ⏳ Coming soon | Info page | calendar |
| `routines` | Routines (v1.5) | ✅ Available | Own screen (from its tab) | — (each step's own access: Do Not Disturb, brightness) |
| `habits` | Habits | ⏳ Coming soon | Info page | — |
| `goals` | Goals | ⏳ Coming soon | Info page | — |

**Finance**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `expenses` | Expenses | ✅ Available | Finance tab | — |
| `debts` | Debts and dues | ✅ Available | Finance tab | — |
| `finance_overview` | Overview | ✅ Available | Finance tab | — |
| `spending_categories` | Spending categories | ✅ Available | Finance tab | — |
| `income` | Income | ✅ Available | Finance tab | — |
| `repayments` | Repayments | ✅ Available | Finance tab | — |
| `budgets` | Budgets | ✅ Available | Own screen (from its tab) | — |
| `savings_goals` | Savings goals | ✅ Available | Own screen (from its tab) | — |
| `monthly_reports` | Monthly reports | ✅ Available | Own screen (from its tab) | — |
| `finance_insights` | Spending insights (v1.5) | ✅ Available | Own screen (from its tab) | — |
| `money_sms` | Money SMS (v1.4) | ✅ Available | Own screen (from its tab) | sms |

**Explore · Knowledge and documents**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `knowledge_base` | Notes and knowledge | ⏳ Coming soon | Info page | — |
| `document_storage` | Documents | ⏳ Coming soon | Info page | files |
| `document_summaries` | Document summaries | ⏳ Coming soon | Info page | files |
| `document_qa` | Ask your documents | ⏳ Coming soon | Info page | files |
| `pdf_assistant` | PDF help | ⏳ Coming soon | Info page | files |
| `file_organization` | File organisation | ⏳ Coming soon | Info page | files |
| `reading_lists` | Reading lists | ⏳ Coming soon | Info page | — |

**Explore · Communication**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `email_assist` | Email drafts | ✅ Available | Ask Bolo (Home) | — |
| `message_drafting` | Messages | ✅ Available | Ask Bolo (Home) | contacts |
| `contact_shortcuts` | Calls and contacts | ✅ Available | Ask Bolo (Home) | contacts |
| `meeting_prep` | Meeting preparation | ⏳ Coming soon | Info page | — |
| `communication_organizer` | Communication hub | ⏳ Coming soon | Info page | — |

**Explore · Everyday help**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `calculations` | Calculations | ✅ Available | Ask Bolo (Home) | — |
| `web_research` | Web search | ✅ Available | Ask Bolo (Home) | — |
| `general_questions` | Quick answers | 🔑 Needs setup | Ask Bolo (Home) | — |
| `weather` | Weather | 🔑 Needs setup | Ask Bolo (Home) | — |
| `translation` | Translation | ⏳ Coming soon | Info page | — |
| `conversions` | Conversions (v1.5) | ✅ Available | Ask Bolo (Home) | — |
| `local_discovery` | Nearby places | ⏳ Coming soon | Info page | — |
| `travel_planning` | Travel planning | ⏳ Coming soon | Info page | — |
| `shopping_research` | Shopping research | ⏳ Coming soon | Info page | — |

**Explore · Learning and growth**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `study_planner` | Study planner | ⏳ Coming soon | Info page | — |
| `learning_goals` | Learning goals | ⏳ Coming soon | Info page | — |
| `explanations` | Explanations | ⏳ Coming soon | Info page | — |
| `language_practice` | Language practice | ⏳ Coming soon | Info page | microphone |
| `reading_progress` | Reading progress | ⏳ Coming soon | Info page | — |
| `personal_growth` | Personal development | ⏳ Coming soon | Info page | — |

**Explore · Work and business**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `business_organizer` | Business organiser | ⏳ Coming soon | Info page | — |
| `meeting_notes` | Meeting notes | ⏳ Coming soon | Info page | — |
| `professional_writing` | Professional writing | ⏳ Coming soon | Info page | — |
| `project_planning` | Project planning | ⏳ Coming soon | Info page | — |
| `work_tasks` | Work tasks | ⏳ Coming soon | Info page | — |
| `small_business` | Small-business help | ⏳ Coming soon | Info page | — |

**Explore · Phone control (v1.4)**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `screen_control` | Screen control | ✅ Available | Ask Bolo (Home) | accessibility |
| `location_help` | Location | ✅ Available | Ask Bolo (Home) | location |
| `phone_calendar` | Phone calendar | ✅ Available | Ask Bolo (Home) | calendar |
| `call_history` | Call history | ✅ Available | Ask Bolo (Home) | call history |
| `notification_reading` | Read notifications | ✅ Available | Ask Bolo (Home) | notification access |
| `sms_reading` | Read SMS | ✅ Available | Ask Bolo (Home) | sms |
| `brightness_control` | Brightness | ✅ Available | Ask Bolo (Home) | modify system settings |
| `find_phone` | Find my phone (v1.5) | ✅ Available | Ask Bolo (Home) | — |
| `type_by_voice` | Type by voice (v1.5) | ✅ Available | Ask Bolo (Home) | accessibility |
| `multi_command` | Several actions at once (v1.5) | ✅ Available | Ask Bolo (Home) | — |

**You**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `profile` | Profile | ✅ Available | You tab | — |
| `languages` | App language | ✅ Available | You tab | — |
| `speaking` | Speaking and voice | ✅ Available | You tab | microphone |
| `personalization` | Assistant name and hands-free | ✅ Available | You tab | — |
| `memory` | Memory | ✅ Available | You tab | — |
| `notifications` | Notifications | ✅ Available | You tab | notifications |
| `security_privacy` | Privacy and security | ✅ Available | You tab | — |
| `account` | Account | ✅ Available | You tab | — |
| `about` | About Bolo | ✅ Available | You tab | — |
| `bolo_home` | Bolo Home (physical device, docs/31) | ⏳ Coming soon | Concept page: every control disabled, no values, says no device exists | — |
| `personality` | Assistant style | ⏳ Coming soon | Info page | — |
| `connected_services` | Connected services | ⏳ Coming soon | Info page | — |
| `plans` | Plans | ⏳ Coming soon | Concept page: Free (today) and the intended Premium, Business and Government plans; no price, nothing to buy | — |
| `data_management` | Backup & restore (v1.5) | ✅ Available | Own screen (from its tab) | — (Android's file picker) |
| `help` | Help and support | ⏳ Coming soon | Info page | — |
| `phone_access` | Phone access (v1.4) | ✅ Available | Own screen (from its tab) | — (it is where each one is allowed) |

Notes on the honest edges:
- **Income** and **payment history** (Finance v2) are kept only on the phone, also for registered accounts, until registered sync. The Finance screens say so.
- **Calendar**: a reminder card can add the event to the phone's calendar app; a calendar *view* in Bolo is Coming soon.
- **Notes** are kept only on the phone, also for registered accounts (no Firestore copy until registered sync). The Notes screen says so.
- **Quick answers / Weather** need the one-time "Online answers" consent (docs/14 § 14.19). The status is static (`requiresSetup`) even after consent; the page wording ("works after you turn something on") stays true either way.
- **Memory** is the existing, phone-only contact-alias memory. Long-term AI memory is not built and needs separate approval.
- **Plans** says only that Bolo is free and that plans/pricing aren't decided. No entitlements, prices or payment code exist.

## 16.6 Assistant integration

The pipeline is unchanged: speech/text → transcript preparation → router / record parser → structured proposal → validation → user confirmation → execution. AI never writes records.

One addition, on the **fallback path only** (`unknownFallback`, after the router and the record parser found nothing): `plannedFeatureFor()` (`features/shell/planned_requests.dart`) recognises requests for a few planned capabilities (document summaries, PDF help, translation, study planning, budgets) and Bolo answers, in the reply language, "*Document summaries isn't available in Bolo yet. It's planned; you can see what's coming in Explore.*" instead of a generic "didn't understand".
- It only ever names a capability whose registry status isn't `available`, so it stops matching once one ships.
- It runs after the debt-negation check and before the Wikipedia/web-search fallback, so it never takes a request away from a working feature. All held-out sets score exactly as before (354 existing tests unchanged).

Future capabilities plug in at the same seams: a new `ToolSpec` (phone actions), a record type behind `RecordsRepository` (data), or `ConversationalAi` (open conversation, once approved). The Home screen doesn't need to change for any of them.

## 16.7 Design system

Kept deliberately small, on top of the existing theme (`core/theme.dart`, dark mode only, as before):
- **Status colours** in one function (`featureStatusColor`): available green, beta violet, coming soon neutral, needs setup amber, unavailable error. Always paired with a text label, never colour alone.
- **Components** (`features/shell/feature_widgets.dart`): `FeatureStatusBadge`, `FeatureListTile` (Explore, one card per group with dividers rather than a card per item), `UpcomingFeatureStrip` (sideways scroll, grows with text size), `FeatureInfoScreen`.
- Existing `DepthCard`, Hind Siliguri font with Bangla line height, 52 dp buttons and Material 3 navigation are reused, not replaced.
- Tested at 320×568 with 2× text in Bangla and English (no overflow) and at 1000 dp wide (rail).

## 16.8 Privacy and security review of this change

- No new dependency, permission, network call, Firebase change, database table or migration. `pubspec.lock` is unchanged.
- No user data is read by Explore or the feature pages; the strips and pages are static.
- The planned-capability answer sends nothing anywhere; it is a local phrase.
- Guest behaviour is unchanged (records local-only, ADR-11). No sign-out, account deletion or "sign in to existing account" was added.
- No logging of user text was added.

## 16.9 Roadmap: from structure to function

Ordered by dependency; every step needs the founders' go-ahead (docs/10). "Schema" means a Drift migration, Firestore codec and rules change, which needs the registered-sync plan (ADR-10) in mind.

| Capability | Depends on | Security / privacy notes |
|---|---|---|
| ~~Completed history, Notes, Daily planner~~ | done in Plan v2 (§ 16.10) | — |
| Notes sync for registered accounts | registered sync (Phase 2): outbox, Firestore rules for `notes` | rules change needs approval; never before the guest migration |
| Routines, Habits, Goals | schema (new record types), like `notes` | local-only for guests |
| ~~Income, partial repayments, monthly reports~~ | done in Finance v2 (§ 16.11) | — |
| ~~Budgets, savings goals~~ | done (§ 16.12) | — |
| Insights (spending patterns) | budgets + reports history; computed on the phone | never AI-written; no invented advice |
| Income / payment history sync for registered accounts | registered sync (Phase 2) | rules change needs approval |
| Daily planner, calendar view | existing reminders/tasks; calendar read permission only if reading the phone calendar | ask permission on first use |
| Translation, explanations, document summaries / Q&A, PDF help, professional writing, open conversation | `ConversationalAi` provider (IMPLEMENTATION_PLAN step 4): Blaze, API key in Secret Manager, deploy approval | docs/14 § 14.5/14.12 gates; guest cloud AI stays off; files only after explicit pick |
| Document storage, file organisation, reading lists | storage decision (local vs registered sync) | no automatic file access |
| Connected services (email, calendar) | OAuth clients, restricted-scope verification (Gmail) | per-service consent, revocable |
| Communication hub, meeting prep | notification listener (IMPLEMENTATION_PLAN step 3) | user opt-in; messages in memory only |
| Plans / subscriptions | pricing decision, billing provider, entitlements read from the registry (`FeatureId`) | never lock today's free features retroactively without a decision |
| Assistant style (personality) | a small preference + reply templates | — |
| Your data (export / delete all) | export format; delete path for local + any cloud data | needs an approved migration/deletion plan for Firestore data |

Recommended next milestone: **"Physical-phone validation of v1.4"** (IMPLEMENTATION_PLAN step 1) before more features: the shell, Plan v2 and Finance v2 have only been tested in unit/widget tests and an emulator-free debug build. Upgrade an existing install (schema 1 → 3 on real data), run docs/15 plus the new flows, then release. Finance now has everything but Insights.

## 16.10 Plan v2 (branch `feature/plan-v2`, 2026-12-02)

Three Plan capabilities became real, from the user's own data on this phone. Nothing is suggested, invented or sent anywhere.

| Capability | What it does | Where it lives |
|---|---|---|
| **Daily planner** | Today at a glance: *Overdue* (open tasks due before today, one-time reminders from earlier days never marked done), *Today* in time order (repeating reminders at today's occurrence), *Any time* (undated tasks, high priority first), and how many items fall on tomorrow. Ticking an item does exactly what the Tasks screen does (cancel the alarm, mark done). Repeating reminders have no tick box here, because ticking one on the Tasks screen stops it for good | `features/plan/day_plan.dart` (pure, tested), `daily_planner_screen.dart` |
| **Notes** | Write, edit, pin, search and delete notes (delete asks first and offers Undo). The editor saves only on Save and asks before throwing away changes | `features/notes/`; Drift table `notes` (schema 2, docs/05 § 5.7) |
| **Completed** | Finished tasks (newest first, with "Mark as not done", which also puts a still-future task alarm back) and done reminders; latest 100 of each | `features/plan/completed_screen.dart`; `RecordsRepository.watchCompletedTasks` / `watchDoneReminders` |

**By voice** (offline router, docs/14):
- "Plan my day", "help me organise my day", "আমার দিনটা সাজিয়ে দাও", "aajker plan ta bolo" → today's plan from the records (`query_records`, `what=today_plan`), spoken and shown. "What's my day like" stays the morning briefing (v1.3 design).
- "Take a note: …", "নোট করো, …", "note koro …", "… নোট করে রাখো" → `add_note`. Bolo shows the text in a sheet to edit; **only Save writes it** (Bolo only proposes). With no text ("take a note") Bolo asks "What should I note down?". "Show my notes" / "আমার নোটগুলো দেখাও" → `show_notes`.
- Both note tools need an unlocked phone and are **not** AI-proposable. A sentence with "remind" stays a reminder ("remind me to print my lecture notes"), and "notebook 120 taka" stays an expense.

**Data and safety:** schema 1 → 2 only adds `notes` and its index. Notes are local for every user; there's no Firestore change, rules change, deploy or new dependency. Registered accounts' completed history uses an equality-only Firestore query sorted on the phone, so no new index.

**Evaluation:** held-out set 6 (36 sentences, 12 per style; written and committed **before** any router change, commit `2ad39e3`; SHA-256 `c85adb87a70b093b9f4c11bd8e9ccdc6618b7b50994d87a2720f0793c80e3727`) scored **36/36** on its single run. It was written by the same author as the rules, so treat this as an upper bound. All earlier sets are unchanged (tuning 319/319 with 25 new development cases; held-out 1: 33/40, 3: 49/52, 4: 54/54, 5: 45/45; debt dev 45/45).

## 16.11 Finance v2 (branch `feature/finance-v2`, 2026-12-02)

| Capability | What it does | Where it lives |
|---|---|---|
| **Income** | Record money received (salary, business/sales, freelance, gift, other) through the same card as every money record: amount, source, note, date, and **Confirm**. Shown on the Finance tab ("Income this month", latest 5) | `money/local_finance.dart` (`LocalFinance`), Drift `incomes` (schema 3) |
| **Part-payments** | "Karim returned 200 of the 500": the card now has an editable "amount paid back" (empty = all). Less than owed → the entry stays open with the rest and the card says how much remains; exactly what is owed → settled; more → refused. Each payment is kept in the entry's history (tap a debt). Until now a part-payment was blocked (the card refused to save it). The Settle button also goes through the saver now (unlock check, history) | `command_saver.dart`, `confirmation_sheet.dart`, Drift `ledger_payments`; `RecordsRepository.setLedgerAmount` |
| **Monthly reports** | Any of the last 12 months: income, spending, income minus spending, spending by category, biggest expense, income by source, repayments received / paid. Dhaka months; real sums only | `money/monthly_report.dart` (pure, tested), `monthly_report_screen.dart` |

**By voice** (on-device parser, then the confirmation card):
- "beton pelam 30000 taka", "বোনাস পেয়েছি ১০০০০ টাকা", "Got my salary today, 45000 taka" → `add_income` (financial: always confirmed). It needs an income word, an amount and no paying word, and runs **after** the debt rules, so "bua ke 2500 taka beton dilam" and "income tax 4000 taka dilam" stay expenses and repayments stay repayments. "kal" means yesterday for income, as for expenses.
- "How much did I earn this month?", "এই মাসে কত আয় হলো" → `query_records` `income_month`, from the local income only. If income can't be read, the other record answers still work.

**Data and safety:** schema 2 → 3 only adds `incomes`, `ledger_payments` and their indexes. Income and history are local for every user. For registered (Firestore) accounts a part-payment changes `amountPoisha`, a field the current rules already allow, so there are **no rules, deploy or dependency changes**. The AI backend's schema (`functions/`) doesn't know `add_income`; the AI is off, and that's documented for when it's connected.

**Evaluation:** held-out set 7 (36 sentences, 12 per style; committed before any parser change, `633073e`; SHA-256 `b04ab4c11168ab30ac444f9b3c73d06ee4ea6bfe613edff40eed310b7507c1db`) scored **35/36** on its single run: income 18/18, income questions 6/6, negatives 11/12. The miss: "Borrowed 5000 taka from Kamal" → `add_ledger` (the existing debt rules ask who owes whom instead of "I owe Kamal"). That's on the safe side and wasn't tuned. Same author as the rules, so it's an upper bound. All earlier sets are unchanged; tuning set 333/333 with 14 new development cases.

## 16.12 Budgets and savings goals (branch `feature/budgets-savings`, 2026-12-02)

| Capability | What it does | Where it lives |
|---|---|---|
| **Budgets** | A monthly limit for a spending category, or for all spending. Progress is this month's real expenses: *under*, *near* (from 80 %), *over*, each also said in words (never colour alone). The Finance tab warns about budgets that are near or over. A budget **never blocks** spending; the screen says so | `money/budgets_savings.dart`, `budgets_screen.dart`; Drift `budgets` (schema 4) |
| **Savings goals** | A name, a target and an optional "by when". Put money in or take it out: an amount, then **Confirm**; never more out than is saved. History per goal; a "Reached" mark. The monthly report shows what was put into savings. Bolo only keeps track and **never moves money**; the screen says so | `savings_screen.dart`; Drift `savings_goals`, `savings_deposits` |

**By voice** (offline router):
- "Set a food budget of 6000 taka", "খাবারের জন্য মাসে ৬০০০ টাকা বাজেট ঠিক করো", "bazar er jonno mashe 8000 taka budget set koro" → `show_budgets` with `category` and `amount`: Budgets opens with the editor **pre-filled**, and nothing is saved until Save. "Show my budgets" opens it plain.
- "How much is left in my food budget?", "Am I over budget?", "বাজেটের কত বাকি" → `query_records` `budget_status` (tightest budget first, from local records).
- "I want to save for a laptop", "আমার সঞ্চয়ের লক্ষ্যগুলো দেখাও" → `show_savings`. "How much have I saved?", "কত টাকা জমালাম" → `query_records` `savings_status`.
- Both tools need an unlocked phone and are not AI-proposable. Sentences with a spending word ("budget hotel e 2500 taka khoroch", "spent 1500 from my savings") stay expenses; "remind me about the budget meeting" stays a reminder.
- "Make a monthly budget for me" used to get "that's planned"; it now opens Budgets. The planned-answer matcher stopped naming budgets by itself, because it only names capabilities that aren't available.

**Data and safety:** schema 3 → 4 only adds three tables (tested from the exact v3 SQL and against a fresh install). Budget and savings writes need the user's tap (`userConfirmed`) and an unlocked phone (fail closed), like `CommandSaver`. Everything is local for every user. There are no Firebase, rules, deploy or dependency changes.

**Fixed on the way:** (1) the savings amount dialog disposed its text controller while the dialog was still closing, which would have thrown on real phones (found by a widget test); (2) the Finance tab's category bars used a fixed-width label and overflowed with 2× text on a 320 dp screen (an older bug); the label is now flexible and the amount is never cut.

**Evaluation:** held-out set 8 (36 sentences, 12 per style; committed before any router change, `b744b4b`; SHA-256 `70a97a71ffe8031c0680fe05e87808b7fa604abb87c4cab88f92cb158e050384`) scored **36/36** on its single run, including the pre-filled category and amount. Same author as the rules, so it's an upper bound. All earlier sets are unchanged (6: 36/36, 7: 35/36); tuning set 352/352 with 19 new development cases.

## 16.13 Phone access and background (v1.4, 2026-12-04)

The founder asked for Bolo to "take access of any user's phone by their permissions" and "run in background", and chose to include SMS, call history and accessibility control after being told they are Google Play-restricted (docs/11 § 11.5 #21). Everything is opt-in and purpose-tied: Android's own dialog or settings page the first time it is used, or **You → Phone access**, which lists every permission and special access with its purpose and live status (refreshed when the user comes back from Android settings) and explains Android 13+'s "restricted setting" block for apps installed from a link.

| Capability | What it does | Where it lives |
|---|---|---|
| Location | "Where am I" (nearest town, offline), "share my location" (confirmed, Android's share sheet: the user picks who), weather where you are (rounded ~10 km, only after online-answers consent) | `access/PhoneData.kt`, `tools/phone_tools.dart` |
| Calendar | "What's on my calendar today / tomorrow / this week"; today's events in the morning briefing | `PhoneData.calendarEvents` |
| Call history | "Who called me", missed calls, "call back the last caller" (always asked first; numbers read as "…678") | `PhoneData.callLog` |
| Notifications | "Read my notifications", "who messaged me on WhatsApp": Android's current list, read only when asked | `BoloNotificationListener.current` (PR #5's listener) |
| SMS | "Read my latest SMS"; **Money SMS**: bKash/Nagad/Rocket/bank SMS of the last 30 days become expense/income cards the user confirms; ids of added/ignored ones are remembered, never the text | `PhoneData.sms`, `phone/money_sms.dart`, `money_sms_screen.dart` |
| Screen control | Back, home, recents, notifications, quick settings, screenshot, lock, read the app in front, scroll, tap a button by name. Bolo steps aside (moves its task back) and acts on the app behind | `access/BoloAccessibilityService.kt` |
| Brightness | Up, down, a percentage, max, min, auto; reads the value back | `DeviceTools.brightness` |
| Background | Hands-free keeps running (battery allowlist via Android's dialog); after a restart or update a notification turns it back on with one tap; optional money-SMS alert; "Ask Bolo" quick settings tile | `access/BackgroundReceivers.kt`, `BoloTileService.kt` |

**Safety rules (enforced in code, tested):** OTP/PIN/password/card-number SMS and notifications are dropped on the phone (`SensitiveText`); screen control never reads password fields, private apps (banking, bKash, Nagad, authenticators, the user's list) or Android's settings/permission/installer screens, and never presses send, pay, confirm, delete, install, allow or sign-in (refused before asking, and again on the phone); every tap and call-back is confirmed; nothing read is stored, logged or sent; answers are private conversation turns (hidden over the lock screen) and the tools are not AI-proposable; all but brightness need an unlocked phone.

**Evaluation:** held-out set 9 (60 sentences, 12 negatives; written and committed before the router rules) scored 60/60 once: an upper bound (same author). Every earlier set is unchanged. Emulator (Android 17, release build): every capability above was exercised, including the permission dialogs and settings pages, a simulated missed call and call-back, emulator SMS from "bKash" and "16216", posted notifications with an OTP, the Messages app behind Bolo for read/tap/scroll/screenshot, lock, the update notice and the quick tile (PROGRESS.md v1.4.0). **Not tested on a physical phone**, and not under Android 13+'s restricted-settings block (adb installs aren't restricted).

## 16.14 v1.5: insights, conversions, routines, several actions, find my phone, typing, backup (2026-12-06)

The founder asked to "make it more advanced … at the highest level" and to test it. Everything below runs on the phone; nothing new leaves it.

| Capability | What it does | Where it lives |
|---|---|---|
| Spending insights | Finance → Insights and "where is my money going?", "am I spending more than last month?", "খরচের বিশ্লেষণ দাও": this month so far, daily average, change against the **same point** of last month, where the money goes (by category, with last month alongside), the category that grew most (≥ ৳500 and ≥ 30 %), what is left of this month's income, budgets over/near, and a month-end **estimate** shown only after a week with ≥ 5 expenses and labelled as one | `money/spending_insights.dart`, `spending_insights_screen.dart`, `query_records` `spending_insights` |
| Conversions | "৫ কাঠা কত বর্গফুট", "1 mon e koto kg", "convert 10 kg to pounds", "100 °F in Celsius", "5 feet 6 inch koto cm": land (কাঠা 720 sq ft, বিঘা 20 কাঠা, শতাংশ 435.6 sq ft, acre, hectare; the answer says local sizes differ), weight (মণ 37.3242 kg, সের, ছটাক, ভরি/তোলা 11.664 g, kg, lb), length (হাত, গজ, ফুট…), volume, temperature, data. Numbers in words for cheques ("১২৫০০ কথায় লেখো" → "বারো হাজার পাঁচশত টাকা মাত্র", plus English) | `tools/conversions.dart`, tools `convert`, `number_words` |
| Routines | Plan → Routines: night ("ঘুমাতে যাচ্ছি"), morning ("ঘুম থেকে উঠলাম"), meeting/class/prayer ("মিটিংয়ে আছি", "class e dhukchi", "namaz e jacchi"), focus ("পড়তে বসছি"), back to normal ("meeting sesh"). Steps the user switches on: ringer, brightness, pause music, torch off, an alarm or timer in the Clock app, the briefing. No alarm unless the user sets a time. Silent falls back to vibrate without Do Not Disturb access, and no settings page opens in the middle of a routine; the reply says what really changed | `assistant/routines/`, tool `routine` |
| Several actions at once | "টর্চ জ্বালাও তারপর ভলিউম কমাও", "set an alarm for 7 and turn off the torch": split on then/and/তারপর/আর/ar/comma only when **every** part is a complete phone action Bolo does while staying on screen; one that opens another app may only come last; calls, messages and screen control never. Each step goes through the registry, unlock and confirmation rules on its own | `assistant_router.dart` `sequenceSteps`, tool `sequence` |
| Find my phone | "আমার ফোন কোথায়", "ring my phone": alarm sound at full alarm volume (heard on silent too) and vibration for up to 30 s, a "পেয়েছি / Found it" screen; the alarm volume is put back. Works over the lock screen (nothing private is shown) | `access/FindPhone.kt`, `phone/find_phone_screen.dart` |
| Type by voice | "এখানে লেখো আমি আসছি", "type koro happy birthday": after a confirmation, writes into the focused box of the app in front (or the only box on screen). Never password/PIN/OTP/card boxes (the keyboard's `SecureFieldPolicy`), private apps or Android settings; secret-looking text is refused before asking; **never presses Send**. The typed text is the user's own words, not the number-normalised transcript | `BoloAccessibilityService.typeText`, `phone_tools.dart` |
| Backup & restore | You → Backup ("backup nao", "restore my data"): every record of this phone (tombstones included) in one file saved where the **user** chooses (Android's file picker), optionally protected with a password (AES-256-GCM, PBKDF2-SHA256 120k, `BackupCrypto.kt`). Restore only adds and updates (newer `updated_at` wins), never deletes, in one transaction; only real column names reach the SQL; reminders are rescheduled. Answers docs/18's "a lost or reset phone loses everything" | `backup/backup_service.dart`, `backup_screen.dart`, `MainActivity` |

**Evaluation:** held-out set 10 (66 sentences, 22 per style, 12 negatives; committed before any router change, `a60b8ad`; SHA-256 `1f8b069ba5a348c55eb0af5a1e87aaf4e795823dacf9858e89ad2e7a6a620e61`) scored **65/66** on its single run. The miss was real: "এখানে লেখো আমি পাঁচ মিনিটে আসছি" would have typed "5 মিনিটে" (the number reader runs before routing); capture now types the user's own words. Same author as the rules: an upper bound. Every earlier set is unchanged; tuning set 461/461 with 51 new development cases.

**Emulator (Android 17, release build, 2026-12-06):** v1.4.0 → v1.5.0 update kept every record; ten force-stops during the first launch of a fresh install, then a normal start (docs/19 A2); insights screen and voice answer; conversions and numbers in words; a two-action sentence; night, morning and back-to-normal routines (ringer read back from Android); find my phone (alarm player started, stopped on "Found it", volume restored); typing into Messages (text appeared, nothing sent); a password-protected backup (file starts with `BOLOENC1`, no readable text), then uninstall, reinstall and restore (wrong password refused; all 5 records back, reminder rescheduled). **Not tested on a physical phone.**

**Fixed on the way (found on the emulator):** Banglish routine words ("ghumate jacchi", "meeting sesh") were answered in English; reminder titles kept "remind koro"; "4 tay electric bill" lost the "e" of "electric" (an older bug in the title cleaner).
