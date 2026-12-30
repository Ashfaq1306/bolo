# 38. Bolo Home: multi-device foundation

**Status: design. No Bolo device, link, pairing, sync or remote control exists.** Written for v1.9.2 (2026-12-30). It brings together docs/31 (device architecture) and docs/34 (preparing the app) and adds the planned screens. Where they disagree, this document wins.

## 38.1 What is real

| State | What |
|---|---|
| **In the app, concept only** | The Bolo Home page, the six-step pairing preview, and since v1.9.2 four planned pages: My devices, Device details, Device microphone, Remove a device. Words and drawings; every action is disabled |
| **Usable groundwork** | A random install id (`DeviceIdentity`, a label and not a secret); soft deletes and `updated_at`; one record id per card, so saving a card twice makes one record (v1.9.2); app lock for "confirm on the unlocked phone" |
| **Hardware dependent** | Microphone switch, button, protected key storage, far-field hearing |
| **Blocked pending approval** | Sharing guest records with a device (new ADR, docs/31 E-3), a device table (schema change), any gateway or sync, buying a kit |

The previews show no example device, name, room, time or status. Tests check that each says it is a preview, offers no input, stores nothing and makes no phone call.

## 38.2 The foundation

| Topic | Rule |
|---|---|
| **Device identity** | A key pair made on the device; the private key never leaves it. The phone stores the public key's fingerprint. Never reuse `DeviceIdentity` as a secret |
| **Ownership** | One owner per device, several devices per owner. A guest can own one without an account. Household and organization ownership are separate types; changing type needs a factory reset |
| **Grants** | What a device may do, for whom, until when. Signed by the owner's phone. Starts empty: nothing personal |
| **Secure pairing** | Hold the button (opens for 5 minutes) → scan the code → prove a one-time code spoken by the device → name it and choose scopes → confirm on the unlocked phone. Any failure leaves no device in the list |
| **Authentication** | Both sides prove their paired key over TLS. Being on the same Wi-Fi proves nothing. No account password, session token or AI key on a device. The AI keyboard's plain-HTTP exception must not be reused |
| **Revocation** | The phone refuses the key at once. If the device is reachable it erases shared items and confirms; if not, the app says "will be erased when it is next online" |
| **Several devices** | The clearest hearing within a short window answers, the others stay quiet. The app shows which one is answering |
| **Conversation handoff** | Only by the user's act. Only the last turns move; turns from records or phone data stay behind. An open question is cancelled at the source. Offers expire after 10 minutes |
| **Command delivery** | Every command has an id made where it was spoken, a sequence number and an expiry. "Done" is said only after the side that did it confirms |
| **Duplicate prevention** | A seen id returns the first result and writes nothing. A proposal id is used once |
| **Offline status** | "Not reachable. Last seen …", controls off. Nothing is queued silently; an old state is never shown as live |
| **Device privacy** | Wake word on the device, audio before it discarded. A real switch cuts the microphone and the app can't undo it. Notes, SMS, calls, notifications and contacts are never shared |
| **Activity history** | Time and kind of request, never the words. Kept on the phone, deletable |

**Confirmation:** timers and volume on the device; reminders and tasks on the phone (or the device's button, docs/31 E-4); money, messages, sharing and removal only on the unlocked phone. A voice is never proof of who is speaking.

## 38.3 Planned pages and what each needs

| Page | Shows | Needs before it can be real |
|---|---|---|
| My devices | Each device, room, real status; proposals waiting for the owner | Device table, link |
| Device details | Name and room, scopes, activity, software version | Grants, activity log |
| Device microphone | State of the hardware switch (read only) | Hardware |
| Remove a device | Owner check, immediate revocation, honest offline wording | Grants, app lock's owner check |

Replace a preview with the real page; don't extend it.

## 38.4 Order of work

1. `bolo_core`: understanding as a Dart package, same tests (H0, no hardware).
2. Command ids in proposals, in memory (H0).
3. `bolo_link` against a PC simulator with test data, behind a build flag (H1): replay, wrong code, revoke and offline tests must pass.
4. Device table and grants: **schema change, needs approval.**
5. Sharing item by item: **new ADR, needs approval.**
6. One kit, far-field Bangla measured at 1, 3 and 5 m (H2): **budget, needs approval.** If H2 fails, hardware stops and the app stays.
