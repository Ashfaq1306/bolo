# 34. Multi-device architecture: preparation

**Status: design only. No Bolo device, link, pairing or sync exists.** Written for v1.9.1 (2026-12-30). It builds on docs/31 (device architecture, a proposal) and doesn't repeat it: this document says how *today's app* can grow to several devices without breaking its local-only data rules (ADR-10, ADR-11).

## 34.1 What is real

| | What |
|---|---|
| Implemented | The Bolo Home concept page, and a six-step **pairing preview** (pictures and words; it connects to nothing). A local device id per install (`DeviceIdentity`). Soft deletes and `updated_at` on records. Voice states that report the real microphone |
| Tested automatically | The preview says it is a preview on every step, accepts no input, stores nothing and calls no phone function |
| Tested on a physical device | Nothing in this document |
| Designed, not implemented | Everything in § 34.2–34.9 |
| Depends on future hardware | Mute switch, button, secure key storage, far-field hearing |
| Blocked pending approval | Sharing guest records with a paired device (new ADR, E-3); any gateway, sync or billing; buying a kit |

## 34.2 Three identities, never mixed

| Identity | What it is | Today | Later |
|---|---|---|---|
| **User** | A person | Guest (local id) or registered account | Unchanged. A guest can own a device without an account |
| **Device** | One phone or Bolo Home | A random local id: a label, **not** proof | A key pair made on the device; the private key never leaves it |
| **Grant** | What a device may do, for whom, until when | None | Signed by the owner's phone, revocable |

Today's `DeviceIdentity` must not become an authentication secret. It was not made as one, and it is in the app's ordinary database.

## 34.3 Ownership and several devices

- A device has exactly one owner; the owner may have several devices. Each has its own key, name, room and grant.
- The phone keeps the list of devices. It is the only place where one is added, renamed or removed.
- Every grant starts empty: nothing personal (docs/31 § 31.8).
- A household, and an organization's devices, are separate ownership types. Changing type needs a factory reset.

## 34.4 Pairing

As in docs/31 § 31.7: hold the button → scan the code (or type it) → prove a one-time code spoken by the device → name it and choose what it may know → confirm on the unlocked phone. The preview shows these steps.

It must fail safely: a wrong code, a closed window, a different fingerprint or a locked phone means **no** pairing, and no half-paired device in the list.

## 34.5 Revocation

1. The phone deletes the grant and refuses the device's key at once.
2. If the device can be reached, it erases its shared items and confirms.
3. If not, the app says "will be erased when it is next online". It must not claim the data is gone.

**Lost phone:** it holds the grants, so its loss matters most. For guests, resetting the device by hand is the only way back. With accounts, another signed-in phone can revoke. This is a real limit of guest mode and must be said during pairing.

## 34.6 Commands arrive once

| Problem | Rule |
|---|---|
| Two devices hear "Bolo" | One answers (the clearest within a short window). The rest stay quiet |
| The same command arrives twice | Each has an id made once, where it was spoken. A seen id returns the first result and writes nothing |
| An old command arrives late | `expires_at` and `seq`: dropped, and said so |
| Two taps on Confirm | The proposal id is used once |

**What the app has now:** a proposal opens one card (`proposalSerial`), a closed proposal can't be saved later, and two quick taps on the microphone start one session (fixed in v1.9.1). There are **no** command ids across devices.

## 34.7 Handoff, sync and offline

- **Handoff** is the user's act and moves only the last turns. Turns from records or phone data stay behind.
- **Version 1 needs no sync.** The phone's records are the truth. A device holds a copy of what was shared and sends *decisions* ("done"), never edits.
- **Account sync later** is a separate project (docs/13, docs/16). Money conflicts are shown, never merged silently.
- **Offline:** the app shows when the device was last seen and disables its controls. It never shows a remembered state as live.

## 34.8 Authentication and transport

- Both sides authenticate with their paired keys over TLS. Finding a device on the Wi-Fi proves nothing.
- No account password, session token or AI key is ever stored on a device.
- Use reviewed libraries for the key exchange. Don't write cryptography.
- The PC server link for the AI keyboard allows plain HTTP on the home network. **The device link must not reuse that exception.**

## 34.9 How the app gets there

| Step | Change | Why it is safe | Gate |
|---|---|---|---|
| 1 | Move understanding into a Dart package, `bolo_core` | Same code, same tests, no behaviour change | H0 |
| 2 | Add a command id to proposals, in memory | No schema change | H0 |
| 3 | `bolo_link` with a simulator on a PC | Test data only, behind a build flag | H1 |
| 4 | Device table and grants | **Schema change:** needs its own approval and migration tests | H1 passed |
| 5 | Item-by-item sharing | **New ADR:** extends "guest data is local-only" | E-3 |
| 6 | Real hardware | | H2, budget |

Steps 1 and 2 are not started. They change working code and give users nothing by themselves, so they belong to the milestone that needs them.

**Rules that hold at every step:** Bolo proposes and the user confirms; money and messages only on the unlocked phone; AI never writes to the database; a voice is never proof of who is speaking; removing the last device leaves the app exactly as it is today.
