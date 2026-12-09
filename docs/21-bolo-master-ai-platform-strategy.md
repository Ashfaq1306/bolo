# 21. Bolo master AI platform strategy: Personal and Business (2026-12-09)

**Status: strategy proposal, revised 2026-12-09 after two founder reviews**, the second confirming four platform decisions (C-1–C-4). This document authorises nothing. The decision register below records what the founders approved as **direction**; nothing in it is authorised for implementation.

**Positioning (🧭 confirmed):** Bolo is one unified AI platform with separate Personal and Organization account systems, one shared mobile application, and a dedicated organization web portal. **Terminology:** "Bolo Organization" is the company and team experience domain (earlier drafts said "Bolo Business"). "Business" remains in proposed plan names (Business Starter, Business Pro) and in a few architecture labels, always meaning the Organization domain.

No application code, schema, Firebase configuration, Firestore rules, Remote Config (build 10), dependency, permission, billing or deployment change was made to write it. Every capability is labelled with what exists today, measured against the repository rather than earlier documents.

**Baseline:** `main` at `f55a2ab`, same as `origin/main`, v1.5.0 (`1.5.0+10`) shipped. The only uncommitted file was `docs/20-v1.6-ai-assistant-roadmap.md`, which this document leaves untouched. docs/20 governs the near-term v1.6 work and its founder decisions (D1–D10). This document is the long-range frame around it and doesn't replace it.

### Capability labels

| Label | Meaning |
|---|---|
| ✅ **Implemented and verified** | In `main`, read in code on 2026-12-09, with automated tests. **"Verified" means in code and tests, not on a physical phone**; nothing since v1.3 has been device-tested (docs/20 G13) |
| 🟡 **Partial** | Some of it exists; the gap is named |
| ❌ **Not implemented** | Doesn't exist (and isn't designed in detail) |
| 📝 **Proposed** | A future capability proposed here or in earlier docs |

Decisions needed from the founders are marked **[F-n]** and listed in § 25.

### Decision-status labels (revised 2026-12-09 after founder review)

Capability labels say what **exists**. Decision labels say what **may happen**. Every recommendation, phase and decision in this document carries one of these:

| Label | Meaning | Who can change it |
|---|---|---|
| 💡 **Strategic recommendation** | Proposed by this document. Not approved; nothing may be built on it | Founders, by an explicit decision |
| 🧭 **Founder-approved direction** | The founders explicitly approved the direction or scope in writing. **Approving a direction does not authorise implementation** | Founders |
| ▶️ **Authorised for implementation** | The founders explicitly said to start a named piece of work. **Nothing in this document is in this state on 2026-12-09** | Founders, per phase |
| 💳 **Needs separate billing / deployment / migration approval** | Even when the direction is approved and the work is authorised, this step needs its own explicit approval (Blaze, paid providers, deploys, Remote Config changes, schema migrations, production data migration, release) | Founders, per action |

### Decision register (as of 2026-12-09)

These come only from explicit founder statements in the 2026-12-09 working session: the docs/20 review, the first review of this document, and the confirmation of four platform decisions (C-1–C-4). They are recorded in the **uncommitted** `docs/20-v1.6-ai-assistant-roadmap.md` § 20.15 and here; **neither is committed yet**. Until they are, this register and docs/20 are the only written record.

| Item | Status | Exact scope |
|---|---|---|
| docs/20 **D1**: v1.6 on-phone conversation scope (period handling, follow-ups, pending-question interruption, title/person corrections, new-conversation controls, clarification UX, response handling) | 🧭 Founder-approved direction (**"approved with boundaries"**). **Not** ▶️: the founder asked to wait for further approval before implementation | Excludes AI integration, permanent memory, schema changes, backend changes and Firebase deployment |
| docs/20 **D3**: held-out set 11 by an independent author, frozen before tuning | 🧭 Founder-approved direction | Process rule; the set isn't written yet |
| docs/20 **D4**: no cloud AI with personal context while the phone is locked, enforced at the execution boundary | 🧭 Founder-approved direction (a rule). Building the guard is docs/20 Phase 4 code, **not yet** ▶️ | Applies to every future cloud AI feature |
| docs/20 **D6**: permanent memory table | **Deferred** by the founder | Needs a separate decision |
| docs/20 **D7**: paid provider evaluation | **Deferred** by the founder; harness and cost comparison only, with no spending | Any paid run is 💳 |
| docs/20 D2, D5, D8, D9, D10 | **Open** (no founder decision) | — |
| **C-1 Separate account identities**: Personal and Organization users have separate accounts. No automatic merging of accounts, conversations, memory, records or identity contexts; the same email doesn't imply a merge. One person may hold both, with separate data and authorisation contexts. A safe account-switching experience in the same installed app is to be designed | 🧭 **Confirmed founder decision** (2026-12-09) | Direction only; the design (§ 6.1, § 7, § 9) is 💡 and building it is not ▶️ |
| **C-2 Organization-funded subscriptions**: the organization owns the subscription and billing relationship; plans include seats; org admins invite employees, assign seats and manage membership; employees get what their organization bought; removing an employee revokes organization access without touching their Personal account; Personal and Organization subscriptions stay separate | 🧭 **Confirmed founder decision** (2026-12-09) | Direction only; no billing or payment work is authorised (💳) |
| **C-3 Hybrid feature and plan control**: Bolo centrally defines plans, feature packages, usage limits and capabilities; Enterprise customers may negotiate custom packages; org admins manage seats, roles, policies and permitted configuration but can't grant themselves unpurchased features or bypass security controls; custom packages use the same central entitlement and authorisation system | 🧭 **Confirmed founder decision** (2026-12-09) | Direction only; the entitlement design (§ 6.1) is 💡 |
| **C-4 One mobile application + web administration portal**: one mobile app for Personal and Organization users with separate sign-in/account contexts; features depend on the active context and its entitlements; organization administrators use a dedicated web portal (organization management, invitations, seats, roles, subscription, usage, policies, relevant workspace capabilities). **No separate Business mobile app by default.** The mobile app need not contain every advanced administration feature | 🧭 **Confirmed founder decision** (2026-12-09). **Supersedes** the earlier "separate Business client" recommendation and the earlier approved "Business web-first" direction (see § 16) | Direction only; building the Organization context and the portal is 💡 / 💳 |
| Personal and Organization as separate product experiences; shared AI foundation with strict data and authorisation boundaries; company knowledge assistant as the first Organization hypothesis; customer discovery before enterprise engineering; ≥ 2 signed design partners before P5 (major Business platform engineering); no unauthorised training on customer information; no enterprise infrastructure without separate approval | 🧭 Founder-approved direction (first review, 2026-12-09: "do not weaken these decisions") | Direction only. Every build step stays ▶️ / 💳 per phase |
| ~~Business web-first~~ | **Superseded by C-4** (2026-12-09): organization **administration** is web (portal); the employee experience is in the one mobile app's Organization context and, where suited, the portal (§ 16) | — |
| Validate the knowledge assistant through interviews **and paid design partners**; production environment and data-migration safety before **paid subscriptions**; evaluate team, skills, costs and legal obligations before major Enterprise work; Personal v1.6 continues incrementally while Business discovery runs in parallel | 🧭 Founder-approved direction (C-1–C-4 confirmation, 2026-12-09: "retain these strategic gates") | Gates only; none authorises work |
| Everything else in this document (F-1 … F-25 except as marked in § 25, phases P0–P10, architecture, plan names, pricing structures) | 💡 Strategic recommendation | — |

---

## 0. The honest starting point (read this first)

The ambition is a global Personal and Enterprise AI platform. The repository is a **well-engineered, privacy-disciplined, Android-only consumer assistant with no AI connected and no backend deployed**. Both statements are true, and the strategy has to respect the distance between them.

| Fact (verified 2026-12-09) | Why it matters |
|---|---|
| **Android only.** No `ios/` or `web/` targets in `app/` | No iPhone users, no browser; enterprise buyers expect both, plus a web admin |
| **Distributed as a sideloaded APK** from GitHub Releases ("install unknown apps"); not on Google Play | Enterprise IT and MDM policies usually block sideloading; consumers distrust it; no store billing |
| **Released builds point at `bolo-bd`**, which ADR-12 defines as the **development** project. `bolo-prod` is deferred | Real users' registered-account data lives in a dev project. Unacceptable for paid Personal plans or Organization subscriptions; it must be fixed before either (🧭 production safety before paid subscriptions) |
| **Firebase Spark plan**; no Cloud Function deployed; `parseCommand` exists only in code; App Check off | There is no running backend. Everything server-side in this document is new work, and it starts costing money |
| **No AI provider connected.** `NoConversationalAi` is the default (ADR-13 still Proposed) | "AI assistant" today means a deterministic on-device router and parser in Bangla, Banglish and English. Good, but not general intelligence |
| **Auth:** anonymous + email/password only; Firestore rules are per-user (`users/{uid}/…`) | No organisations, roles, SSO or SCIM. The data model has no notion of a tenant |
| **v1.4 phone access** reads SMS, call log, notifications and screen text (Accessibility), with consent | A strength for Personal. Because one app serves both contexts (🧭 C-4), these capabilities must be confined to the Personal context, and some organizations' security reviews may still object to their declaration (§ 16 tension, F-21/F-22) |
| **Two main contributors** (git history) | An enterprise platform needs backend, web, security, sales, support and legal capacity the team doesn't have |
| **No paying customer, no customer discovery on record, no pricing evidence** | Every commercial number here is an assumption to test |
| **No physical-device validation since v1.3** (PROGRESS.md) | The existing product's real-world quality is unknown |

**Conclusion, argued in the rest of this document:**
- **Bolo is one unified AI platform** (🧭 C-1–C-4) with:
  - separate Personal and Organization account systems;
  - one shared mobile application, with Personal and Organization contexts;
  - a dedicated organization web portal;
  - shared, tightly controlled platform infrastructure: never shared customer data or unrestricted context.
- **The Personal experience can evolve incrementally** from this codebase.
- **The Organization experience cannot be bolted onto the current backend.** It needs new organization identity and membership, entitlement and billing services, a multi-tenant data plane, a web portal, and a carefully isolated Organization context inside the existing app.
- The Organization experience starts with **customer discovery and paid design partners**, not with building an enterprise platform (🧭).

---

## 1. Executive product vision

**Vision:** Bolo is an honest, Bangla-first AI assistant. It helps a person run their day and helps a team find, write and act on what it knows, always as an AI that proposes and a human who confirms.

**Positioning thesis** (📝, to validate):
- The frontier models are a commodity Bolo rents; Bolo doesn't win on raw model intelligence.
- Bolo can win on **(a)** natural Bangla, Banglish and English, voice-first, on the phones people actually use;
- **(b)** trust: local-first personal data, AI that never claims an action it didn't take, confirmation before anything consequential;
- **(c)** fit with how Bangladeshi individuals and organisations actually work: mobile-first staff, WhatsApp-centric communication, mixed-language documents, price sensitivity;
- **(d)** local presence for sales, support and onboarding.

**One platform, two experience domains** (🧭 C-1–C-4; component design 💡):

```
 ┌──────────────────────── One Bolo mobile app (Android exists; iOS 📝 F-3) ───────────────────────┐
 │  Account switcher (📝): exactly ONE active context at a time                                    │
 │  ┌─ Personal context ────────────────────────┐   ┌─ Organization context (per org) 📝 ─────────┐ │
 │  │ personal sign-in · local-first Drift ✅    │   │ org sign-in (SSO/OIDC/password) · separate │ │
 │  │ on-device router ✅ · phone access ✅      │   │ encrypted store · no phone-access tools    │ │
 │  │ personal memory (D6 deferred)              │   │ org knowledge, tasks, assistant            │ │
 │  └────────────────────────────────────────────┘   └────────────────────────────────────────────┘ │
 └───────────────┬─────────────────────────────────────────────────┬────────────────────────────────┘
                 │ personal token                                  │ org-member token (tenant-bound)
 ┌───────────────▼─────────────────────────────────────────────────▼────────────────────────────────┐
 │ Shared platform services (📝): identity · entitlement & feature registry · AI gateway & routing │
 │ usage metering · audit & security monitoring · tool-contract registry · language layer         │
 └───────────────┬─────────────────────────────────────────────────┬────────────────────────────────┘
                 │ personal scope only                             │ one tenant scope only
 ┌───────────────▼──────────────────────┐   ┌──────────────────────▼──────────────────────────────┐
 │ Personal data services               │   │ Tenant-isolated Organization data services (📝)    │
 │ Firebase (registered sync, Phase 2), │   │ membership, seats, roles, policies, documents,     │
 │ personal subscription                │   │ vector index, connectors, org audit, org billing   │
 └──────────────────────────────────────┘   └──────────────────────▲──────────────────────────────┘
                                                                   │
                                  ┌────────────────────────────────┴───────────────────────────┐
                                  │ Organization web portal (📝): admins (and employees for    │
                                  │ web-suited workspace tasks); same backend authorisation    │
                                  └────────────────────────────────────────────────────────────┘
```

---

## 2. Bolo Personal strategy

**Who:** students, professionals, freelancers, small-business owners and everyday smartphone users in Bangladesh first.

**What exists (✅ unless marked):**
- Voice and text assistant in three languages.
- Reminders, tasks, notes, alarms.
- Expenses, income, debts, budgets, savings; spending insights.
- Questions about one's own records, answered locally.
- Daily briefing; weather and Wikipedia with consent; web search with consent.
- Phone actions (calls, messages with confirmation, settings, media).
- Routines; several actions in one sentence; backup and restore.
- AI keyboard and WhatsApp reply help via the user's **own PC** (docs/17).
- Wake word; lock-screen privacy.
- Gaps: general conversation ❌; general memory ❌ (docs/20 D6 deferred); iOS ❌.

**Strategy:**
1. **Finish being trustworthy before being clever.** Device validation, a production Firebase project, Play Store distribution (with the restricted-permission declarations, docs/11 #21) and docs/20's v1.6 conversation work.
2. **Add general AI as a metered cloud layer** on top of the on-device core, behind the gateway (§ 6). On-device features have near-zero marginal cost per use, so a generous free core is affordable.
3. **Keep the core experience useful and accessible for free users** (💡): records, reminders, money basics, voice and phone actions. This is a guiding principle, **not a permanent commitment that every on-device capability stays free**. Where an advanced on-device feature belongs (Free, Plus or Pro) is decided with usage and willingness-to-pay data [F-6]. A feature already in free users' hands shouldn't be moved behind a paywall without notice and a reason.

**Free / Plus / Pro: hypotheses only** (💡). The plan names are proposed categories, not approved names. Boundaries, limits and any prices are **untested hypotheses** until real usage and willingness-to-pay data exist (F-6, F-7).

| Capability | Free (hypothesis) | Plus (hypothesis) | Pro (hypothesis) |
|---|---|---|---|
| Core on-device assistant: records, money, plans, reminders, phone actions, backup | ✅ Included today; hypothesis: stays included | Same + possible advanced on-device extras | Same |
| Cloud AI conversation (explain, write, summarise) | Small daily allowance, economy model | Larger allowance; standard models | Largest allowance; stronger models on demand |
| Conversation context length | Session only (current: 12 turns) | Longer sessions | Longer sessions; optional saved history (needs a decision, docs/20 § 20.7) |
| Personal memory ("remember that…") | Basic, explicit, local (when approved, F-8) | Larger | Larger, with optional encrypted backup |
| Document help (PDF/photo summary) | A few per month | More | More, longer documents |
| Voice | On-device recognizer | Optional cloud speech (📝, needs evaluation) | Same, higher limits |
| Integrations (Google Calendar/Gmail etc.) | ❌ | 📝 later | 📝 later, more |
| Automation | Routines (exists) | Scheduled routines (📝) | Multi-step routines (📝) |

Monetisation dependencies:
- Google Play Billing for in-app subscriptions on Android, which needs a Play listing [F-4].
- Local payment rails (e.g. mobile financial services) are a separate legal and technical evaluation [F-7].
- Personal subscriptions are separate from Organization subscriptions (🧭 C-2).
- **No payment code until approved.**

---

## 3. Bolo Organization strategy

**Not "the consumer app with a logo".** Bolo Organization is the company and team experience: an employee signs into their **Organization account** (separate from any Personal account, 🧭 C-1) in the same Bolo app (🧭 C-4) or the web portal. They ask, and Bolo answers from **company-approved knowledge, with citations, within that employee's permissions**. It drafts and summarises work, and proposes approved actions in connected systems with human confirmation. The organization pays for it (🧭 C-2).

What the Organization domain contains:
- Company and team AI assistance.
- Organization-funded subscriptions and seats.
- Organization knowledge and documents.
- Employee roles and permissions.
- Organization administration and policies, via the web portal.
- Organization-specific usage and audit controls.

**MVP hypothesis** (🧭 approved as the first hypothesis; to validate in discovery and with **paid design partners**): a **Bangla-and-English company knowledge assistant** for organisations with:
- policies, SOPs and manuals in Bangla and English;
- many staff asking the same questions (HR, operations, branch or field staff);
- no deep existing investment in Microsoft 365 Copilot or Gemini for Workspace.

Delivery, per C-4:
- **Employees** ask questions in the Organization context of the mobile app (Bangla voice for field staff is a differentiator) and, where useful, in the web portal (office PCs, long documents).
- **Admins and knowledge managers** upload and manage documents, permissions, seats and policies **in the web portal**.

Why this wedge:
- It is valuable without integrations.
- Its risk is reading, not writing.
- It exercises the hardest platform parts (tenancy, membership, entitlements, permissions, citations, injection defence) early.
- It plays to the Bangla differentiation.

**Later layers:**
- Productivity: meeting prep and summaries, report drafts, communication drafts.
- Workflow actions through connectors, with approval chains.
- Department analytics on authorised data.

Each layer has its own phase gate (§ 22).

**What the Organization experience is not at MVP:**
- No autonomous agents taking external actions.
- No ERP or CRM write-back.
- No self-hosted deployments.
- No compliance claims.

---

## 4. Enterprise-first commercial positioning

The founders state B2B is the primary commercial direction. This document accepts that as the goal, with one **disagreement on sequencing**:
- **Enterprise sales need proof the team can't yet show**: a production environment, security documentation, uptime, references.
- **Small and mid-size Bangladeshi organisations** (SMEs, NGOs, educational institutions, professional-services firms) are the accessible first market. Large enterprises and regulated financial institutions come after a security programme and references exist.

**Stakeholders and what each must hear before buying:**

| Stakeholder | Their question | What Bolo must show (status) |
|---|---|---|
| Owner / CEO | Will it save time or money; what does it cost | Pilot metrics: questions answered, time saved, adoption (❌, needs a pilot) |
| CTO / CIO / IT director | Integration, identity, admin control, vendor risk | SSO, admin portal, tool on/off, data export (❌) |
| Security team | Isolation, encryption, audit, incident response | Security whitepaper, pen test, audit logs, policies (❌) |
| Operations / department heads | Does it fit real workflows | Workflow demos with their documents (❌) |
| HR | Policy questions, onboarding, employee data handling | Permission-aware retrieval, offboarding (❌) |
| Procurement / legal | Contract, DPA, data location, exit terms | DPA template, retention and deletion terms (❌, needs counsel) |

**Answers the product must eventually give** (the brief's questions, mapped to sections):
- Privacy: § 7, § 17.
- Employee access control: § 9.
- Model restriction: § 18.
- Document permissions: § 10.
- Activity review: § 17, audit.
- Tool disabling: § 13.
- Spend control: § 21.
- Integrations: § 15.
- Immediate access removal: § 9, SCIM and sessions.
- Contract end: § 17, retention and deletion.
- Incident investigation: § 17.

**Claims policy:** no certification (SOC 2, ISO/IEC 27001), regulatory compliance or "enterprise-ready" claim until it is true and documented. Regulatory requirements (Bangladesh's data-protection rules, sector rules such as central-bank guidance for financial institutions, GDPR for EU customers) **must be assessed by qualified counsel** [F-12]. This document doesn't state them.

---

## 5. Target customer profiles (hypotheses to validate)

| Segment | Profile | Pain | Bolo fit | Risk |
|---|---|---|---|---|
| P1 Students | Bangla-first, Android, low budget | Organising study, deadlines, money | Free tier; voice; Bangla explanations | Low willingness to pay |
| P2 Professionals and freelancers | Mixed-language work, WhatsApp clients | Drafting, scheduling, money owed | Plus/Pro writing, reply help, debts | Competes with free general chatbots |
| P3 Small-business owners | Run shop or service from phone | Ledgers, reminders, customer messages | Existing finance and debt tools + AI drafting | Needs reliability and local payments |
| B1 SMEs (20–300 staff) | Policies in Word/PDF, WhatsApp/Google tools | Repeated staff questions, onboarding, reports | Knowledge assistant MVP | Budget; needs low price and fast setup |
| B2 NGOs and development organisations | Field staff, SOPs, donor reporting, Bangla + English | Field guidance, report drafting | Bangla voice + knowledge + reports | Procurement cycles; donor data rules |
| B3 Educational institutions | Teachers, admin staff, circulars | Admin Q&A, document drafting | Knowledge + drafting | Low budgets; policy sensitivity |
| B4 Professional services (audit, legal, consulting) | Document-heavy | Search, summaries, drafts | Knowledge + document help | High confidentiality expectations |
| B5 Large enterprises and banks | M365/Workspace estates, strict security | Already offered Copilot/Gemini | Bangla-specific add-on at most | Long cycles; certification demands; **not an MVP target** |

**First action, no code [F-1]:** interview 15–25 organisations across B1–B4. Secure **2–3 design partners** willing to pilot with real (non-sensitive first) documents and pay a pilot fee.

---

## 6. Shared AI platform architecture (📝)

One **AI gateway** service serves both product lines. Product-specific behaviour comes from **policy**, not separate engines.

```
 client request (mobile app: Personal or Organization context / organization web portal)
   │  context token (Personal account | org member bound to ONE tenant) + App Check (defence in depth only)
   ▼
 ┌──────────────────────────── AI gateway (Cloud Run, 📝) ───────────────────────────┐
 │ 1 authN/Z      → who, which product, which tenant, which role                     │
 │ 2 policy       → product policy (Personal/Business) + tenant AI policy            │
 │                  (allowed models, tools, data sources, retention, languages)      │
 │ 3 entitlement  → subscription + seat + plan/package (central registry), quotas    │
 │ 4 context      → turns (+ personal memory if consented) | tenant retrieval (ACL)  │
 │ 5 router       → task class × policy × cost → model tier                          │
 │ 6 provider     → adapter (provider A/B/C, self-hosted), timeouts, fallbacks       │
 │ 7 output check → schema, tool allow-list, claim filter, citation check            │
 │ 8 metering     → tokens, cost, latency, outcome (no content)                      │
 │ 9 audit        → Business: who asked what class of thing, which sources, which    │
 │                  tool proposed/approved (content retention per tenant policy)     │
 └───────────────┬──────────────────────────────────────────────┬───────────────────┘
                 │ proposal (never an executed action)          │ answer (+ citations)
                 ▼                                              ▼
   Personal: phone validates again (checkAiTurn → runTool → confirm)   Business: action service validates,
   (✅ exists on the phone)                                         applies approval policy, executes (📝)
```

**What already exists to build on:**
- `ConversationalAi` interface, `checkAiTurn` and `aiProposableTools` (✅).
- `toolRegistry` with schemas, risk and confirmation (✅).
- `parseCommand`'s Zod validation and quota pattern (🟡, not deployed).
- docs/14 § 14.5 and § 14.16 server design (📝).

**Hosting recommendation:** Cloud Run services in the same Google Cloud organisation as Firebase, instead of extending Cloud Functions for everything.
- Longer requests and streaming.
- Concurrency control.
- Container portability, which keeps dedicated and self-hosted options open later.

`parseCommand` can stay a function or move behind the gateway [F-10].

### 6.1 Platform services and their responsibilities (💡 proposed architecture; implements 🧭 C-1–C-4)

None of these services exists today, except the pieces marked ✅. Each is a logical responsibility; several may share one deployable service at first.

| # | Service | Responsible for | Not responsible for |
|---|---|---|---|
| 1 | **Identity and authentication** | Proving who is signing in. **Two separate identity pools:** Personal accounts (Firebase Auth today: anonymous + email/password ✅) and Organization identities, isolated per tenant (password, OIDC/SAML SSO, MFA; Identity Platform multi-tenancy or a B2B vendor, F-9). Issues context-bound tokens (a Personal token or an org-member token for exactly one tenant) | Deciding what anyone may do; linking identities across pools (never automatic) |
| 2 | **Personal account services** | Profile, consent records (online answers, cloud AI), personal settings, account deletion, the Personal subscription link | Anything organisational |
| 3 | **Organization identity and membership** | Organizations (tenants), members, invitations, membership status (invited/active/suspended/removed), groups and departments, SCIM/JIT provisioning, offboarding | Billing; feature availability |
| 4 | **Subscription and billing management** | Who pays (a **Personal account** or an **organization**, never mixed), plan version, add-ons, negotiated contract terms, billing period, renewal, expiry, invoices or store receipts, verified server-side | What a given employee may do |
| 5 | **Seat and license management** | Seat counts per organization subscription; assigning and reclaiming seats; seat-gated features; a seat ledger with an audit trail | Membership itself (a member can exist without a seat, e.g. an invited or admin-only user, by policy) |
| 6 | **Central entitlement and feature registry** | The product catalogue Bolo controls: feature keys, packages, plans (versioned), usage limits, Enterprise custom packages (as data, created only by Bolo through an audited process). Computes **effective entitlements** per subscription and per seat | Turning features on for individuals (that is policy and roles); whether a feature is built (that is `feature_registry.dart`, below) |
| 7 | **Role-based authorisation and organization policies** | Org roles (Owner, Admin, Billing Admin, Knowledge Manager, Member, Auditor), permissions, document ACLs (RBAC + ABAC), and the organization's **policies**: restrictions an admin chooses *within* what was purchased (disable a feature or tool, restrict models, retention within allowed ranges, data sources, languages) | Granting anything that wasn't purchased |
| 8 | **AI gateway and model routing** | One path to any model for both domains: verifies the context token, asks entitlement + policy + authorisation for a decision, builds context from exactly one scope, routes to a model tier, validates outputs (schemas, tool allow-list, claim filter, citations), meters usage | Executing actions; storing records |
| 9 | **Personal data services** | Registered-user sync (future Phase 2 plan), personal backups (user-chosen file today ✅), personal memory if approved (D6) | Any organisational data. Guest and local-first data stay on the phone (ADR-11) |
| 10 | **Tenant-isolated Organization data services** | Documents, versions, chunks and embeddings, connectors and credentials, org conversations (per retention policy), org tasks, all under RLS (§ 8) | Personal data of any kind |
| 11 | **Organization web portal** | Admin UI over services 3–7 and 10: organization setup, invitations, seats, roles, subscription and invoices, usage, policies, knowledge sources, integrations, audit viewer, security settings; plus web-suited workspace tasks (§ 16) | Its own authorisation: it calls the same backend APIs and gets the same checks as the mobile app |
| 12 | **Usage metering, audit and security monitoring** | Usage events (tokens, documents, minutes) per subscription, seat and user, without content; per-organization audit log (§ 17); security signals (anomalous logins, mass export, spend spikes) and alerting | Storing prompts or answers in logs |

#### The five distinctions the design depends on

1. **Account identity ≠ organization membership.** An identity proves *who* someone is. Membership says *which organization* recognises them, with what status. An org identity can have its membership suspended while the identity still exists; a Personal identity has no membership at all.
2. **Subscription ownership ≠ an employee's permissions.** The organization owns and pays for the subscription. An employee's rights come from their **membership + seat + roles + policy**, never from "the company has Business Pro".
3. **Purchased entitlements ≠ organization policies.** Entitlements are the **ceiling** Bolo grants from the plan and contract. Policies are restrictions the organization applies **below** that ceiling. Policies can only narrow, never widen.
4. **Roles and permissions ≠ subscription plans.** A Knowledge Manager role means the same thing on every plan; a plan decides whether the features that role would use are available at all.
5. **The app showing a feature ≠ authorisation to use it.** The mobile app and the web portal may hide or show features from a server-provided capability list for the active context, but that is presentation. **The backend checks every request**, as with today's rule that the phone re-validates every AI proposal (✅ `checkAiTurn`, `runTool`, `ToolExecutor`).

#### Decision order for every Organization request (server-side)

```
 token valid & bound to tenant T? ─► membership(user, T) active? ─► subscription(T) active (not expired)?
   ─► feature ∈ effective entitlements(T)   (plan ∪ add-ons ∪ negotiated package, minus platform kill switches)
   ─► seat assigned, if the feature is seat-gated?
   ─► org policy(T) allows it for this user's roles/groups?   (narrowing only)
   ─► role permission for the action?   ─► resource ACL (documents, connectors) at access time?
   ─► usage allowance remaining (or overage permitted by contract)?
   ─► execute / propose   + audit event (org audit) + usage event
 any "no" ─► refuse with a typed reason (not_member, no_seat, not_entitled, policy_blocked, forbidden, limit_reached)
```

Personal requests use the same pattern with no membership, seat or org-policy steps: Personal token → Personal subscription entitlements → usage allowance → consent rules (cloud AI, locked-phone rule D4).

#### Entitlement model (💡)

| Concept | Defined by | Examples | Who can change it |
|---|---|---|---|
| Feature key | Bolo (catalogue) | `org.knowledge.ask`, `org.knowledge.upload`, `org.connectors.drive`, `personal.ai.chat`, `ai.tier.advanced` | Bolo product team, versioned |
| Package | Bolo | "Knowledge", "Connectors", "Advanced AI" | Bolo |
| Plan (versioned) | Bolo | Free, Plus, Pro; Business Starter, Business Pro, Enterprise (proposed names) | Bolo; customers stay on their plan version until renewal or migration |
| Negotiated Enterprise package | Bolo sales + contract, entered as data in the **same** system | Extra seats, custom allowance, a connector, an SLA flag | Bolo staff only, two-person approved and audited; **never** org admins |
| Usage limit | Plan or contract | Questions per seat per month, document pages, voice minutes, pooled organization allowance | Bolo (plan/contract); org admins may set **lower** internal caps (policy) |
| Organization policy | Org admin, within entitlements | Disable connectors for interns, block advanced models, 90-day retention | Org admins with the right role |
| Role | Org admin | Assign Knowledge Manager to HR lead | Org admins (Owner/Admin) |

- **The relation to today's `feature_registry.dart`** (✅): the registry says whether a capability is **built** (available, beta, planned) and is the only place that status lives (CLAUDE.md). Entitlement says whether **this account context may use** it.
- **What the app shows** = registry status (built) ∩ server-provided capabilities for the active context (entitled and permitted). Neither replaces the other, and neither is a security boundary on the device.

---

## 7. Personal versus Organization data boundaries

**Rule:** separate identities (🧭 C-1), separate stores, never mixed. A request is evaluated in exactly **one** data context: Personal, or one organization.

```
 ┌─ Personal context (one person) ─────────────────┐     ┌─ Organization context (one tenant) ─────────────┐
 │ Personal identity        📝 (Firebase Auth ✅)   │     │ Org identity + membership + seat     📝          │
 │ Application records  ✅ Drift (guest, local)     │     │ Org directory, roles, groups, policy 📝          │
 │                      🟡 Firestore (registered)   │     │ Org knowledge (docs, chunks)          📝          │
 │ Temporary context    ✅ memory only              │     │ Org conversations (tenant retention)  📝          │
 │ Personal memory      📝 local first (D6/F-8)     │     │ Connector credentials (KMS)           📝          │
 │ Conversation history ❌ (decision needed)        │     │ Org audit log (append-only)           📝          │
 │ Personal subscription 📝                         │     │ Org subscription, seats               📝          │
 └──────────────────────────────────────────────────┘     └──────────────────────────────────────────────────┘
   ✗ never merged · never co-retrieved · separate tokens · separate keys · separate on-device stores · no shared caches
```

Concrete rules (💡 design implementing 🧭 C-1, C-4):
- **Separate identities.** A person's Personal account and Organization account are different principals even when the email address is the same. There is **no automatic merge**, linking or context sharing, and no "sign in with your Personal account to your company".
- **Employers never see Personal data.** Org admins, the org audit log and org exports have no path to Personal conversations, memory, records or phone data. Personal device data (SMS, call log, notifications, screen text, contacts) is **never** available to the Organization context or uploaded to an organization.
- **Separate on-device storage in the one app.** The Organization context uses its own encrypted store per organization, never the Personal Drift tables (the existing `owner_scope` column doesn't replace this: it scopes rows, not keys or files). Removing org access deletes **only** that organization's local store on the device (selective wipe) and never touches Personal data.
- **Separate retrieval scopes.** The gateway's context builder takes exactly one scope. A test suite proves cross-scope retrieval returns nothing.
- **Guest data stays local** (ADR-11), and Personal stays local-first. None of this changes for Organization.
- **No training or fine-tuning** on customer or personal content without a designed, disclosed, contractually authorised process (🧭; F-13). Provider contracts must disable training on API data, and retention must be known (§ 18).

### 7.1 Safe account switching in one app (💡 design; C-4)

| Rule | Why |
|---|---|
| Exactly one **active context** at a time, always visible (name/colour badge on every screen, in notifications and on the lock-screen-safe UI) | The user always knows whose data they are using |
| Switching **clears in-memory conversation, open questions, proposals and caches** (extends today's `ownerChanged` / `accountChanged` ✅, which already clears everything when the account changes) and drops in-flight results for the previous context (today's `_ownerEpoch` pattern ✅) | No context bleeds across a switch |
| Each context keeps its **own tokens**; a token never authorises another context; signing out of one doesn't sign out the other | Session isolation |
| **Phone-access tools** (SMS, call log, notifications, screen control, location) exist **only** in the Personal context, and their permissions are requested only there. The Organization context never requests them | Employer can't reach personal phone data; supports security reviews |
| **Voice and wake word** route to one context only (proposed: Personal by default; Organization only after an explicit switch on an unlocked phone; F-20) | A spoken question never lands in the wrong context |
| **Locked phone**: no Organization content is shown or spoken while locked (extends D4 and the existing lock-screen rules) | Shoulder-surfing, shared devices |
| **Notifications** carry their context; org notifications show no content on the lock screen unless the org policy allows it | Privacy |
| **Organization offboarding on the device**: the next request fails (server), the app removes the org context and its local store, and the Personal context is untouched | C-2 requirement |

---

## 8. Multi-tenant architecture (📝)

**Can Firebase alone carry it?** Partly, and not safely enough on its own.
- Firestore rules work per document. Expressing org roles, department ACLs and document-level permissions on retrieved chunks there is fragile.
- Audit and analytics queries are awkward.
- Vector search over tenant documents with mandatory ACL filters wants a database that enforces it.

**Recommendation:** keep Firebase for Personal. Build Business on a **relational core with row-level security**.

| Layer | Recommendation | Why |
|---|---|---|
| Identity | Google Cloud **Identity Platform** (the upgrade path of Firebase Auth, with multi-tenancy and SAML/OIDC), or a dedicated B2B identity vendor [F-9] | SSO without building it; one Google org |
| Core data | Cloud SQL / AlloyDB **PostgreSQL**; every row has `tenant_id`; **row-level security** policies keyed by a per-request tenant setting; no query path without it | Isolation enforced by the database, not only app code |
| Vectors | `pgvector` in the same database (MVP) → dedicated vector store if scale demands | ACL filters in the same transaction as the tenant check |
| Documents | Cloud Storage bucket per tenant (or prefix + IAM conditions); CMEK option later | Clear deletion and export boundary |
| Async | Pub/Sub + Cloud Run jobs for ingestion and re-indexing | Ingestion off the request path |
| Secrets | Secret Manager (platform keys) + Cloud KMS envelope encryption for connector tokens | Least privilege |
| Audit | Append-only audit table + export to tenant-accessible storage; tamper evidence (hash chain) later | Investigations |

**Core entities:** `tenant`, `tenant_settings`, `tenant_ai_policy`, `user` (org principal), `membership` (user↔tenant, status), `role`, `role_assignment`, `group` (department/team), `group_member`, `invitation`, `knowledge_source`, `document`, `document_version`, `document_acl` (group/role/user), `chunk` (tenant_id, document_version_id, acl_hash, embedding), `connector`, `connector_credential` (encrypted), `conversation` (tenant, user, retention_class), `message`, `tool_definition`, `tool_policy` (tenant/role allow), `approval_request`, `usage_ledger`, `subscription`, `audit_event`.

### Row-level security in detail (💡 design; nothing built)

RLS is only as strong as the way connections, roles and background work use it. These rules are part of the design, not options.

**1. Tenant context is transaction-scoped, never session-scoped**
- Every request runs inside a transaction that first sets the tenant and principal with transaction-local settings: `SET LOCAL app.tenant_id = …`, `SET LOCAL app.user_id = …`, or `set_config(…, true)`.
- They vanish at commit or rollback, so a pooled connection can't carry one tenant's context into another tenant's request.
- Session-level `SET` is forbidden in application code; a lint/test checks for it.
- **Connection pooling:** with a transaction-mode pooler (e.g. PgBouncer in transaction mode, or a managed equivalent), only transaction-scoped settings are safe. Session state, session-level prepared-statement assumptions and advisory locks across transactions are banned.
- **Fail closed:** policies compare against `current_setting('app.tenant_id', true)`. If it is missing or empty the comparison is false and **no rows match**. A missing context must never mean "all tenants".

**2. Database roles**

| Role | Can | Can't |
|---|---|---|
| `app_owner` (migrations only) | Own tables, run migrations | Be used by any running service |
| `app_rw` (API services) | DML on tenant tables **through RLS** | `BYPASSRLS`, DDL, `SUPERUSER`, table ownership |
| `app_ingest` (ingestion workers) | Write documents, chunks, embeddings **through RLS**, tenant set per job | Read conversations, audit, credentials |
| `app_readonly_audit` (support tooling) | Read audit metadata through RLS, per tenant, behind break-glass | Read document content or messages |
| `platform_admin` (rare, break-glass) | Cross-tenant maintenance via audited stored procedures only | Ad-hoc queries; used without a ticket and dual approval |

- No running service uses a role with `BYPASSRLS` or table ownership.
- Owners bypass RLS unless forced, so **`ALTER TABLE … FORCE ROW LEVEL SECURITY`** is set on every tenant table. That way even the owning role is subject to policy (migrations that must see all rows run through an explicit, reviewed procedure).
- `ENABLE` + `FORCE` + a default-deny policy are checked by a test that enumerates every table with a `tenant_id` column.

**3. Background jobs and administrative access**
- Jobs (ingestion, re-indexing, exports, deletion, usage roll-ups) **carry the tenant id in the job payload** and set it with `SET LOCAL` per transaction, exactly like requests. A job never processes two tenants in one transaction.
- Cross-tenant jobs (billing roll-ups, platform metrics) read **only aggregate, non-content tables** designed for that purpose, under a separate role.
- Bolo staff access to tenant content: none by default. Break-glass needs a ticket, time-limited credentials and dual approval. It is written to the tenant's audit log and visible to the tenant admin (§ 9).

**4. Isolation beyond the primary tables.** RLS doesn't cover everything; each of these needs its own control **and its own test**:

| Surface | Control | Test |
|---|---|---|
| Retrieval (vector search) | Tenant and ACL filters **inside** the SQL query, same transaction as the RLS context; never post-filtering of a global top-k | Canary documents in tenant A never retrieved for tenant B or for unauthorised users in A |
| Exports (tenant export, audit export) | Generated by a job under the tenant's context; written to the tenant's storage prefix; signed, expiring links | An export for A contains no B row ids or canaries |
| Logs and traces | No content in logs (Personal rule extended); tenant id as a field; log access by role; no prompts or answers in error reports | Log-shape test: no message text, document text or secrets |
| Backups and restores | Backups are platform-wide, so restores go to an isolated environment; restoring one tenant uses an audited per-tenant extraction, never a full overwrite | Restore drill shows tenant-scoped extraction without exposing others |
| Caches (answer, embedding, retrieval) | Cache keys include tenant id **and** an ACL fingerprint of the requester | Same question by users with different ACLs gets different cached results |
| Object storage | Per-tenant bucket or prefix with IAM conditions; no public objects | Cross-prefix access denied for service accounts of another tenant's job |
| Analytics and usage | Aggregated tables only; no content | Analytics schema contains no free text |

**5. Permission changes during ingestion and retrieval**
- Each chunk stores the **ACL version** of its document. An ACL change bumps the version and enqueues re-indexing.
- Until re-indexing finishes, retrieval checks the **current** ACL from the authoritative table at query time, not only the copy on the chunk. So a revoked permission takes effect immediately, even if the index is stale.
- A document being ingested is invisible until ingestion completes under the ACL current at **completion**. If the ACL changes mid-ingestion, the job re-checks before publishing.
- Deleted or superseded versions are excluded at query time immediately, and their chunks are purged asynchronously.
- Connector-sourced documents (Drive, SharePoint) mirror source permissions on sync. The sync interval is disclosed to admins, and **"remove access now"** triggers an immediate re-check for that user.

**6. Offboarding and active sessions**
- Deprovisioning (SCIM, IdP or admin) sets the membership to `suspended` in the same transaction that writes the audit event.
- **Every request re-reads membership status**, so a token still valid in time is refused once membership is suspended.
- Refresh tokens are revoked at the identity provider. Open streaming responses and in-flight jobs started by that user are cancelled.
- Target: no successful request after removal beyond one request in flight (to be measured; § 22 P5 acceptance).
- The person's conversations stay under the tenant's retention policy. Their personal (Bolo Personal) account is unaffected and never linked.

**7. Device checks don't replace authorisation.** App Check, Play Integrity and any MDM attestation only say a request probably comes from a genuine app on a non-tampered device; they say nothing about **who** may see **what**. Every request is still authenticated (identity token) and authorised (membership, role, ACL, RLS). Attestation is defence in depth against scripted abuse, never a substitute.

**Lifecycle:**
- **Invitation:** email invite or SSO just-in-time provisioning, or SCIM.
- **Offboarding:** see point 6 above. Conversations are retained per tenant policy.
- **Tenant deletion:** a scheduled hard delete after a contractual grace period, with an export offered first. Backups age out on a documented schedule; restores after deletion must not resurrect the tenant (a deletion register is checked by restore tooling).

**Isolation tiers** (📝, evaluate before promising [F-11]):

| Tier | What | When |
|---|---|---|
| Shared SaaS | RLS-isolated tenants in shared infrastructure | MVP and SMEs |
| Dedicated database | Own database instance, shared services | Larger customers, paid add-on |
| Dedicated project / region | Own GCP project, regional hosting | Enterprise contract |
| Customer-managed keys | CMEK on storage and database | Enterprise, if providers and services support it end to end |
| Private networking / self-hosted | VPC peering / on-prem | Only with a dedicated team; likely years out |

---

## 9. Identity and access management (📝)

| Need | Approach | Status |
|---|---|---|
| Personal sign-in | Firebase Auth (exists: anonymous + email/password); add Google sign-in | 🟡 |
| Two identity pools | Personal accounts and Organization identities are separate pools; no automatic merge or linking by email (🧭 C-1). An org may use password accounts it administers or its own SSO | ❌ (only Personal exists) |
| Membership | Separate from identity: invited → active → suspended → removed; every Organization request re-checks it | ❌ |
| Seats | Assigned per member by org admins within purchased seat counts (🧭 C-2); a seat is checked server-side for seat-gated features | ❌ |
| Account switching | One app, one active context, separate tokens and stores (§ 7.1) | ❌ (today: guest ↔ one registered account, context cleared on change ✅) |
| Org admin limits | Org admins manage members, seats, roles and policies; they **cannot** grant unpurchased features, bypass security controls or read Personal data (🧭 C-3) | ❌ |
| Org SSO | OIDC and SAML via Identity Platform or a vendor; per-tenant IdP config | ❌ |
| MFA | Delegated to the IdP for SSO tenants; TOTP for password tenants | ❌ |
| Provisioning | SCIM 2.0 endpoint (users, groups); JIT as fallback | ❌ |
| Authorisation | **RBAC** for product actions (Owner, Admin, Billing Admin, Knowledge Manager, Member, Auditor); **ABAC** for documents (department, classification, region, employment type) evaluated at retrieval time | ❌ |
| Sessions | Short-lived tokens; server-side revocation list; revocation within minutes on offboarding | ❌ |
| Device posture | App Check / Play Integrity; optional MDM requirement per tenant. **Defence in depth only: never a substitute for authentication and authorisation** (§ 8 point 7) | ❌ (`ENFORCE_APP_CHECK = false`) |
| Admin separation | Bolo staff have no default access to tenant content; break-glass access is logged and customer-visible | ❌ |

**Rule carried over from Personal:**
- Authorisation is decided by app and server code, **never by the model**.
- The model only sees what the caller may see, and only proposes.

---

## 10. Enterprise knowledge architecture (📝)

```
 source (upload / Drive / SharePoint / web) ─► ingestion job: fetch → virus scan → parse (PDF/DOCX/HTML, Bangla OCR)
   ─► normalise (language detect, Bangla Unicode normalisation) ─► chunk (structure-aware) ─► embed
   ─► store chunk {tenant_id, document_version_id, acl, classification, language, effective dates}
 query ─► authZ (user, groups, attributes) ─► retrieval WITH mandatory filters (tenant_id AND acl ⊆ user)
   ─► rerank ─► prompt: system policy + question + retrieved chunks as **quoted data**
   ─► answer with citations ─► citation check (each claim cites a retrieved chunk) ─► "not found in approved sources" if unsupported
```

Requirements:

| Requirement | Design |
|---|---|
| Citations | Every answer lists document title, version, section or page; tapping one opens the source the user is allowed to see |
| Permission-aware retrieval | ACL filters applied **in the database query**, never filtered after generation |
| Version awareness | Only the current approved version is retrieved by default; superseded versions on request, labelled |
| Injection defence | Retrieved text is delimited and labelled as data. Instructions inside documents are never followed. Retrieved content can't trigger a tool call without the user's explicit request and confirmation. Ingestion flags suspicious instruction-like text for admins |
| Uncertainty | "I couldn't find this in your organisation's approved documents" rather than a general-knowledge guess, unless the tenant policy allows general answers, and then labelled as such |
| Language | Bangla and English documents and queries; cross-language retrieval measured (embedding choice is an evaluation item) |
| Deletion | Deleting a document removes its chunks and embeddings; re-index on ACL change |

**Testing:** a cross-tenant and cross-ACL leakage suite (synthetic tenants with secret canary strings; any canary in an answer fails the build); an injection corpus; citation-faithfulness scoring.

---

## 11. Conversational AI architecture

| Element | Status | Plan |
|---|---|---|
| On-device understanding: router (~50 tools), record parser, follow-ups, corrections | ✅ | Remains the free, offline, fast path for Personal (bn/en) |
| Context: 12 turns, 5-min idle, owner isolation, private turns excluded | ✅ | Business: server-side conversation state with tenant retention |
| Period answers and records follow-ups | ❌ (wrong-period bug G1) | docs/20 Phases 2–3 (D1: 🧭 founder-approved scope, **not yet authorised for implementation**) |
| Pending-question interruption, title corrections, reset | ❌ | docs/20 Phase 3 |
| General conversation | ❌ | Through the gateway (§ 6) after the provider decision |
| Message classification: chat / knowledge / records question / action | 🟡 (router + parser order) | 📝 An explicit classifier step before the record parser when AI is available (docs/20 G10) |
| Long-form vs short answers | ❌ | Response mode by channel (voice ≤ ~400 chars spoken, text longer) |
| Clarification | 🟡 (slots, debt direction) | docs/20 Phase 4 choice chips; model `clarify` turns |

**Scaling languages:** today's regex router can't scale to many languages or open-domain requests. The long-term pattern is a model-based understanding step that emits **structured proposals**, validated by deterministic code. Deterministic rules stay where they are reliable (money, dates, debts, safety). The existing held-out sets become the regression guard for that transition.

**Personality** (📝): one model family with a **policy layer**.
- Product profile: Personal is warm and conversational; Business is concise and professional.
- Tenant tone settings, within limits.
- Fixed invariants: always discloses being an AI; never claims unexecuted actions (the existing claim filter, reworked per docs/20 § 20.6); states uncertainty; refuses impersonation.

---

## 12. Personal memory architecture

Kept separate from records, temporary context and enterprise knowledge (docs/20 § 20.7).

| Store | Status | Notes |
|---|---|---|
| Contact aliases, name, city, online-answers consent | ✅ | Phone only, user-deletable |
| Reply-help memory (docs/17) | ✅ | Encrypted (Keystore AES-GCM) |
| Explicit "remember that…" memory | ❌ Deferred (docs/20 D6) | Needs a schema decision [F-8] |
| Saved conversation history | ❌ | Needs a retention and encryption decision |
| Inferred memory | ❌, **never by default** | Explicit only |

Controls when built: view, edit, delete, clear all, memory off. Memory is sent to a cloud model only with a separate consent. Business has **no personal memory**; it has tenant knowledge and per-user preferences under the tenant's policy.

---

## 13. Tool and agent architecture

**Existing (✅):**
- `toolRegistry` with typed argument schemas, risk levels, `needsUnlock` and confirmation rules.
- `aiProposableTools` allow-list; private phone tools excluded.
- Validation in `checkAiTurn`, `runTool` and `ToolExecutor`.
- `CommandSaver(userConfirmed: true)` for records; money always confirmed.

**Proposed unified tool contract** (📝), shared by phone, gateway and Business action service:

| Field | Meaning |
|---|---|
| `id`, `version` | Stable identity; breaking changes bump the version |
| `surface` | `device` (runs on phone) · `server` · `connector:<system>` |
| `input_schema` / `result_schema` | JSON Schema, strict (no extra keys), lengths and enums |
| `scopes` | OAuth or connector scopes and internal permissions required |
| `risk` | `read` · `write_self` · `write_shared` · `external_comm` · `financial` · `destructive` |
| `confirmation` | none · user tap · user tap + unlock · **approver** (another role) |
| `policy` | Which products, plans, tenants and roles may use it (admin-controllable) |
| `idempotency` | Key derived from the proposal; duplicate execution refused (as the existing duplicate guard) |
| `errors` | Typed: invalid, unauthorised, needs_confirmation, conflict, upstream_failed, rate_limited |
| `audit` | What is logged (Business: always actor, tool, target ids, decision; content per policy) |

**Rules:**
- **The model proposes; code executes.** No model output writes to a database or calls an external system directly.
- External communication, financial transactions, destructive operations and sensitive business changes always need human confirmation. In Business they may also need an **approver** (e.g. a manager for a bulk message), via an `approval_request` with escalation and expiry.
- **Agent loops** (the model reads tool results and plans further steps):
  - **read-only steps first** (search, retrieve, summarise);
  - any write ends the loop as a proposal;
  - a step and cost budget per run;
  - tool results are treated as untrusted data, as retrieved documents are.
- **Admins can disable tools** per tenant, role or group. Disabled tools are not offered to the model at all.

---

## 14. Voice architecture

| Element | Status | Notes |
|---|---|---|
| Android `SpeechRecognizer`, one locale per session | ✅ | Mixed speech limited (docs/14 § 14.2); accuracy **unmeasured** |
| TTS (device voices) | ✅ | Bangla voice availability varies by phone |
| Wake word (Vosk), lock-screen privacy | ✅ | |
| PC speech (Faster-Whisper, Bangla fine-tune) for keyboard and reply help | ✅ | User's own PC only |
| Cloud streaming speech-to-text and text-to-speech | ❌ | 📝 Evaluate Bangla word error rate, latency and cost per minute before use |
| Real-time full-duplex voice (interruption, voice activity detection) | ❌ | Not claimable today; needs a streaming transport, a streaming model and a latency budget |
| Enterprise voice | ❌ | Same authorisation as text; confidential answers never spoken on a locked device; per-tenant "speak answers" policy |

**Recommendation:**
- Measure first (docs/08 plan; consented recordings [F-14]).
- Real-time voice is a Phase 8 capability, not a near-term promise.
- Battery, network recovery and headset handling are part of the device test plan.

---

## 15. Integrations strategy

Ranked by expected value for the first segments (hypotheses):

| Integration | Need | Complexity | Permission model | Security notes | Commercial or licensing | Value |
|---|---|---|---|---|---|---|
| File upload (PDF/DOCX) | Knowledge MVP | Low–medium | Tenant admin / knowledge manager | Malware scan, size limits | None | **Highest (MVP)** |
| Google Drive / Workspace | Docs, Calendar, Gmail for Workspace orgs | Medium–high | OAuth, admin-consented scopes | Restricted scopes need Google verification and possibly a security assessment | Google API terms | High |
| Microsoft 365 (SharePoint, OneDrive, Outlook, Teams) | Same for M365 orgs | High | Entra app, admin consent, Graph scopes | Permission mirroring is hard | Microsoft terms; competes with Copilot | High for larger orgs |
| WhatsApp Business Platform | Bangladesh-specific communication | High | Business verification, templates | Messaging policies; no unsolicited sends | Meta pricing and policy | High in BD, but policy-heavy |
| Slack / Teams bot | Ask Bolo in chat | Medium | App install, channel scopes | Channel content is untrusted data | Platform terms | Medium |
| Calendar / email (personal) | Personal Plus/Pro | Medium | User OAuth | Restricted scopes (Gmail) need verification | Google terms | Medium |
| Project management (Jira, Asana, ClickUp) | Task creation, status | Medium | OAuth per user | Write actions need approval | Vendor terms | Medium |
| CRM / ERP / HR systems | Reports, records | High, often custom | Service accounts, scoped | Sensitive data; local ERPs vary | Varies | Later, per customer |
| Internal APIs | Customer-specific | Medium per customer | Customer-defined | Strong isolation needed | Contract | Via SDK (below) |

**Integration SDK** (📝, later): a connector interface (auth, list, fetch, ACL mapping, actions declared in the tool contract) and an API for tenants to register internal tools. Each connector is reviewed, scoped and versioned. Nothing connects to a real customer account during planning.

---

## 16. Mobile and web application strategy

**Confirmed direction (🧭 C-4):** one mobile application for Personal and Organization users, with separate account contexts, plus a dedicated organization web portal. **No separate Business mobile app by default.** This supersedes this document's earlier recommendation (a separate Business client, web-first) and the earlier "Business web-first" direction.

| Surface | Plan | Status |
|---|---|---|
| Bolo mobile app: Personal context | Keep and harden; Play Store listing | ✅ app (Android); ❌ Play listing |
| Bolo mobile app: Organization context | Same app; sign in to an Organization account; features from the active context's entitlements; no phone-access tools; separate encrypted store (§ 7.1) | ❌ 💡 |
| iOS | Needed for professionals, organizations and international users; phone-access features don't map to iOS | ❌ [F-3] |
| Organization web portal | Administration and web-suited workspace tasks (below) | ❌ 💡 |
| Framework for the portal | Option A: Flutter web (reuses skills; heavier for admin data UIs). Option B: a mainstream web framework (better for admin tables and accessibility; new skills) | [F-15] |

**Where each Organization capability is best delivered** (💡 evaluation; the mobile app doesn't have to contain every advanced administration feature):

| Capability | Mobile (Organization context) | Web portal | Reasoning |
|---|---|---|---|
| Ask company knowledge, with citations | ✅ primary | ✅ | Field and branch staff are on phones; office staff on PCs |
| Bangla voice questions | ✅ primary | Optional | Voice is Bolo's differentiator on phones |
| Draft emails, reports, summaries | ✅ short | ✅ long documents | Long editing is easier on a PC |
| Org tasks and reminders | ✅ | ✅ | Both |
| Upload and manage knowledge sources, versions, ACLs | View only | ✅ primary | Bulk files, permissions matrices |
| Invitations, seats, roles, groups | Minimal (e.g. accept an invitation) | ✅ only | Admin work; sensitive |
| Subscription, invoices, plan changes | ❌ | ✅ only | Billing belongs to the organization, not the device |
| Usage dashboards, spend caps | Own usage only | ✅ | Admin |
| Policies (tools, models, retention) | ❌ | ✅ only | Admin |
| Integrations and connector setup (OAuth admin consent) | ❌ | ✅ only | Admin consent flows are web-based |
| Audit log viewer, exports, security settings | ❌ | ✅ only | Auditor and Admin roles |

**Known tension in C-4, recorded rather than reopened:** the one Android app declares SMS, call-log, notification-listener and Accessibility capabilities for the Personal context (v1.4). Some organizations' security reviews or device-management (MDM) policies may object to an app that **declares** these even if the Organization context never uses them. Mitigations to evaluate (unresolved technical decisions F-21, F-22):
- **(a)** the Organization context never requests these permissions, and the security documentation shows that;
- **(b)** support Android **Work Profile** installs, where the same app runs as a separate, OS-isolated instance managed by the organization;
- **(c)** a store build variant of the same app without restricted permissions, if Play policy or customers require it (also relevant to docs/11 #21);
- **(d)** the web portal as the fallback for organizations whose policy blocks the app.

**Design system** (📝): one Bolo brand. The Personal context keeps the robot face and warmer tone. The Organization context uses a restrained professional variant (no character face, organization name and colour badge, dense tables and clear citations in the portal).

---

## 17. Security and privacy architecture

**Existing strengths (✅):**
- Local-first guest data.
- Fail-closed unlock checks.
- Confirmation before writes.
- No user text in logs.
- Hashed uids in server logs.
- Secrets only server-side.
- Encrypted reply-help memory.
- Sensitive-text filters (OTP/PIN/card).
- Web and online-answers consent.
- Backup encryption (optional password).

**Required for Organization and paid Personal plans (📝):**

| Area | Design |
|---|---|
| Environments | `bolo-prod` separate from `bolo-bd` (ADR-12), **before any paid tier** [F-2]; staging project for Business |
| Encryption | TLS everywhere; Google default encryption at rest; KMS envelope encryption for connector tokens; CMEK as an enterprise option |
| Tenant isolation | RLS + mandatory tenant context + leakage test suite in CI |
| Least privilege | Per-service accounts; no human production access by default; break-glass logged |
| Audit | Append-only events (auth, admin changes, document access, tool proposals and approvals, exports); tenant-visible |
| Retention and deletion | Per-tenant retention classes for conversations; documented deletion SLAs; backup expiry |
| Backup and recovery | Point-in-time recovery for the database; documented RPO/RTO; restore drills |
| Incident response | Runbook, severity levels, customer notification process, contact; log retention for investigations |
| Abuse and rate limiting | Per-user, per-tenant and global ceilings; App Check; anomaly alerts on spend |
| AI safety | Allow-listed tools, schema validation, claim filter, injection defence, citation checks, refusal handling |
| Vendor management | Provider DPAs; no-training terms; known retention and regions |
| Identity separation | Personal and Organization identities, tokens, stores and caches separate; no automatic merging or context sharing (🧭 C-1); same email ≠ same principal |
| Employer access | Org admins, org audit and org exports have **no** path to Personal conversations, memory, records or phone data |
| Server-side entitlements | Subscription status, plan, seats and entitlements verified on the server for every request; store receipts and invoices validated server-side; nothing granted by the client |
| Server-side authorisation | Every sensitive Organization operation (document access, admin changes, exports, connector actions, seat changes) authorised on the server per § 6.1's decision order |
| Org admin limits | Org admins can narrow (policy) but never widen entitlements or disable platform security controls (🧭 C-3); negotiated packages only through Bolo's audited process |
| Offboarding and sessions | Membership removal or seat reclaim takes effect on the next request; refresh tokens revoked; in-flight streams cancelled; the device's org store wiped on next contact (§ 8 point 6, § 7.1); Personal account untouched (🧭 C-2) |
| Account switching | One active context; switching clears context; separate tokens (§ 7.1) |
| Org audit | Per-organization, append-only audit of identity, membership, seat, role, policy, document, export, connector and AI-tool events; visible to that organization's Auditor/Admin roles only |
| Tenant isolation surfaces | Retrieval, documents, integrations and connectors, background jobs, exports, logs, backups and caches each have a control and a test (§ 8 point 4) |
| Retrieval-time permissions | ACLs and membership checked **at retrieval time**, not only at upload (§ 8 point 5) |
| Programme | Security policies → external penetration test → SOC 2 Type I → Type II, or ISO/IEC 27001, **when customer demand justifies the cost** [F-12] |

**Personal-specific:** "cloud AI never receives personal context while the phone is locked" (docs/20 D4) applies to every future Personal AI feature, including memory and documents.

---

## 18. AI provider and model strategy

**Principles:**
- Provider-independent gateway.
- Evaluation before selection (docs/20 § 20.8 harness; paid runs need approval, D7).
- Contracts must exclude training on customer data and state retention.
- No single-provider lock-in for Business.

**Model tiers and routing** (📝):

| Task class | Tier | Examples |
|---|---|---|
| Classification, extraction, short replies, record parsing | Economy (small, fast) | "Make that more professional" on a short text; intent detection |
| General conversation, drafting, summaries of short docs | Standard | Emails, explanations |
| Long-document analysis, multi-step reasoning, reports | Advanced | "Explain this report"; weekly department report |
| Speech-to-text and text-to-speech | Specialised speech models | Bangla speech |
| Embeddings / reranking | Specialised retrieval models | Knowledge base |

**Routing inputs:**
- Task class (from a classifier or explicit feature).
- Input size.
- Plan or tenant policy (allowed models, max tier).
- Remaining budget.
- Latency target.

The default is the **cheapest tier that passes the quality bar for that task class**, measured on held-out sets. Escalation happens on measured failure, never "send everything to the best model".

**Reference list prices** (one provider, retrieved 2026-12-09 from Anthropic's model table cached 2026-11-03; per million tokens, input/output). Other providers must be priced the same way before any decision:

| Model | Input | Output | Note |
|---|---|---|---|
| Claude Haiku 5.5 | $0.10 | $0.50 | Prompts ≤ 100K tokens ($0.50 / $2.50 beyond) |
| Claude Sonnet 5.5 | $2.00 | $10.00 | Cache reads $0.10 |
| Claude Opus 5.5 | $4.00 | $20.00 | Cache reads $0.20 |
| Claude Fable 5.2 | $8.00 | $40.00 | Highest tier |

The Batch API is 50 % cheaper for asynchronous work (e.g. ingestion summaries, nightly reports). Prompt caching cuts the repeated system and tool prefix. `functions/src/parse/ai.ts` currently names `claude-haiku-5-5` for record parsing, which is not deployed. No provider is selected; the evaluation decides [F-16].

---

## 19. Commercial and pricing model

**No prices are proposed here as facts.** Plan names below are **proposed categories, not approved names or prices**. Pricing stays subject to customer discovery, cost measurement (§ 21) and willingness-to-pay validation.

**Control model (🧭 C-3):**
- Bolo defines the standard plans, feature packages, usage limits and pricing structures.
- Enterprise customers may negotiate custom features, seat quantities, usage allowances, service levels and commercial terms, entered into the **same** entitlement system (§ 6.1).

### 19.1 Bolo Personal (💡 hypotheses)

| Plan (proposed) | Shape (hypothesis) |
|---|---|
| **Free** | A useful core on-device assistant + a small cloud-AI allowance; the feature boundary isn't committed (§ 2) |
| **Plus** | A larger AI allowance and standard models; document help; memory extras when memory is approved |
| **Pro** | The largest allowances, stronger models on demand, longer documents, later integrations and automation |

- Owned and paid by the individual; never paid by or visible to an organization (🧭 C-2).
- A person with both accounts has two independent subscriptions.

**Pricing method:**
1. Measure the full cost per active user (§ 21 measurement list).
2. Run willingness-to-pay interviews and price tests.
3. Set prices so that **gross margin ≥ target** after store or payment fees and p90 cost.
4. Allowances enforce the ceiling.

Local-currency pricing is likely necessary in Bangladesh [F-7].

### 19.2 Bolo Organization (💡 hypotheses; organization-funded, 🧭 C-2)

| Plan (proposed) | Shape (hypothesis) | For |
|---|---|---|
| **Business Starter** | Per seat, pooled monthly AI allowance, upload-only knowledge, basic roles, email support | Small organizations (B1) |
| **Business Pro** | Per seat + SSO, connectors (Drive/M365), policies, audit export, larger allowances | Larger SMEs, NGOs, professional services |
| **Enterprise** | Negotiated package: seats, allowances, custom connectors, SLA, security review support, data-location options after feasibility (§ 8 tiers) | Later, only once § 17's programme exists |
| *Design-partner pilot* (a commercial arrangement, not a plan) | 60–90 days, paid, capped seats and usage, success criteria agreed up front (🧭 paid design partners) | 2–3 design partners |

### 19.3 How organization-paid seats work (💡 design)

| Event | What happens | Enforced by |
|---|---|---|
| **Purchase** | A Billing Admin (web portal) buys a plan with N seats (or Bolo sales creates an Enterprise contract). The organization owns the subscription | Subscription + seat services; payment verified server-side |
| **Invite** | Admin invites by email or SSO group. The invitee creates or uses an **Organization** identity; a Personal account with the same email is **not** linked | Membership service |
| **Assign a seat** | Admin assigns a seat to an active member; seat-gated features become available on that member's next request | Seat ledger; entitlement check |
| **Reclaim a seat** | Admin unassigns. Seat-gated access ends on the next request; the member's org data stays under org retention; the seat returns to the pool | Seat ledger; audit |
| **Offboard** | Membership removed or suspended (web portal, SCIM or IdP): org access revoked, sessions revoked, seat returned, device org store wiped on next contact. **The person's Personal account and its data and subscription are unaffected** | Membership + identity services (§ 8 point 6) |
| **Seat limit reached** | New assignments are refused with "no seats available"; admins can buy more (pro-rated) or reclaim | Seat service |
| **Renewal** | Auto-renews per contract or plan; plan version changes apply at renewal | Subscription service |
| **Expiry / non-payment** | A defined grace period (read-only access), then Organization features suspended; org data retained for the contractual retention period, exportable by admins, then deleted per policy | Subscription + retention services |
| **Upgrade** | Immediate; pro-rated; new entitlements apply on the next request | Subscription + entitlement |
| **Downgrade** | At period end; features outside the new plan become unavailable; data created with them is kept (read-only or exportable) rather than deleted; seat count can't drop below assigned seats without reclaiming first | Subscription + entitlement |
| **Usage limits and overages** | Pooled organization allowance with per-seat soft limits; at 80 % / 100 %, admins are notified. Behaviour at 100 % is a plan or contract setting: hard stop, throttle to an economy model, or billed overage with an admin-set spend cap | Metering + entitlement; org policy can set **lower** caps |

**Billing basis:** seat price with an included pooled usage allowance, optional paid top-ups, and admin spend caps (💡). Pure usage pricing scares buyers; pure seat pricing risks margin.

**Sales motion:**
- Founder-led sales to the first 5–10 customers.
- 4–12 week cycles for SMEs and NGOs; months for large enterprises.
- Onboarding by Bolo staff (upload documents, set roles).
- Customer success: monthly usage reviews.

**No payment processing, subscriptions or billing are built until separately approved (💳).**

---

---

## 20. Competitive analysis

Public list prices as found on 2026-12-09 (verify before use; promotions and regions vary):

| Product | Public price signal | Strengths | Adoption friction | What Bolo can and can't do |
|---|---|---|---|---|
| Microsoft 365 Copilot | Copilot Business $21/user/month annual (promo $18 reported; < 300 users); enterprise Copilot about $30/user/month | Deep in Word/Excel/Outlook/Teams; tenant data via Microsoft Graph; enterprise trust | Needs an M365 estate; cost per seat; data-readiness work | Can't match Office integration; can be cheaper, Bangla-first and usable without M365 |
| Google Workspace with Gemini | Gemini included in Workspace Business plans (Business Standard $14/user/month annual, US list) | AI bundled at no add-on cost; Drive and Gmail context | Needs Workspace; Bangla quality not verified by us | Hard to compete on price for Workspace orgs; possible as a Bangla knowledge/voice layer on Drive |
| ChatGPT Business / Enterprise | Business $20/user/month annual, $25 monthly (2-seat minimum); Enterprise quote-based (third-party reports about $60, unconfirmed) | Strongest brand; broad capability; connectors | General-purpose; admin depth varies by tier; price in USD | Can't out-feature; can differentiate on local language, voice, local support, price, local payment |
| Claude (Team / Enterprise) | Not researched in this pass; verify | Strong writing and analysis; long context | Similar to ChatGPT | Same as above |
| Local or regional AI startups | Unknown; needs research [F-1] | Local relationships | Varies | Direct competitors for B1–B3; research needed |

**Where Bolo is realistic:**
- Bangla-first conversation and voice on low-cost Android phones.
- Mixed-language document Q&A.
- Mobile-first and field workforces.
- Organisations without a Copilot or Gemini estate.
- Local-currency billing and local support.
- A privacy posture people can understand.

**Where it isn't, now:** large enterprises with M365/Workspace, any buyer requiring certifications, global English-only markets. **No claim of outperforming established products** is made or should be made without published evaluations.

**Why a company would adopt an additional platform:** a measurable workflow win the incumbent doesn't deliver (Bangla answers from their own SOPs, voice for field staff), at a price below a Copilot seat, with an easy pilot. Discovery (F-1) must confirm this.

---

## 21. Infrastructure and operating-cost model

**What this section is:** a **model-provider-only estimate**, i.e. only what one AI provider would charge for tokens, at list prices, under assumed token counts.
- It is **not** a total cost of service, **not** a measured figure and **not** a basis for subscription prices.
- The total cost per user is higher by every item in the measurement list below, and none of those have been measured.

All figures are **assumptions for planning**, using the § 18 list prices. Formula per turn: `input_tokens × input_price + output_tokens × output_price`. Caching and batch discounts are ignored (conservative). The input token counts are guesses that already have to include system prompt, tool definitions and conversation context. They are the first thing to measure.

| Scenario | Assumptions | Cost per turn |
|---|---|---|
| Personal chat, economy model | 2,000 in / 300 out, Haiku-class ($0.10/$0.50) | ≈ $0.00035 |
| Personal chat, standard model | 2,000 in / 300 out, Sonnet-class ($2/$10) | ≈ $0.007 |
| Business knowledge answer, standard | 8,000 in (retrieved chunks) / 500 out, Sonnet-class | ≈ $0.021 |
| Business knowledge answer, economy | 8,000 in / 500 out, Haiku-class | ≈ $0.00105 |

| Per-user month | Assumptions | AI cost |
|---|---|---|
| Free Personal, active | 10 cloud turns/day × 30, economy | ≈ $0.11 |
| Pro Personal, heavy | 50 turns/day × 30 = 1,500; 80 % economy / 20 % standard | ≈ $2.52 |
| Business seat, active, all standard | 20 questions/workday × 22 = 440, standard | ≈ $9.24 |
| Business seat, routed | Same, 60 % economy / 40 % standard | ≈ $4.00 |

**Measurement requirements before any price is set** (💡; each needs a real measurement or a written vendor quote, recorded with date and source):

| Cost component | What to measure | When it can be measured |
|---|---|---|
| Context and system-prompt tokens | Real input tokens per turn: system prompt, tool definitions, conversation turns, memory (if any); cache-hit rate | Gateway prototype on the fake/recorded harness (docs/20 Phase 5), then pilot |
| Output tokens | Real output length per task class and language (Bangla text tokenises differently from English) | Provider evaluation (D7, 💳) |
| Embeddings and document ingestion | Tokens per page, re-index frequency, cost per GB ingested | P6 design partner documents |
| OCR | Cost per page for scanned Bangla/English documents; error rate | P6, with partner samples |
| Speech | Speech-to-text and text-to-speech per audio minute; minutes per active user | Speech evaluation (docs/08, F-14) |
| Retrieval and reranking | Vector query cost, rerank model calls per question | P6 |
| Retries and failures | Retry rate, timeouts and fallbacks that bill twice | Gateway metering (P2) |
| Cloud infrastructure | Cloud Run, Cloud SQL (fixed monthly floor), storage, egress, Pub/Sub, KMS, Identity Platform per monthly active user and SSO, logging volume | Vendor quotes, then billing exports (💳 Blaze) |
| Monitoring and security | Monitoring/alerting, penetration tests, audits | Quotes |
| Support and customer success | Staff hours per customer and per 1,000 Personal users | Pilot operations |
| Payment and store fees | Store or payment-provider percentages, local rails | F-4, F-7 |

**Implications:**
- **Fixed costs dominate early.** A production Business stack has a monthly floor before the first customer; pilots must cover it.
- **Routing matters.** The routed Business seat costs less than half of the all-standard seat.
- **Free tier exposure** is bounded by allowances and the global ceiling (docs/20 § 20.9). The on-device assistant remains zero marginal cost.
- **Gross margin check:** `margin = (price − payment/store fee − AI cost(p90) − infra share − support share) / price`. Set prices only after the components above are measured in a pilot.
- **These estimates must not be turned into subscription prices.** They show the order of magnitude of one cost component.

---

## 22. Versioned implementation roadmap

### 22.0 What kind of statement each item is

| Kind | Items |
|---|---|
| 🧭 **Confirmed strategic direction** | C-1 separate identities; C-2 organization-funded subscriptions and seats; C-3 hybrid plan control via one central entitlement system; C-4 one mobile app + organization web portal; Personal v1.6 continues incrementally (D1 scope); Business discovery in parallel; validate the knowledge assistant through interviews and **paid** design partners; **≥ 2 signed design partners before major Business platform engineering**; production environment and data-migration safety **before paid subscriptions**; evaluate team, skills, costs and legal obligations **before major Enterprise work**; no unauthorised training on customer data; no enterprise infrastructure without separate approval |
| 💡 **Proposed architecture** | §§ 6–10, 13, 16–17 designs (platform services, entitlement model, RLS, account switching, retrieval) |
| 💡 **Future roadmap** | Phases P0–P10 below |
| ❓ **Unresolved technical decisions** | F-3, F-9, F-10, F-11, F-15, F-16, F-19–F-25 (§ 25) |
| 💳 **Needs separate approval** | Blaze/billing, paid providers, deploys, Remote Config changes, schema changes, production data access and migration, releases, payment integration, Play listing |

**Ordering by dependency:**
- The gateway (brief's Phase 4) must exist before general AI (brief's Phase 2).
- **Production environment and data-migration safety must exist before any paid subscription** (🧭).
- The central entitlement service comes before both Personal paid plans and Organization seats (one catalogue, C-3).
- Enterprise building waits for discovery evidence (🧭).

Business discovery runs **in parallel** with Personal v1.6, with no code (🧭).

**Status of every phase on 2026-12-09:** none is ▶️ authorised for implementation. The column below shows the decision status (labels in the header).

| # | Phase | Versions | Gate to start | Decision status |
|---|---|---|---|---|
| P0 | Protection: device validation, environment audit and production design, migration planning (P0.1–P0.6); backups, dry runs on copies, migration, production release (P0.7–P0.10) | v1.5.x patches; cutover release separate | Planning now (F-2, F-4) | 💡 Recommendation. P0.2–P0.6 may be planned and audited as documents; P0.4 live queries and P0.7–P0.11 are 💳 |
| P1 | Conversational reliability on the phone | v1.6.0 (docs/20) | docs/20 gates G0–G5 + per-phase go-ahead | 🧭 D1 scope approved with boundaries; **not ▶️** |
| P2 | Shared AI gateway (minimal) + tool contract | v1.7 backend | P0 done; provider evaluation (D7, deferred); Blaze and deploy approval | 💡; Blaze, deploy, paid provider 💳 |
| P3 | General-purpose Personal AI (registered users) | v1.7–v1.8 | P2 | 💡 (outside D1: no AI integration authorised) |
| P4 | Central entitlement service + Personal plans (Free/Plus/Pro): entitlements first, then billing | v1.9 | P0 production environment and migration safety (🧭); P3 usage data; Play listing; pricing and willingness-to-pay research [F-6, F-7] | 💡; billing 💳 |
| B0 | Organization discovery and paid design partners | No code | Founders schedule it [F-1] | 🧭 discovery in parallel and paid design partners approved; interviews not yet scheduled |
| P5 | Organization foundation: org identity and membership, seats, entitlement integration, roles and policies, Organization context in the mobile app, minimal web portal | Org 0.1 | ≥ 2 signed design partners **and** the team/skills/cost/legal evaluation done | 🧭 gates approved; building P5 is 💡 and its infrastructure is 💳 |
| P6 | Organization knowledge assistant (mobile Organization context + web portal) | Org 0.2 = paid pilot | P5 | 🧭 hypothesis approved as the first Organization product; building is 💡 / 💳 |
| P7 | Workflow automation and integrations | Org 0.3+ | P6 pilot success criteria met | 💡 |
| P8 | Voice, multilingual expansion, advanced agents | Personal 2.x, Org 0.4+ | Speech evaluation; P2 | 💡 |
| P9 | Security hardening, deployment options, operations | Continuous; audit before Enterprise tier | Customer demand [F-11, F-12] | 💡 |
| P10 | Commercial launch, sales, international expansion | — | Pilot references; unit economics positive | 💡 |

**Phase details** (complexity: S = weeks, M = 1–3 months, L = 3–6 months, XL = 6+ months, for the current two-person team):

**P0: Protection** (💡 recommendation, F-2)
- **Objective:** a trustworthy base: device-validated, a separate production environment, store distribution. **Customer:** existing users.
- **Problems:** unknown device quality; released builds using the development project `bolo-bd`; sideload-only distribution.

**Overriding rule:** **existing users' records and authentication ownership are preserved.**
- Every registered user keeps their account (same uid wherever possible), signs in with the same credentials, and sees every record they had.
- Guest data stays on the phone and is never uploaded by this work (ADR-11).
- No step deletes or rewrites user data in `bolo-bd` without an approved migration plan (CLAUDE.md).

**Facts relevant to the plan** (verified in the repository 2026-12-09):
- **Firestore:** registered users' `users/{uid}` with `reminders`, `tasks`, `expenses` and `ledger` subcollections, plus server-only `usage/{uid}`.
- **Local only, for registered users too:** notes, incomes, ledger payments, budgets and savings, so they don't move.
- **Storage:** not used (`firebase_storage` isn't a dependency), so there is no Storage migration today.
- **Auth:** anonymous + email/password (anonymous accounts can be linked to email).
- **Remote Config (build 10) lives in `bolo-bd`,** and every installed APK reads its update prompt from there.
- **The legacy guest migration** reads old data under the **old anonymous uid in `bolo-bd`** (F13).
- So `bolo-bd` must keep serving old builds for a transition period. **Build 10 stays untouched** unless separately approved.

P0 is split into steps with separate approval states:

| Step | What | Status |
|---|---|---|
| P0.1 Device validation | docs/20 Phase 0 on physical phones (released v1.5.0) | 💡; docs/20 D2 (who, which phones) open |
| P0.2 Repository and environment audit | Document every place the app, functions, rules, Remote Config and release scripts name `bolo-bd`; list secrets/config needed per environment (names only, never values) | 💡 Documentation work; may be planned and audited (founder review). Doc-only, no live-project access |
| P0.3 Production architecture design | `bolo-prod` layout: projects (dev, staging, prod), region, rules, App Check, Remote Config per environment, release pipeline, access roles, budgets and alerts | 💡 Design document; may be planned |
| P0.4 Registered-user data inventory | Counts and shapes (not content) of `users/*` and subcollections; how many registered vs anonymous accounts; how many anonymous uids still hold un-migrated legacy guest data | 💡 Plan may be written now. **Running queries against live `bolo-bd` touches real user data: separate explicit go-ahead** |
| P0.5 Authentication migration assessment | Whether Firebase Auth users can move to `bolo-prod` **keeping uids and password hashes** (export/import with the project's hash parameters), how anonymous accounts are handled, what users see (no re-registration), what fails if they don't move | 💡 Assessment document; no export performed |
| P0.6 Firestore (and, if ever used, Storage) migration plan | Copy strategy (export/import or scripted copy), idempotency, field-level verification, `updated_at` and tombstone preservation, rollback, a **cutover rule for old builds still writing to `bolo-bd`** (dual-read window, forced update), legacy guest migration path | 💡 Plan document |
| P0.7 Backup and restore verification | A verified backup of `bolo-bd` Firestore and Auth export before anything moves, plus a successful **restore into a non-production project** | 💳 Needs explicit approval: export/backup may need Blaze and touches real data |
| P0.8 Migration dry runs | Run the full migration against **synthetic data** (emulator), then against a **restored copy** in a scratch project; verify counts, checksums and sign-in for test accounts | Emulator dry run: 💡 (no live data). Restored-copy dry run: 💳 |
| P0.9 Actual production migration | Copy Auth + Firestore to `bolo-prod`, verify, open the cutover window | 💳 **Separate explicit approval** (migration, billing) |
| P0.10 Production release | A build pointing at `bolo-prod`, distributed (GitHub and/or Play internal track), Remote Config update in the right project | 💳 **Separate explicit approval** (release, Remote Config) |
| P0.11 Play distribution | Play Console listing, restricted-permission declarations or a reduced Play build | 💡 F-4; listing creation 💳 (fee, publication) |

- **Architecture and infrastructure:** dev, staging and prod Firebase projects; config split per environment.
- **Database:** no schema change. Data is copied with an identical structure.
- **Security:** ends dev/prod mixing; production access roles limited.
- **Complexity:** M–L.
- **Dependencies:** founders' phones, release key, Blaze for production (💳), counsel if the privacy notice changes.

**Testing:**
- docs/15 and docs/19 on phones.
- Migration on emulator with synthetic users (anonymous, linked, email-only; records with tombstones).
- Sign-in continuity tests.
- Old-build and new-build coexistence test.

**Acceptance:**
- Every Phase 0 device check passes.
- In dry runs: **100 % of accounts present with identical uids**; record counts and per-document checksums match; test users sign in with existing credentials without re-registering; legacy guest migration still works or has a documented replacement.
- The rollback procedure is rehearsed.
- A Play internal-test build installs as an update.

**Release:** v1.5.x patch (device-validation fixes); the production cutover release is a separate decision.

**Cost and risk:**
- Blaze and Firestore export costs; Play developer fee.
- Restricted-permission declarations may be rejected (docs/11 #21).
- **Biggest risk: an old build writing to `bolo-bd` after cutover**, which the dual-read or forced-update rule must cover.

**P1: Conversational reliability.** Entirely docs/20 § 20.12, with its acceptance criteria and gates. Complexity M–L. No cloud cost.
- **Status:** D1 scope is 🧭 **founder-approved direction** ("approved with boundaries", 2026-12-09). **Implementation is not authorised**: the founder asked to wait for further approval, and each docs/20 phase needs its own go-ahead.

**P2: Shared AI gateway (minimal)**
- **Objective:** one safe, metered path to any model. **Customer:** internal (enables P3 and P6).
- **Features:**
  - Cloud Run gateway with auth, entitlement, quotas (per-user, global), provider adapter (1–2 providers);
  - shared tool-contract JSON;
  - server validation (docs/14 layer 1), claim filter, metering without content;
  - kill switch (Remote Config key, approval required).
- **Infrastructure:** Blaze, Cloud Run, Secret Manager, a Firestore usage counter or small SQL.
- **Database:** usage counters (server-only).
- **Security:** App Check on; no text logs; D4 lock rule on the client.
- **Complexity:** M. **Dependencies:** D7 evaluation; F-16 provider; ADR-13 accepted.
- **Testing:** contract tests both sides; quota and ceiling tests; fault injection (timeouts, 429); log-shape test.
- **Acceptance:** 0 schema-invalid proposals reach the phone in the test corpus; quotas enforced under concurrency; p95 latency under a target from Dhaka.
- **Release:** behind a flag, registered users only.
- **Cost and risk:** fixed cloud floor + per-token; abuse (mitigated by ceilings).

**P3: General-purpose Personal AI**
- **Objective:** Layer 2 conversation. **Customer:** P1–P3 users.
- **Features:**
  - explain, write, summarise, rewrite ("make that more professional");
  - AI-labelled replies;
  - typed errors (docs/20 § 20.6);
  - document summary for photos and PDFs (limited).
- **Database:** none (saved history and memory are separate decisions).
- **Security:** consent text; locked-phone block; records never in prompts.
- **Complexity:** M.
- **Testing:** held-out dialogue sets; claim and non-claim sets; Bangla blind ratings.
- **Acceptance:** pre-agreed quality bars per language; 0 false completion claims; cost per active user within budget.
- **Release:** beta to registered users. **Risk:** quality in Bangla; cost.

**P4: Central entitlement service + Personal plans**
- **Objective:** one catalogue for every plan (🧭 C-3), then Personal revenue.
- **Features:** feature keys, packages, versioned plans, usage limits, the effective-entitlement computation (§ 6.1); Personal Free/Plus/Pro entitlements in the gateway; allowances; upgrade UX; then Play Billing (and local rails if approved).
- **Database:** catalogue, subscriptions and entitlement records (server). **Security:** receipt validation server-side; nothing granted client-side.
- **Complexity:** M. **Dependencies:** P0 production environment (🧭 before paid subscriptions); Play listing; pricing research.
- **Acceptance:** an entitlement can't be granted client-side (tested); allowances enforced; plan versioning works; refund and cancel paths work.
- **Risk:** store policy, local payment compliance.

**B0: Organization discovery** (no code)
- 15–25 interviews.
- A problem and willingness-to-pay summary, including seat-based pricing and who pays (🧭 C-2).
- 2–3 **paid** design partners with signed pilot letters; pilot success criteria defined.
- An evaluation of the team, skills, costs and legal obligations for P5 (🧭 gate).
- **Acceptance:** written evidence; **if fewer than 2 partners sign, P5 does not start.**

**P5: Organization foundation**
- **Objective:** a tenant-safe base. **Customer:** design partners.
- **Features:**
  - tenants, Organization identities, invitations, membership states, seats (assign/reclaim), roles (Owner/Admin/Billing Admin/Knowledge Manager/Member/Auditor), groups, policies;
  - the Organization context in the existing mobile app: sign-in, account switcher, separate encrypted store, selective wipe (§ 7.1);
  - web portal (minimal): members, seats, roles, policies, knowledge sources, usage, audit;
  - integration with the central entitlement service (P4) for Business plans and negotiated packages;
  - Identity Platform or vendor with OIDC/SAML for one IdP type first;
  - audit log;
  - tenant deletion and export.
- **Infrastructure:** Cloud SQL Postgres with RLS, Cloud Run, Storage, KMS; staging + prod.
- **Database:** new Business schema (§ 8). **Security:** RLS, leakage suite, least privilege.
- **Complexity:** L. **Dependencies:** B0, P2.
- **Testing** (§ 8 "Row-level security in detail"):
  - RLS policy tests; a test that every `tenant_id` table has RLS **enabled and forced** and a default-deny policy;
  - missing-tenant-context tests (zero rows, never all);
  - pooled-connection tests (consecutive requests for different tenants on one connection);
  - role tests (no runtime role has `BYPASSRLS` or ownership);
  - background-job tenant scoping;
  - cross-tenant canary suite over retrieval, exports, logs, caches, storage and a restore drill;
  - ACL-change-during-ingestion tests;
  - role-matrix tests;
  - deprovision timing with active sessions and in-flight streams.
- **Acceptance:**
  - 0 cross-tenant reads across **all** surfaces in the suite;
  - after removal, no request succeeds beyond one already in flight, and refresh fails;
  - an ACL revocation takes effect on the next retrieval even before re-indexing;
  - a complete audit trail for admin and break-glass actions;
  - device attestation tested as **additional** to authorisation (a valid attestation with no permission is refused);
  - account-switch tests: no Personal data, conversation or cache visible in the Organization context and vice versa; org admins can't reach Personal data; offboarding wipes only the org store;
  - entitlement tests: an org admin can't enable an unpurchased feature through any API; policies only narrow.
- **Release:** private, design partners only.
- **Risk:** scope creep; team capacity (likely needs a hire [F-18]).

**P6: Knowledge assistant (pilot product)**
- **Features:** upload ingestion in the web portal (PDF/DOCX, Bangla OCR evaluated), ACL by group, cited answers in the mobile Organization context and the portal, "not found" behaviour, version awareness.
- **Infrastructure:** Pub/Sub ingestion, `pgvector`.
- **Security:** injection defence; ACL-filtered retrieval.
- **Complexity:** L.
- **Testing:** per-partner evaluation set (questions with known answers and sources); citation faithfulness; injection corpus; Bangla and English.
- **Acceptance:** agreed accuracy and citation bars on the partner sets; 0 unauthorised-source citations; partner satisfaction and usage targets met.
- **Release:** paid pilot. **Risk:** document quality, OCR for Bangla, expectations.

**P7: Workflow and integrations**
- **Features:** Drive or M365 read connectors (by partner demand), draft-only email/report generation, task creation with approval; tool policies per role.
- **Security:** OAuth verification; scope minimisation; approval chains.
- **Complexity:** L–XL per connector family.
- **Acceptance:** permission mirroring tests; no action without approval; connector revocation works.
- **Risk:** platform verification timelines.

**P8: Voice, languages, agents**
- **Features:** cloud speech evaluated and optional; real-time voice only after a latency prototype meets targets; language-pack architecture for new languages; bounded read-only agent runs.
- **Complexity:** L.
- **Acceptance:** measured word error rate and latency targets per language.

**P9: Security and operations**
- Policies, monitoring, on-call, incident drills, penetration test, then a certification audit if demand justifies it; dedicated tenancy options after feasibility.
- **Acceptance:** external test findings closed; restore drill within RTO.

**P10: Commercial launch and expansion**
- Public Organization plans (Business Starter/Pro), partner channel, second country only after the home market shows retention.
- **Acceptance:** positive unit economics; reference customers.

**MVP vs long term:**
- **MVP** = P0–P3 (Personal) + B0, P5-minimal, P6 (Organization paid pilot).
- **Long term** = P7–P10, dedicated and self-hosted options, certifications, international expansion.

---

## 23. Technical dependencies

```
P0 ──► P1 ──► (docs/20 G5)
P0 ──► P2 ──► P3 ──► P4
       │
B0 ────┼──► P5 ──► P6 ──► P7
       └──────────► P8 (speech eval)          P9 runs alongside P5 onward; P10 after P6 references
```

| Dependency | Needed by | Decision |
|---|---|---|
| `bolo-prod` + data migration plan | P2, P3, P4, all Business | F-2 |
| Blaze billing, deploy approval | P2+ | ADR-12 |
| Provider evaluation (paid) | P2 | docs/20 D7 |
| ADR-13 acceptance | P2 | docs/20 D5 |
| Play listing + restricted-permission declarations | P4 | F-4 |
| Identity vendor choice | P5 | F-9 |
| Web framework choice | P5 | F-15 |
| Central entitlement service | P4, P5 | C-3; build vs buy F-25 |
| Account-switching and on-device org storage design | P5 | C-1, C-4; F-19, F-20 |
| Organization billing method (invoice, card, local rails) | P5 paid plans | F-23 |
| Paid design partners (≥ 2 signed) | P5 | F-1, F-17 (🧭) |
| Team, skills, cost and legal evaluation; additional engineers | P5+ | F-18 (🧭 evaluation gate) |
| Legal counsel (DPA, privacy, sector rules) | P4 (payments), P6 (pilot contracts) | F-12 |

---

## 24. Risks and mitigation

| Risk | Likelihood / impact | Mitigation |
|---|---|---|
| **Focus dilution**: two experience domains, two people | High / high | Personal P0–P1 first; Business stays discovery-only until partners sign; hire before P5 |
| Building enterprise features without demand | High / high | B0 gate: no P5 without ≥ 2 design partners |
| Real user data in a dev Firebase project | Present / high | P0: `bolo-prod` and migration before any paid tier |
| Cross-tenant data leak | Low / critical | RLS, single-scope context builder, canary leakage suite in CI, external penetration test |
| Prompt injection via documents or connectors | Medium / high | Data-not-instructions framing, no tool calls from retrieved content, approval for writes |
| The one app's declared Personal permissions (SMS, call log, Accessibility) alarm organizations' security reviews or MDM | High / medium | Organization context never requests them; Work Profile support; possible store variant without restricted permissions; web portal fallback (§ 16; F-21, F-22) |
| Context bleed when switching accounts in one app | Medium / critical | One active context; switch clears memory, caches and in-flight work; separate tokens and stores; switch tests in CI (§ 7.1) |
| Org admin overreach (unpurchased features, Personal data) | Low / high | Entitlements only via Bolo's audited process; policies only narrow; no API path from org to Personal data; tests |
| Seat and billing errors (wrong access after expiry or downgrade) | Medium / medium | Server-side entitlement on every request; grace periods defined; downgrade keeps data read-only |
| AI cost overrun | Medium / high | Routing, allowances, global ceilings, spend caps, p90 cost tracking |
| Bangla quality below expectations | Medium / high | Provider evaluation with native raters; held-out sets; human-in-the-loop for knowledge answers |
| Incumbents bundle AI for free (Gemini in Workspace) | High / medium | Target orgs outside those estates; Bangla and voice differentiation; price |
| Play Store rejection of restricted permissions | Medium / medium | Play build without SMS and call-log features if needed (docs/11 #21) |
| Regulatory or contractual exposure | Medium / high | Counsel review before pilots and payments; no compliance claims |
| Key-person risk, burnout | High / high | Documentation culture (exists), hiring plan, scope discipline |
| Over-promising capabilities | Medium / high | Capability labels; feature registry rule (only `available` when it works) extended to marketing |

---

## 25. Founder decisions required before implementation

Status as of 2026-12-09 (labels in the header). **None of these is ▶️ authorised for implementation.**

### 25.1 Confirmed founder decisions (2026-12-09)

| # | Decision | Status |
|---|---|---|
| C-1 | Separate Personal and Organization account identities; no automatic merging of accounts, conversations, memory, records or contexts; same email ≠ merge; safe switching in the same app | 🧭 Confirmed |
| C-2 | Organizations buy subscriptions and seats for employees; admins invite, assign seats and manage membership; removal revokes org access without affecting the Personal account; Personal and Organization subscriptions separate | 🧭 Confirmed |
| C-3 | Hybrid plan control: Bolo defines plans, packages, limits and capabilities; Enterprise packages negotiable but inside the central entitlement and authorisation system; org admins can't grant unpurchased features or bypass security | 🧭 Confirmed |
| C-4 | One mobile app for Personal and Organization contexts + a dedicated organization web portal; no separate Business mobile app by default | 🧭 Confirmed |

### 25.2 Recommendations and open decisions

| # | Decision | Recommendation | Status |
|---|---|---|---|
| F-1 | Organization customer discovery (interviews, paid design partners) with no code | **Start now** | 🧭 Discovery in parallel and paid design partners approved; **when to start** is not decided |
| F-2 | Production environment: P0.2–P0.6 planning and audit; then backup, dry runs, migration, release (P0.7–P0.10) | **Plan now; migrate before any paid subscription** | 🧭 "Production environment and migration safety before paid subscriptions" approved; the founder allows planning and audit. P0.4 live queries and P0.7–P0.10 are 💳 |
| F-3 | iOS: when | After P3; scope without phone-access features | ❓ 💡 |
| F-4 | Google Play listing (including restricted-permission declarations or a reduced Play build) | Yes, internal track first | 💡; listing 💳 |
| F-5 | Client structure | **One unified mobile app for Personal and Organization accounts, with a dedicated web administration portal. No separate Business mobile app by default** | 🧭 **Confirmed (C-4)**; supersedes the earlier "separate package, web first" recommendation |
| F-6 | Personal (Free/Plus/Pro) and Organization (Business Starter/Business Pro/Enterprise) feature boundaries, allowances, names and prices | Decide with usage, cost and willingness-to-pay data | 💡 Hypotheses only; plan names are proposed categories; no permanent free-forever commitment |
| F-7 | Personal payment rails (Play Billing; local mobile financial services) | Evaluate with counsel; no code before | 💡; billing 💳 |
| F-8 | Personal memory schema | Revisit after v1.6 | **Deferred** (docs/20 D6) |
| F-9 | Organization identity: Identity Platform vs a B2B identity vendor | Evaluate both on SAML/OIDC/SCIM, multi-tenancy, price, lock-in | ❓ 💡 |
| F-10 | Gateway on Cloud Run vs Cloud Functions | Cloud Run | ❓ 💡; deploy 💳 |
| F-11 | Isolation tiers to offer | Shared SaaS only until P9 | ❓ 💡 |
| F-12 | Counsel for data protection, DPA, sector rules; when to start a certification programme | Counsel before pilots; certification when demand requires | 🧭 Legal-obligation **evaluation** before major Enterprise work approved; engaging counsel not yet decided |
| F-13 | No training or fine-tuning on customer or personal data without a designed, disclosed, contractually authorised process | **Adopt as a written policy** | 🧭 Approved direction; the written policy document doesn't exist yet |
| F-14 | Collect consented speech recordings for evaluation | Yes, with a consent form and deletion policy | 💡 |
| F-15 | Web portal framework (Flutter web vs a web framework) | Decide at P5 with the hired team | ❓ 💡 |
| F-16 | AI provider(s) after evaluation | After the D7 run | ❓ 💡; D7 **deferred**, paid run 💳 |
| F-17 | Minimum evidence to start P5 | ≥ 2 signed, paid design partners | 🧭 **≥ 2 signed design partners before major Business platform engineering** and **paid** design partners approved |
| F-18 | Team: hiring or funding plan for backend, web, security and sales capacity | Required before P5 | 🧭 The **evaluation** of team, skills and costs before major Enterprise work is approved; the hiring or funding plan itself is open |
| F-19 | Account-switching design: token storage per context, on-device org store encryption, selective wipe, notification labelling | § 7.1 proposal | ❓ 💡 |
| F-20 | Which context voice and the wake word use | Personal by default; Organization only after an explicit switch on an unlocked phone | ❓ 💡 |
| F-21 | Handling the Personal-only restricted permissions in the one app for organizations (security documentation, Work Profile support) | Never requested in the Organization context; support Work Profile | ❓ 💡 |
| F-22 | A store build variant without restricted permissions (Play policy, MDM-sensitive customers) | Evaluate with F-4 | ❓ 💡 |
| F-23 | Organization billing method (invoice and bank transfer, card, local rails) and currency | Invoice for pilots; evaluate with counsel | ❓ 💡; billing 💳 |
| F-24 | Seat model details: named seats vs pooled; grace periods; overage policy defaults (hard stop, throttle, billed overage) | Named seats + pooled usage; admin spend caps; throttle by default | ❓ 💡 |
| F-25 | Central entitlement service: build vs a billing/entitlement vendor | Evaluate at P4 | ❓ 💡 |
| — | Enterprise infrastructure of any kind | Only after separate approval | 🧭 Approved direction: **no enterprise infrastructure without separate approval** |

The near-term decisions in docs/20 (D2 Phase 0 owner, D5 ADR-13, D8 paired PC, D9 backend, D10 guest AI) remain open and are unchanged by this document.

---

### Sources (competitive prices, retrieved 2026-12-09; verify before use)

- Microsoft 365 Copilot Business: [Microsoft 365 blog](https://www.microsoft.com/en-us/microsoft-365/blog/2025/12/02/microsoft-365-copilot-business-the-future-of-work-for-small-businesses/), [Microsoft pricing (MY)](https://www.microsoft.com/en-my/microsoft-365-copilot/pricing), [Tech Community, March 2026](https://techcommunity.microsoft.com/t5/microsoft-365-copilot-blog/act-now-lock-in-current-pricing-on-microsoft-365-copilot/ba-p/4502628)
- Google Workspace with Gemini: [Google support, Business editions pricing](https://support.google.com/a/answer/15400543), [Workspace AI pricing updates](https://knowledge.workspace.google.com/admin/billing/ai-features-and-pricing-updates-for-google-workspace-business-editions)
- ChatGPT Business / Enterprise: [OpenAI help center, ChatGPT Business](https://help.openai.com/en/articles/8792828), [OpenAI business pricing](https://openai.com/business/pricing/), [CloudZero (third-party Enterprise estimate)](https://www.cloudzero.com/blog/chatgpt-enterprise-pricing/)
- Claude model API prices: Anthropic model table (cached 2026-11-03), via the claude-api reference.
