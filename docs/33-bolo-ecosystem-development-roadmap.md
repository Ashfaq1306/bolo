# 33. Ecosystem development roadmap (2026-12-29)

**Status: proposal.** Order and gates, **no dates and no costs**: team capacity, budget and measured speech quality aren't known. Complexity is relative: S, M, L, XL. 🔑 marks work that needs founder approval first.

**This is the working roadmap** (founder's decision, 2026-12-30). `asset/bolo_ai_assistant_blueprint.pdf` is a vision document: it approves nothing, and where it differs from this file, `CLAUDE.md` or the ADRs, those win. Its prompts aren't to be run as written (they include saving records without a tap, private phone data for the cloud AI, and voice match for personal data).

## 33.1 The short version

1. Make the phone app excellent and prove it on real phones.
2. Prove the device idea in software, free of charge.
3. Buy one kit and measure Bangla across a room.
4. Only then spend on backend, accounts and hardware design.

**The critical path is accounts and sync, not the speaker.** The local link (docs/31) lets device work start without waiting for them.

```
 R1 Mobile UI ──► R2 Reliability on phones (G0) ──► R3 Backend, accounts, sync 🔑 ──► R8 Remote access, handoff
                         │                                                                 ▲
                         └──► R4 bolo_core + link simulator ──► R5 One kit 🔑 ──► R6 Device software ──► R7 Security
                                      (H0, H1)                    (H2)               (H3)             │
                                                                               R9 Smart home ◄────────┤
                                                                               R10 Commercial 🔑 ◄────┘
```

## 33.2 Releases

### R1. Mobile UI/UX transformation: M
- **Contents:** docs/32: tokens, Bolo's face and ribbon, Home, voice, You, Bolo Home concept page.
- **Depends on:** nothing.
- **Done when:** analyzer clean, all tests pass, checked on two real phones in both themes and languages.
- **Risk:** a visual change hides a working feature. Tests and a feature-by-feature walk-through.

### R2. Mobile assistant reliability: L
- **Started 2026-12-30:** Bolo no longer waits without limit for Firebase or notifications at launch (docs/35 § 35.3). Not yet run on a phone.
- **Contents:** Phase 0 phone validation (G0); independent held-out set 11 (G1); **measure Bangla speech** (docs/08); first-run sample request; crash reporting choice 🔑.
- **Depends on:** R1, two or more phones, people who agree to be recorded for testing.
- **Done when:** written phone results, no data-loss or lock-screen failure, a known word error rate.
- **Risk:** Android's recognizer may be too weak for Bangla. That result decides R3's speech budget.

### R3. Backend, accounts and sync: XL 🔑
- **Contents:** production Firebase project; guest migration shipped (docs/13); sign-up and sign-in; sync for tasks and reminders first; gateway; one evaluated AI provider with hard spending limits; App Check.
- **Depends on:** R2; approvals for billing, deployment, rules and migration; privacy policy.
- **Done when:** two phones stay in step through offline edits, conflicts are tested, a restore drill passes.
- **Risk:** data loss or an unexpected bill. Backups, staged rollout, caps.

### R4. Device foundation in software: M
- **Contents:** extract `bolo_core`; `bolo_link` protocol; pairing; a PC simulator; the app's device screens connected to it behind a build flag.
- **Depends on:** R1. An ADR for sharing guest items (E-3) 🔑.
- **Done when:** gates H0 and H1 pass.
- **Risk:** the extraction disturbs the parser. Move without changing; every evaluation set must score the same.

### R5. Hardware prototype: M 🔑
- **Contents:** one Raspberry Pi 5 kit with an echo-cancelling microphone array, mute switch, ribbon light.
- **Depends on:** R4 and a budget.
- **Done when:** gate H2, with thresholds agreed **before** measuring.
- **Risk:** poor far-field Bangla. Then stop and stay with the phone.

### R6. Device software: L
- **Contents:** wake word, audio, speech in and out, offline timers and reminders, health, signed updates.
- **Depends on:** R5; a natural Bangla voice that can run on Linux or through the gateway.
- **Done when:** gate H3, two weeks in five or more homes.
- **Risk:** false wakes from the everyday word "bolo"; no good voice under an acceptable licence.

### R7. Secure device communication: L
- **Contents:** hardware-held keys, revoke and reset, update signing, attack tests from docs/31 § 31.11, outside review.
- **Depends on:** R4; runs alongside R6. **No home trial before revoke, reset and encrypted storage work.**
- **Done when:** every threat in the table has a passing test or a written, accepted risk.

### R8. Conversation synchronization and remote access: L 🔑
- **Contents:** handoff over the local link first; then through the gateway, end-to-end encrypted; several devices.
- **Depends on:** R3, R6, R7.
- **Done when:** no duplicate saves with dropped, repeated and late messages; private turns never move.

### R9. Smart-home integrations: L
- **Contents:** lights and plugs through Matter or Home Assistant. No locks, doors or gas in the first version.
- **Depends on:** R7, and evidence that users ask for it.

### R10. Commercial preparation: XL 🔑
- **Contents:** production hardware partner, BTRC and safety approvals, trademark, warranty and support, manufacturing tests, pricing.
- **Depends on:** gate H3 and willingness-to-pay evidence.

## 33.3 Testing by release

| Release | Automated | People and devices |
|---|---|---|
| R1 | Widget, contrast, 2× text, reduced motion | Two phones, TalkBack |
| R2 | Existing sets, set 11 | Scripted phone checklist, recorded speech |
| R3 | Rules, conflict and migration tests | Two phones, one account |
| R4 | Protocol, replay, wrong code; parser parity | Phone and PC |
| R5–R6 | Audio regression clips | 10+ speakers at 1, 3 and 5 m |
| R7–R8 | Attack tests, message loss | Outside reviewer |

## 33.4 Biggest risks

| Risk | Answer |
|---|---|
| A small team builds two products at once | One release at a time; the device track is software only until H1 |
| Bangla speech isn't good enough | Measured in R2, before buying anything |
| Cost of AI and speech grows with use | Rules on the device first; caps per user and in total |
| Privacy incident with a home microphone | Hardware mute, nothing shared by default, no stored audio |
| Large companies improve their Bangla | Win on local detail, trust and Banglish, not on size |
| Play policy blocks the app | Decide docs/22 C1 before a store release |

## 33.5 For the January start

1. Phone testing of the current build on at least two phones.
2. Decisions E-1 to E-3 and E-5 (docs/31 § 31.14).
3. An independent author for held-out set 11.
4. A consented Bangla speech recording plan.
5. Trademark check for "Bolo" and "Bolo Home".

**Not in January:** custom hardware, cloud deployment, smart-home features, subscriptions.
