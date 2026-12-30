# 32. Bolo design system: one assistant, every surface (2026-12-29)

**Status: specification.** § 32.12 says what is implemented. Code: `app/lib/core/theme.dart`, `core/widgets/`, `features/voice/`. It extends the v1.6–v1.9 system instead of replacing it.

## 32.1 Brand direction

**The idea: Bolo has a face and a ribbon.** The app icon already holds both: a friendly face glowing on dark glass, held in a speech-bubble ribbon that runs magenta to violet to indigo. Nobody else has that pair, so it is the identity everywhere.

| Surface | Face | Ribbon |
|---|---|---|
| App icon, Home tab, chat replies | Robot head | The ring around it |
| **Home and voice** | On the glass sphere | Wraps the sphere, tail at lower left |
| **Bolo Home device** | Glow behind dark glass (optional) | A light strip in the same shape |
| Loading, thinking | Three dots | A light travels round |
| Welcome, find my phone | Full character | Full ring |

The v1.9 glass sphere stays as the material, but it is no longer anonymous.

**Personality:** calm, warm, brief. **Premium** comes from restraint: one accent, real spacing, few borders, no decoration that means nothing.

**Not allowed:** blue-dominant screens, neon, blur behind text, animation while idle, a generic robot icon, invented data.

## 32.2 Colour

Screens read `Theme.of(context).colorScheme` or `context.palette`, never hex values.

### Dark (default)

| Role | Hex | Use |
|---|---|---|
| Obsidian | `#0B0912` | Background |
| Night | `#110D1B` | Cards, navigation |
| Plum | `#191326` | Raised surface, Bolo's bubble |
| Plum high | `#20182F` | Inputs, dialogs |
| Plum top | `#2A2040` | Tracks, highest surface |
| Text / muted | `#F7F4FC` / `#B8B1C7` | 15.6:1 / 8.2:1 or better |
| Violet (action) | `#A78BFA` on `#1A0B3D` | Buttons, selection |
| Lavender | `#C4B5FD` | Working icons |
| Hairline | `#2C2340` | Borders |

### Light (new: warm)

| Role | Hex | Use |
|---|---|---|
| Ivory | `#FAF6F0` | Background |
| Paper | `#FFFDFA` | Cards, navigation, inputs |
| Lavender mist | `#F2EDF5` | Secondary surface |
| Lavender | `#EAE3F0` | Raised surface, dialogs |
| Lavender deep | `#E0D7E9` | Tracks |
| Charcoal / muted | `#241F2B` / `#625A6C` | 12.8:1 / 5.2:1 or better |
| Violet (action) | `#6F47CF`, white text 6.0:1 | Buttons, selection |
| Violet tint | `#E9E0FB` | Selected containers |
| Hairline | `#E9E1E4` | Borders |

### Meaning (always with an icon or words, never colour alone)

| Meaning | Dark | Light |
|---|---|---|
| Microphone live | `#FF7A90` | `#C92C63` |
| Reminder, attention | `#FFC857` | `#96560A` |
| Success, to receive | `#4ADE80` | `#14783A` |
| Warning | `#FBBF24` | `#A84E08` |
| To pay | `#FB7185` | `#B5123A` |
| Error | `#FF8A80` | `#BA2222` |

In the light theme, use success, warning and live as **text** only on ivory, paper or lavender mist. On raised lavender they fall to 4.2–4.5:1, so use them there for icons only.

**Brand ribbon:** `#D946EF` → `#8B5CF6` → `#4F46E5`. Only on Bolo itself and the voice button.

## 32.3 Typography

Hind Siliguri, bundled, for Bangla and Latin. Line heights are generous because Bangla conjuncts are tall. Money and times use equal-width digits.

| Style | Size / weight / line | Use |
|---|---|---|
| displaySmall | 34 / 700 / 1.2 | Main total |
| headlineMedium | 28 / 700 / 1.25 | Home headline |
| headlineSmall | 23 / 700 / 1.3 | Live speech, page title |
| titleLarge | 20 / 600 / 1.35 | App bar, dialogs |
| titleMedium | 16.5 / 600 / 1.4 | Card titles, status |
| bodyLarge / bodyMedium | 16 / 14.5 / 1.5 | Reading, details |
| bodySmall | 13 / 1.45 | Help text |
| label L / M / S | 15 / 13 / 12 | Buttons, chips, badges |

## 32.4 Space, shape, depth, icons

- **Space:** 2, 4, 8, 12, 16, 20, 24, 32. Screen margin 16–20.
- **Radius:** chips 10, buttons and inputs 14, cards 18, dialogs 24, sheets 28, floating bars fully round.
- **Depth:** surfaces step in tone. Cards are flat with a hairline. Only things that **float** have a shadow (navigation, voice button): `Shadows.floating`.
- **Glass** is a drawn look on Bolo's sphere only. No live background blur, because it is slow on cheap phones.
- **Icons:** Material Rounded; outlined for inactive and filled for active. 18, 24, 32.

## 32.5 Components

| Component | Rule |
|---|---|
| Buttons | One filled button per view. 52 high. Outlined for the alternative, text for the rest |
| Voice button | 58, round, brand gradient. Live colour and a stop icon while listening |
| Input | Filled, 14 radius, violet focus line |
| Card (`BoloCard`) | One card style everywhere |
| Settings row (`SettingsRow`) | Icon badge, title, one line saying **what is inside**, chevron |
| Dialog / sheet | Dialogs ask one question. Sheets edit or confirm |
| Status badge | From the feature registry only |
| Microphone pill (`MicLivePill`) | Dot and words "Microphone is on", whenever the app is listening |
| Empty / loading / error | `EmptyState`, `LoadingState`, `ErrorState`: what happened and what to do |
| Confirmation | Shows every field, says what will be saved, needs a tap. Money is never pre-confirmed |
| Unbuilt controls | Visible only on a page labelled as a concept, disabled, with **no values** |

## 32.6 Navigation

The five destinations stay: **Home, Plan, Finance, Explore, You**. I looked at a centre microphone tab and at four tabs. Both make existing features harder to reach, and Home already is the voice screen. The devices live in **You → Bolo Home** until there is a real device; a paired device then earns a small status line on Home.

"You" becomes a short list of six places instead of one long page (§ 32.9).

## 32.7 Motion

| Token | Time | Use |
|---|---|---|
| fast | 150 ms | Press, toggle |
| medium | 250 ms | Change of state |
| slow | 400 ms | Bolo growing or shrinking |

Curve: ease-out cubic. Motion only explains a change. **Idle means zero frames.** With reduced motion on, everything is a still picture and sizes change at once.

| State | Face | Ribbon | Glass |
|---|---|---|---|
| Idle | Happy eyes, smile | Still | Still |
| Listening | Round, attentive; mouth follows the voice | Brighter, soft ripple | Opens with loudness |
| Thinking | Looks up, three dots | A light travels round | Turns |
| Speaking | Mouth moves | Steady | Breathes |
| Success | Big smile | Normal | Green edge |
| Needs you | Tilted look | Amber | Amber edge |
| Error | Sorry | Warm amber | Rose edge |

## 32.8 Accessibility

- Text contrast at least 4.5:1, tested in code for both themes.
- Works at 320 × 568 with 2× text in Bangla and English, tested.
- Touch targets at least 44. Every icon button has a label.
- Live status is announced to screen readers; decoration is hidden from them.
- **Still to do:** a full TalkBack walk-through on a phone.

## 32.9 Screen by screen

| # | Screen | Direction |
|---|---|---|
| 1 | Splash | Obsidian with the icon. Keep |
| 2 | Welcome | One page: Bolo, one privacy line, two languages. Warm in light. No permission requests |
| 3 | Account | **Design only.** Needs accounts first. "Keep using Bolo without an account" is always equal in weight |
| 4 | Home | Greeting and search, headline with a one-line briefing, Bolo, four labelled shortcuts, type or talk. Below: today's plan, then one quiet money line |
| 5 | Conversation | Bolo is small with its words beside it, so replies get the room. A new reply scrolls into view. AI answers are labelled |
| 6 | Voice | Same screen, focused: Bolo grows, everything else steps back, your words appear large. One line says the language and how to finish |
| 7 | States | § 32.7 |
| 8 | Pairing | **Design only** (docs/31 § 31.7): hold the button, scan, check the code, name the room, choose what to share |
| 9 | Bolo Home | Concept page: the shared signs as drawings, then disabled controls in three groups. No invented values |
| 10 | Device privacy | **Design only:** shared items per device, activity, erase |
| 11 | Plan | The user's own items first; "Coming" at the bottom |
| 12 | Finance | Month total, owed to you and by you side by side, then the lists |
| 13 | Explore | The catalogue of every function (§ 32.10) |
| 14 | You | Who you are, then six places |
| 15 | Theme | Dark, light, follow phone |
| 16 | Permissions | Asked at first use, with the reason. Keep |
| 17–19 | Empty, error, loading | Shared components |
| 20 | Confirmation | Keep the behaviour; inherits the tokens |

**You:** *You and Bolo* (name, city, online answers, memory) · *Assistant* (name, wake word, voice) · *Language and look* · *Notifications* · *Privacy and data* · *App and account*. Plus Bolo Home and the AI keyboard.

**For the device:** the same ribbon states, words and tones (docs/31 § 31.9). A screen version would use these tokens with larger type.

## 32.10 Finding every function

**Evidence (searched 2026-12-29):**
- ChatGPT began a rollout in November 2026 with a bottom bar and a grid for its other tools ([Android Authority](https://androidauthority.com/chatgpt-app-redesign-rollout-3737931)). A secondary source reports that Claude moved to labelled bottom tabs too ([rar.design](https://rar.design/posts/claude-chatgpt-mobile-app-redesign-tab-bar)); not confirmed with Anthropic.
- Amazon's new Alexa app puts chat first ([TechCrunch](https://techcrunch.com/?p=3079547)).
- Nielsen Norman Group: most AI features it tested were hard to discover and find ([article](https://www.nngroup.com/articles/discoverability-ai-amazon/)), prompt suggestions help new users most ([article](https://www.nngroup.com/articles/prompt-suggestions/)), and icons need labels ([article](https://www.nngroup.com/articles/prompt-controls-genai/)).

These were read as search summaries, not full articles.

**Rules:**
1. Every function is reachable three ways: say it, search it, or browse Explore.
2. Search understands everyday words in Bangla, English and Banglish. It finds functions, not the user's records, and nothing typed leaves the phone.
3. What works comes first. What is planned is folded away and labelled.
4. No icon without a word, except standard ones with a tooltip.
5. A result opens the exact page, not the top of a tab.

## 32.11 Plans and audiences

| Plan | For | Status |
|---|---|---|
| Free | Everyday users | Everything that works today |
| Premium | People who want an all-day assistant | Intended |
| Business | Companies and teams: the organization pays, separate accounts (docs/21 C-1, C-2) | Intended |
| Government | Public bodies: data location by contract, activity record | Intended, needs a named partner to define it |

- **One theme for everyone.** Champagne (`#E3C897` dark, `#7A5B1E` light) marks Premium only. A government customer may want its own name and crest later; that is a contract item, not a second design.
- **Sell the result, not the model.** Users should choose "quick" or "deep" help. Model names change every few months and mean little to most people. This is a recommendation, not a decision.
- **No price, trial or buy button** until accounts, cloud AI, cost measurement and billing exist. Digital subscriptions sold in a Play app must normally use Google Play's billing ([policy](https://support.google.com/googleplay/android-developer/answer/10281818)). Google's table lists Bangladesh for merchant registration ([list](https://support.google.com/googleplay/android-developer/answer/9306917)). Confirm both before building.

## 32.12 Implementation status

Kept in `PROGRESS.md`, "Unreleased" sections.

## 32.13 Logo and app icon (v1.9.2)

**The founder's robot in its speech ribbon** (`asset/Bolo_app_icon.png`). It replaces the "b" of v1.9.1 as app icon and logo. **Bolo on Home does not change** (founder's decision): there it is still `BoloOrb`.

| Use | What |
|---|---|
| Launcher, store, launch screen | The robot, lifted out of the picture's painted frame, on a dark indigo ground (`#0C0230`) so no phone's mask cuts it |
| Themed icon, status bar | The same robot drawn in one colour: `ic_launcher_mono.xml`, `ic_stat_bolo.xml` (change both) |
| In the app | `BoloLogo`: welcome, version card, lock screen |

- **One source:** after changing the artwork run `python3 scripts/make_icons.py`. `test/brand_icon_test.dart` checks that the robot stays inside the part every phone shows.

## 32.14 Look (v1.9.2)

From the violet references; the blue and gold ones were left out. A **horizon**, a rim of violet light at the bottom, appears while the microphone is on and on the lock screen (`BoloAurora(horizon: true)`). Card borders are quieter in the dark theme. The record card starts with "Not saved yet", asks its question above the fields, and keeps Cancel and Save in view while the fields scroll. Five tabs and the warm light theme are unchanged.
