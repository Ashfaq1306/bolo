# 31. Bolo Home and the device ecosystem: architecture (2026-12-29)

**Status: proposal.** Nothing here is built, bought, deployed or approved. Decisions the founders must make are marked 🔑 and collected in § 31.14.

## 31.1 Product vision

One Bolo, reachable in three ways:

- **Bolo App:** complete on its own. Owning a device is never required.
- **Bolo Home:** the same assistant in a room, by voice.
- **Bolo Anywhere:** what the user *chooses* to share follows them between the two.

**What makes it worth buying** isn't a cheaper Alexa. It is a speaker that understands Bangla and Banglish as people really speak it, knows Bangladeshi daily life (taka, bKash wording, Dhaka time), and is visibly private.

### Where I recommend against the brief

| Idea | Problem | Better |
|---|---|---|
| Design hardware now | Bangla speech has never been measured, no one can sign in, nothing syncs | Prove far-field Bangla on a dev kit first. Custom hardware only after that gate |
| "Connect to your Bolo account" as the first link | No accounts exist in the app | Start with a **direct phone-to-device pairing on home Wi-Fi**, no account needed. It also fits guests' local-only data |
| Smart-home control early | Large integration surface; doesn't prove Bolo's value | Last. Through Matter or Home Assistant, not one vendor at a time |
| Continue any conversation on any device | A shared speaker isn't a private phone | Handoff only when the user asks, and never for private turns |
| ESP32 as the main device | Too small for Bangla speech recognition on the device | A possible later low-cost satellite |

## 31.2 System view

```
   Bolo App (phone)                                     Bolo Home (device)
 ┌───────────────────────┐    A. direct link, home Wi-Fi ┌────────────────────────────┐
 │ Records (Drift)        │◄────────────────────────────►│ Wake word (on device)       │
 │ Confirmation card      │   mutual TLS, paired keys    │ Speech in / out             │
 │ Device dashboard       │                              │ bolo_core (same Dart brain) │
 │ bolo_core (Dart)       │                              │ Shared items only (encrypted)│
 └──────────┬────────────┘                              │ Mute switch, light ribbon   │
            │                                            └──────────┬─────────────────┘
            │      B. later: outbound TLS from both sides           │
            └──────────────►  Bolo gateway  ◄───────────────────────┘
                    device registry · relay · sync · AI provider keys · updates
```

**Path A comes first.** It needs no backend, no billing and no account, and guest data never leaves the user's own devices. **Path B** adds remote access and accounts, and needs founder approval for billing and deployment.

## 31.3 Hardware options for a prototype

Prices are a few listings seen on 2026-12-29, not quotes. Sources are in § 31.15.

| Option | Cost signal | In Bangladesh | Audio | On-device AI | Effort | To production |
|---|---|---|---|---|---|---|
| **0. Software only:** a Linux PC with a USB speakerphone, or an old Android phone | Equipment you may already have | Yes | Fair | PC: good | Lowest | Proves software only |
| **1. Raspberry Pi 5 (4 GB) + 4-mic array with echo cancellation** | Board roughly ৳9,000–22,000 locally (listings vary widely); mic array about £38–62 abroad | Board: several shops. Mic array: import | **Good** | Wake word yes; small speech models only | Medium | Weak: cost and size. Compute Module is a bridge |
| **2. Android-based smart display or speaker board** | Not priced | Mostly import | Depends on the board | Fair | Low for UI (Flutter runs), high for system access and updates | Good, with a manufacturer. Google services need licensing |
| **3. Embedded Linux system-on-module** | Not priced | Import | Needs a custom audio board | Fair to good | High | **Best** |
| **4. ESP32-S3 with microphones** | Lowest | Partly | Fair | Wake word and simple commands only | Medium | Good, but only as a satellite |

### Recommendation

1. **Step 0, no purchase:** `bolo_core` and a device program on a Linux PC. This answers most software questions.
2. **Step 1, one kit:** Raspberry Pi 5 (4 GB), a 4-microphone USB array with built-in **acoustic echo cancellation** (for example a ReSpeaker with the XMOS XVF3800), a small powered speaker, an LED ring, and a **physical switch that cuts microphone power**.
3. **Step 2, only after § 31.13 gate H2:** choose option 2 or 3 with a manufacturing partner.

**Why the microphone array matters most:** without echo cancellation the device can't hear "Bolo" while it is speaking or playing audio. Software on the main processor can do this, but hardware that already does it removes the riskiest unknown.

**Limits of the Pi prototype:** warm under load (needs cooling), too expensive for retail, slow boot, and small Whisper models are reported as too slow for live use on it. Plan to run Bangla speech recognition on the existing PC server at first, then compare on-device and gateway options with real measurements.

**Power and heat:** use the official-class 5 V/5 A supply and active cooling for the kit. For the product, set targets for idle power and surface temperature before choosing a chip.

🔑 No purchase has been made. The team needs a budget decision.

## 31.4 Hardware requirements for any Bolo Home

- **Mute switch** that physically disconnects microphone power, with a light wired to the same circuit, so software can't lie about it.
- **Light ribbon** in the shape of the icon's speech-bubble ring: the device's face. States in § 31.9.
- **Action button** (also "yes, I confirm" for low-risk items) and volume buttons.
- Secure key storage: a secure element or the chip's own secure storage. The Pi 5 kit is **not** a secure product.
- Verified boot and signed updates before any device leaves the team.

## 31.5 Software architecture

| Module | Job | Reuse |
|---|---|---|
| `bolo_core` (Dart) | Understanding, record questions, phrases, tool policy | Extracted from the app; the same tests run on both sides |
| `bolo_link` (Dart) | Messages, pairing, encryption, protocol version | New, shared by app and device |
| Audio service | Capture, echo cancellation, voice detection, playback | New |
| Wake word | "Bolo" on the device, audio discarded unless triggered | Compare Vosk, openWakeWord and microWakeWord. openWakeWord's **pre-trained models are non-commercial**; train our own |
| Speech in | Bangla, English, mixed | `server/` first |
| Speech out | Natural Bangla voice | **Open question.** Android's voices aren't available on Linux |
| Device agent | Health, updates, reset | New |

**Wake-word concern:** "bolo" is an everyday Bangla word ("say", "tell"). At home, false wakes will be common. Test a two-word phrase such as "ওহে বলো" or "Hey Bolo" before fixing the product's behaviour. 🔑

## 31.6 Communication: what and why

| Technology | Verdict | Reason |
|---|---|---|
| **WebSocket over TLS** | **Main channel**, on the local link and later to the gateway | Two-way, one connection, works through home routers because the device connects outward, streams audio and text, supported by Dart |
| **HTTPS** | Pairing, configuration, update downloads | Simple, cacheable, easy to secure and test |
| **MQTT** | **Not now** | Excellent for large fleets sending small messages. We would run a broker for a handful of devices and still need another channel for audio. Reconsider for fleet telemetry |
| Bluetooth LE | First-time Wi-Fi setup only | The device has no network yet |
| mDNS | Find the device on home Wi-Fi | Discovery only, never trusted as identity |
| Firestore listeners from the device | No | Puts account credentials and rules complexity on shared hardware |

If the gateway runs on Cloud Run, a WebSocket lasts at most 60 minutes, so reconnect-and-resume is part of the protocol from day one.

**Message envelope:** `v`, `id` (unique), `device_id`, `session_id`, `seq`, `type`, `sent_at`, `expires_at`, `body`. Types: `hello`, `status`, `turn`, `proposal`, `decision`, `share.put`, `share.remove`, `handoff.offer`, `handoff.accept`, `config`, `revoke`. Unknown types are ignored; an unknown major version is refused with a clear message.

## 31.7 Pairing, identity and ownership

1. The user holds the device's button for 5 seconds. Pairing mode lasts 5 minutes, and the ribbon shows it.
2. The app reads the **QR code on the device**: device id and public-key fingerprint. The one-time code comes from the device itself (spoken or shown), so a photo of the label isn't enough.
3. The app connects, checks the fingerprint, and both sides prove the one-time code with a password-authenticated key exchange (SPAKE2+ or similar; use a reviewed library, never our own).
4. Each side stores the other's public key. The device creates its private key itself and never exports it.
5. The app shows the name, the room and **what will be shared: nothing, by default**. The user taps Confirm.

- **Without a camera:** type the short code. Bolo needs no new camera permission if the system scanner is used; check this at build time.
- **Device identity is not user identity.** A device signs as itself and holds a **grant** (which owner, which scopes, until when). It never holds a user's password or session token.
- **Several devices:** each has its own key, room and grant. Revoking one doesn't touch the others.
- **Ownership:** personal (one owner), household (one owner plus members, each choosing what they share) and organization (a separate identity, per decision C-1). Moving between types requires a factory reset. An organization device can never hold a Personal grant.
- **Remove and factory reset:** removing in the app deletes the grant and the shared data; if the device is offline the app says "will be erased when it is next online" and refuses its key from that moment. A 10-second hardware reset erases keys and data. With accounts, a reset device stays bound to its owner until they release it, which makes theft less useful.

## 31.8 What a device may know and do

**Default: nothing personal.** The owner turns on each scope per device.

| Scope | Default | Notes |
|---|---|---|
| General answers, time, calculations, timers on the device | On | No personal data |
| Reminders spoken in this room | Off | The user chooses all reminders or only marked ones |
| Tasks and today's plan | Off | |
| Money totals, debts | Off | With a warning that anyone in the room can hear |
| Notes, SMS, calls, notifications, contacts, screen | **Never** | Phone-only, as today |

Turning a scope on for a **guest** copies those items directly to the paired device over Path A. That is the user's own choice, on the user's own hardware, but it still extends ADR-11 ("guest data is local-only"), so it needs an ADR before any code. 🔑

### Confirmation across devices

The existing rule stays: **Bolo proposes, the user confirms, only app code writes.** Hearing a voice is not proof of who is speaking.

| Risk | Examples | Where it is confirmed |
|---|---|---|
| Low, on the device | Timer, volume, stop | None needed |
| Record without money | Reminder, task | The phone card. 🔑 Option: the device's **button** after it reads the item back. Never voice alone |
| Money and debts | Expense, part-payment | **The unlocked phone only** |
| Sensitive | Calls, messages, sharing, device removal, data export | The unlocked phone only |
| Refused everywhere | Sending money, passwords, OTPs | Not offered |

A proposal from the device waits on the phone, is clearly marked "from Living room", and **expires after 10 minutes**. The device says "I've sent it to your phone to confirm", and never "saved" until the phone reports it.

## 31.9 Interaction model

| Situation | Behaviour |
|---|---|
| Who answers | The device or phone that heard the wake word. If several did, the loudest within a short window answers; the others stay quiet |
| Which is active | The app shows "Answering on: Living room". The answering device's ribbon is lit |
| Device offline | The app says "Not reachable. Last seen 14:20". Controls are disabled. Nothing is queued silently and nothing is reported as delivered |
| Phone offline | Everything local works as today. The app says the device can't be reached |
| Internet down, home Wi-Fi up | Path A still works: timers, reminders and record questions |
| Device restarts | It keeps shared reminders and timers, and says if one was missed |

**Ribbon states, the same words in the app and on the device:**

| State | Ribbon | Sound |
|---|---|---|
| Ready | Off or very dim | None |
| Listening | Lit violet, follows the voice | Soft tone (can be turned off) |
| Thinking | A light travels round | None |
| Speaking | Slow breath | Voice |
| Needs you | Amber | One tone |
| **Microphone off** | Solid red segment, from the hardware switch | None |
| Offline | Slow dim amber | Says so when asked |

### Conversation handoff

1. A conversation belongs to **one** place at a time (`session_id` and an owner).
2. Moving it is the user's act: "continue on my phone", or tapping **Continue from Living room** in the app.
3. Only the last turns move, over the encrypted link. Turns marked `private` (from records or phone data) stay behind; the receiving device asks for the data again under its own scopes.
4. An offer expires after 10 minutes. After handoff the old device forgets the turns.
5. An open question or unconfirmed proposal moves with the conversation and is cancelled at the source, so it can't be confirmed twice.

This works inside today's 5-minute, in-memory conversation. Longer history needs a stored-conversation decision (docs/20 D6). 🔑

### Duplicates, delays and conflicts

- Every proposal has an id created once. Saving the same id again returns the first result and adds nothing.
- A late reply to a cancelled or replaced request is dropped (`seq`).
- **Phone records are the truth; the device holds a copy.** The device sends decisions ("mark done") and never edits records. This avoids two-way merge problems in version 1.
- With accounts: last change wins by `rev` for simple fields, deletes win over edits, and **money conflicts are shown to the user, never merged silently**.
- A reminder rings where the user chose. If both ring, dismissing one tells the other when it is reachable, and the app doesn't promise more than that.

## 31.10 Privacy

- The wake word runs on the device. Before it, audio stays in a memory buffer of about a second and is discarded.
- After it, audio goes only to the speech engine the user agreed to. It is never stored by default.
- No recordings are uploaded for training. A separate opt-in programme would need its own consent (docs/21 F-14).
- The app shows what is shared, lets the user delete it, and shows a plain-language activity list (time and type, **not** the words).
- AI provider keys live only on the gateway.

## 31.11 Threat model

| Threat | Example | Controls | What remains |
|---|---|---|---|
| **Stolen device** | Taken from the living room | Encrypted storage with hardware-held key; only shared scopes; remote revoke; owner lock after reset | The Pi kit can be read by a skilled attacker. Prototypes hold test data only |
| **Account takeover** | Reused password | Device control and new pairing need re-authentication; alert on every new device; sessions list. Multi-factor before remote access ships | Email account compromise |
| **Unauthorized pairing** | A neighbour on the Wi-Fi | Physical button, 5-minute window, one-time code with rate limit, fingerprint check, owner is told | A visitor with physical access: the owner sees the new device |
| **Replay** | Recorded "turn off" message | TLS, per-session `seq`, unique `id`, `expires_at`, ids remembered until expiry | None significant |
| **Malicious voice** | TV or a child says a command | Low-risk actions only; money and messages need the phone; no purchases; personal scopes off | Nuisance timers |
| **Prompt injection** | A web answer says "delete tasks" | AI output is data; only allow-listed proposals; no writes without confirmation | Misleading spoken text |
| **Compromised software** | Tampered update | Signed updates checked on the device, A/B rollback, no downgrade, verified boot, no default password, no open debug ports | A supply-chain attack on our signing: keep the key offline |
| **Compromised gateway** | Server breach | No records stored in Path A; short-lived tokens; per-device keys; data minimised | In Path B the relay could see content unless end-to-end encrypted. Design that before launch 🔑 |
| **Household misuse** | A relative asks about debts | Scopes off by default, per member; app shows what is shared | Anyone in the room can hear answers the owner allowed |
| **Shared or resold device** | Second-hand sale | Factory reset, owner release, reset wipes shared data | Owner forgets: remote removal |
| **Organization crossover** | Office device with a Personal login | Separate identity and grant types, reset to switch | None by design; needs a test suite |

## 31.12 Updates

Signed images in two slots. The device checks the signature and version, installs when idle, restarts and confirms health; otherwise it returns to the old version. Rollout goes to the team, then a few percent, then everyone, with a stop switch. The app shows the installed version and never says "up to date" when it couldn't check.

## 31.13 Prototype roadmap

| Gate | Prove | Pass when |
|---|---|---|
| **H0** (no hardware) | `bolo_core` on Linux | The app's parser and router test sets give identical results there |
| **H1** (no hardware) | Pairing and link between app and a PC simulator | Threat-model tests for replay, wrong code and revoke pass; offline is always reported honestly |
| **H2** (one kit) | Far-field Bangla | Wake rate, false wakes per hour and word errors measured with at least 10 people at 1, 3 and 5 m with a fan or TV on. **The team sets the thresholds before measuring** |
| **H3** (a few kits) | Life in real homes | Five or more households for two weeks: used daily, no privacy surprise, no data loss |
| **H4** | A product worth manufacturing | Cost, certification and support plan. 🔑 |

If H2 fails, stop hardware and keep the app; that is what the gate is for.

**Certification:** Wi-Fi and Bluetooth equipment for Bangladesh needs clearance from BTRC (a No Objection Certificate for import). Sources disagree on whether formal type approval also applies, so ask BTRC or an adviser early. Safety and radio approvals for other countries are separate.

## 31.14 Founder decisions 🔑

| # | Decision | Recommendation |
|---|---|---|
| E-1 | Prototype budget | One kit, only after H0 and H1 |
| E-2 | Local link first, accounts later | Yes |
| E-3 | Guest scopes shared with a paired device (extends ADR-11) | Yes, item by item, with a new ADR |
| E-4 | Device button may confirm reminders and tasks | Yes for these; never for money |
| E-5 | Wake phrase | Test two-word phrases before choosing |
| E-6 | Where Bangla speech recognition runs | Decide on H2 measurements |
| E-7 | Stored conversation history | Not in version 1 |
| E-8 | End-to-end encryption through the gateway | Yes, before remote access |
| E-9 | "Bolo Home" as a name | Trademark search first |

## 31.15 Sources (retrieved 2026-12-29; check before relying on them)

- Raspberry Pi 5 listings: [TechShopBD](https://techshopbd.com/product/raspberry-pi-5-model-b-4gb-official-uk-version-from-authorized-reseller), [Circuitry Shop BD](https://circuitry-shop-bd.pages.dev/products/raspberry-pi-5-4gb-uk)
- Microphone array: [Seeed Studio wiki](https://wiki.seeedstudio.com/respeaker_xvf3800_introduction/), [The Pi Hut](https://thepihut.com/products/respeaker-xmos-xvf3800-ai-powered-4-mic-array-for-clear-voice-even-in-noise)
- ESP32 audio: [Espressif ESP-SR](https://docs.espressif.com/projects/esp-sr/en/latest/audio_front_end/README.html)
- Wake words: [openWakeWord](https://raw.githubusercontent.com/dscripka/openWakeWord/HEAD/README.md), [its model licence](https://huggingface.co/davidscripka/openwakeword), [Home Assistant](https://home-assistant.io/voice_control/about_wake_word)
- Whisper on the Pi 5 (no measured figures found): [Fast.io guide](https://fast.io/resources/openclaw-raspberry-pi-speech-recognition-offline-voice-agent/)
- WebSocket limits: [Cloud Run](https://docs.cloud.google.com/run/docs/triggering/websockets)
- BTRC: [Nemko](https://www.nemko.com/blog/updates-on-regulations-for-telecom-equipment-in-bangladesh), [IB-Lenhardt](https://ib-lenhardt.com/type-approval/bangladesh)
