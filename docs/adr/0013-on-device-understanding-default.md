# ADR-13: On-device understanding by default; AI behind a build flag and one interface

- **Status:** **Proposed** (2026-12-01; reviewed 2026-12-01, still proposed: see the review section). Implemented in the working tree behind a build flag so it is reversible; needs founder review. It changes the request flow described in [docs/04 § 4.2](../04-system-architecture.md#42-request-lifecycle-kal-sokal-10-tay-rent-dite-hobe) (AI first). It does not change ADR-3 (Claude Haiku via Cloud Functions remains the chosen AI) or ADR-4 (AI proposes, user confirms, client writes).

## Context
- `parseCommand` is not deployed and won't be before M6 approval (ADR-12). Yet every sentence the router didn't know was sent to it first.
- Online, that is a wasted round trip ending in the on-device parser. Offline or on a slow network (20 s timeout), the request ended in the Inbox with "You're offline", although the on-device parser could have understood it.
- General conversation needs a model, but no provider may be added or deployed without approval. Provider-specific code must not spread through the app.

## Decision
1. Records are parsed **on the phone by default** (`OnDeviceCommandService`). The AI path (`FallbackCommandService(CloudCommandService)`) is used only in builds made with `--dart-define=BOLO_AI_BACKEND=true`, after the function is deployed with approval.
2. General conversation goes through one provider-independent interface, `ConversationalAi`. The default is `NoConversationalAi` (unavailable), so the app never fakes AI answers. Any future provider (Claude through a Cloud Function, or another one behind the same function) implements this interface. Its output is validated on the phone (`checkAiTurn`) against the same tool registry as the on-device router.
3. Questions about the user's own records are answered on the phone from local data (`query_records`), never by the model.

## Consequences
- The Inbox no longer receives new captures in default builds (existing items stay and can still be processed). With the flag on, the v1.2 behaviour returns unchanged (its tests still pass).
- Turning the AI on later is a build change, not a code change.
- The server-side quota counter is not touched by default builds (fewer anonymous-session calls).

## Review (2026-12-01): gaps and conditions before acceptance

The status stays **Proposed**. Findings refer to [docs/14 § 14.11](../14-assistant-conversation-and-voice.md#1411-architecture-and-security-review-2026-12-01).

What the review confirmed in code:
- Default builds call no AI function.
- `ConversationalAi` defaults to unavailable.
- Model proposals are validated on the phone twice (`checkAiTurn`, then `runTool`).
- Record questions are answered from local data only.

Gaps this ADR does not yet cover, to resolve before or when accepting it:
1. **The flag is not guest-aware (F4).** `BOLO_AI_BACKEND=true` would send every user's unrecognised text, guests included, to the cloud. Guest cloud AI must stay off until docs/11 § 11.5 #3 is approved, and the code must gate it.
2. **Server-side validation is only designed.** Any AI function must validate tool proposals independently (a schema from the shared tool contract plus an allow-list), *in addition to* the two client layers. The client must not trust the server either.
3. **Proposal surface (F12).** Today a model may propose any registry tool. Accepting this ADR should include an explicit AI allow-list.
4. **Reply content (F11)** can't be verified on the phone. AI text must never be presented as an action result.
5. **Context isolation (F2)** and **lock-screen sessions (F1)** must be fixed before any context is sent to a model. F1 was fixed on 2026-12-01 (a locked session starts with an empty context); F2 (account changes) is still open.
6. **Anonymous identity (F13).** The anonymous session remains a quota token only (ADR-11). Its weaknesses (unlimited new uids without App Check, churn on reinstall, accumulation in `bolo-bd`) mean a global ceiling and App Check are prerequisites. Whether to keep signing in anonymously on every start is open.
7. **Personal information.** "No records are attached" is true; "no personal data is sent" is not, because the user's own words can contain it. The consent text must say so.

Acceptance therefore means: (a) on-device by default is approved; (b) the flag stays off in distributed builds until a backend, a guest gate and items 2–6 exist.

## Update (v1.3 finalization, 2026-12-01): still Proposed

Implemented on the phone since the review:
- **F4:** the guest gate. The flag alone is not enough; guests are excluded unless `guestCloudAiApproved` is changed in code.
- **F12:** the tool allow-list (`aiProposableTools`).
- **F11:** reply validation, including rejecting completion claims.
- **F15:** context without duplicates or record answers.
- **F2:** account isolation.

Still needed before any provider: the server-side validation (item 2), a provider evaluation (docs/14 § 14.16), App Check and quotas (item 6), and the consent text (item 7). The status stays **Proposed** until the founders decide (docs/11 § 11.5 #18).
