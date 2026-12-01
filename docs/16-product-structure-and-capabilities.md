# 16. Product structure, navigation and capability registry

Status: **implemented on branch `feature/complete-assistant-shell`** (not released). Written 2026-12-02 against v1.3.0.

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
| **Plan** | Reminders and tasks (working), plus the "Coming to Bolo" strip for the rest of productivity | existing `TasksScreen` with a header |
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
| `available` | Implemented and ready | Opens the real feature (its tab), or for ask-Bolo features a page with a real example and **Ask Bolo** (→ Home). No badge is shown: "Coming soon" never sits on something that works |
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

Changing a status is a product decision: update this table and `CAPABILITY_MATRIX.md` in the same change.

## 16.5 Capability matrix (generated from the registry, 2026-12-02)

21 available · 2 need setup · 44 coming soon · 0 beta · 0 unavailable (67 total).

**Plan**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `tasks` | Tasks | ✅ Available | Plan tab | — |
| `reminders` | Reminders | ✅ Available | Plan tab | notifications |
| `upcoming` | Upcoming | ✅ Available | Plan tab | — |
| `daily_planner` | Daily planner | ⏳ Coming soon | Info page | — |
| `calendar` | Calendar | ⏳ Coming soon | Info page | calendar |
| `notes` | Notes | ⏳ Coming soon | Info page | — |
| `routines` | Routines | ⏳ Coming soon | Info page | — |
| `habits` | Habits | ⏳ Coming soon | Info page | — |
| `goals` | Goals | ⏳ Coming soon | Info page | — |
| `completed` | Completed | ⏳ Coming soon | Info page | — |

**Finance**

| Id | Name | Status | Opens | Permissions (asked on first use) |
|---|---|---|---|---|
| `expenses` | Expenses | ✅ Available | Finance tab | — |
| `debts` | Debts and dues | ✅ Available | Finance tab | — |
| `finance_overview` | Overview | ✅ Available | Finance tab | — |
| `spending_categories` | Spending categories | ✅ Available | Finance tab | — |
| `income` | Income | ⏳ Coming soon | Info page | — |
| `repayments` | Repayments | ⏳ Coming soon | Info page | — |
| `budgets` | Budgets | ⏳ Coming soon | Info page | — |
| `savings_goals` | Savings goals | ⏳ Coming soon | Info page | — |
| `monthly_reports` | Monthly reports | ⏳ Coming soon | Info page | — |
| `finance_insights` | Insights | ⏳ Coming soon | Info page | — |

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
| `conversions` | Time and unit conversions | ⏳ Coming soon | Info page | — |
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
| `personality` | Assistant style | ⏳ Coming soon | Info page | — |
| `connected_services` | Connected services | ⏳ Coming soon | Info page | — |
| `plans` | Plans | ⏳ Coming soon | Info page | — |
| `data_management` | Your data | ⏳ Coming soon | Info page | — |
| `help` | Help and support | ⏳ Coming soon | Info page | — |

Notes on the honest edges:
- **Income** is not a record type. Adding it needs a schema change (Drift + Firestore codec + rules), so it is Coming soon, not faked on the Finance screen.
- **Repayments**: today a debt can only be marked fully settled; part-payments are Coming soon.
- **Completed**: the repository has no "completed" query; adding one is small but was out of scope here.
- **Calendar**: a reminder card can add the event to the phone's calendar app; a calendar *view* in Bolo is Coming soon.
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
| Completed history, Upcoming filter | a `watchCompleted…` query on `RecordsRepository` | local only |
| Notes, Routines, Habits, Goals | schema (new record types) | local-only for guests |
| Income, partial repayments, budgets, savings goals, monthly reports, insights | schema; reports/insights computed on the phone (like the daily summary) | money keeps poisha + Confirm; never AI-written |
| Daily planner, calendar view | existing reminders/tasks; calendar read permission only if reading the phone calendar | ask permission on first use |
| Translation, explanations, document summaries / Q&A, PDF help, professional writing, open conversation | `ConversationalAi` provider (IMPLEMENTATION_PLAN step 4): Blaze, API key in Secret Manager, deploy approval | docs/14 § 14.5/14.12 gates; guest cloud AI stays off; files only after explicit pick |
| Document storage, file organisation, reading lists | storage decision (local vs registered sync) | no automatic file access |
| Connected services (email, calendar) | OAuth clients, restricted-scope verification (Gmail) | per-service consent, revocable |
| Communication hub, meeting prep | notification listener (IMPLEMENTATION_PLAN step 3) | user opt-in; messages in memory only |
| Plans / subscriptions | pricing decision, billing provider, entitlements read from the registry (`FeatureId`) | never lock today's free features retroactively without a decision |
| Assistant style (personality) | a small preference + reply templates | — |
| Your data (export / delete all) | export format; delete path for local + any cloud data | needs an approved migration/deletion plan for Firestore data |

Recommended next milestone: **"Plan v2, on the phone"**: Completed history + Notes + Daily planner from real data. It is the most-requested area, needs no external service, and exercises the schema-migration path that Income and Budgets will need next.
