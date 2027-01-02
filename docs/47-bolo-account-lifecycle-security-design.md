# 47. Accounts: sign-out, deletion and recovery (v1.9.5)

(Planned as docs/42, which was already the encryption prototype.)

## 47.1 Who has an account

Nobody can create one or sign in with the current app. Three kinds of user exist:

| Kind | Identity | Records |
|---|---|---|
| Guest | Nothing needed. Firebase also gives an anonymous ID | On the phone, `owner_scope = device:<id>` |
| Early guest | The same; early records were copied to the phone | On the phone. The old Firestore copy still exists |
| Old account (email linked in the first version) | Firebase email account | Reminders, tasks, expenses, debts: Firestore. Notes, income, payment history, budgets, savings: on the phone, `account:<uid>` |

How many old accounts exist was not checked: that means looking at production.

## 47.2 Sign-out: implemented, hidden since v1.9.6

**The button is not shown** (A1). What follows is how it works when switched on.

You → App and account. Code: `features/auth/account_session.dart`, `features/settings/account_card.dart`.

1. Phone and Bolo must be unlocked.
2. The dialog says what happens. The button works only after ticking "I can't sign in again with this version".
3. Wait up to 10 s until all changes have reached Firestore. If not: stop, still signed in.
4. Switch off the account's alarms and the daily summary.
5. Sign out of Firebase and check that it happened. If not: alarms are set again, still signed in.

**Interrupted:** closed during 3 or 4, the user is still signed in and the next start sets the alarms again. Closed after 5, they are signed out.

**Afterwards:** Bolo shows the guest's records. The account's are neither deleted nor shown. Another account would have its own `owner_scope`, so it can't see them either. The open conversation and cards are forgotten.

⚠️ **There is no way back in this version.** The project's rule (docs/13, ADR-11) keeps sign-in out until the guest migration is finished. Founder decision A1 below.

**Left on the phone** (tested in v1.9.6, docs/48 § 48.6)**:** Firestore's own offline copy of the account (private storage, no screen shows it); the name, settings and people Bolo remembers, which belong to the phone.

## 47.3 An account that disappears by itself

If a session ends without a sign-out, Bolo used to show an empty guest screen without a word. Now You explains that nothing was deleted. If Firebase can't be reached at launch, Bolo asks first, as before.

## 47.4 Deleting an account: designed, not built 🔑

The app says plainly that it can't do this yet. Why the phone must not do it alone: it could stop halfway, the rules forbid deleting `users/{uid}`, `usage/{uid}` is closed to it, and records of another device would be missed.

**Proposed function `deleteMyAccount`** (callable, asia-south1):

| Step | Detail |
|---|---|
| Check | Signed in, not anonymous, App Check, signed in again within 5 minutes (`auth_time`) |
| Target | Only `request.auth.uid`. An ID sent by the app is never accepted |
| Mark | `deletions/{hash of uid}`: started, no email or records |
| Delete | `recursiveDelete(users/{uid})`, then `usage/{uid}`, then the login, **last** |
| Repeat | Every step can run again. If it stops, the login still exists and the user can retry; a daily job finishes marked ones |
| Log | Counts and error codes only |

**In the app:** warn → offer a backup (and, new, an export of the Firestore records) → password again → type DELETE → delete → sign out → ask separately about the records on this phone. Offline: refused before anything starts. An error says what is known: "not finished, try again".

**Data:** Firestore records, quota and login are deleted for good. Backup files and the PC keyboard's data are the user's own. Google's own backups expire on Google's schedule; check before writing the privacy text.

**Needs:** Blaze plan, App Check, a deployment, rules for `deletions`, and sign-in again. Tests: emulator only, including a stop after each step, another user's data, an old login, an anonymous user.

Google Play also asks for a web page where deletion can be requested.

**Prototype (v1.9.6), emulator only:** `prototypes/account_deletion/`, 20 tests against the Firebase emulators with a `demo-` project. It is the deletion logic, **not a service**: no callable wrapper, App Check, app screen, scheduled job or web page. It changes the design in two places:

- **The marker must keep the uid until everything is finished.** With only a hash the daily job can't continue a stopped deletion. Afterwards only the hash stays.
- **A second sweep at least 65 minutes later is needed.** An old login token stays valid for up to an hour, and the present rules let another phone write again after the deletion.

## 47.5 Recovery

| Situation | Now | Later 🔑 |
|---|---|---|
| Forgotten password | No screen | Reset email, with the same answer whether or not the address exists |
| Sensitive action | – | Password again |
| Network failure | Nothing changes, and Bolo says so | Same |
| Change of account | Not possible | Sign out first; keep, import or separate is the user's choice (docs/13) |
| Same email, other login | Never merged | Never merged |

## 47.6 Decisions 🔑

| # | Question | Recommendation |
|---|---|---|
| A1 | Ship sign-out before sign-in exists? | **Decided 2027-01-02: hidden** until sign-in exists (`signOutOffered`, docs/48 § 48.5) |
| A2 | Build `deleteMyAccount` and test it in the emulator, without deploying? | Logic done in v1.9.6; the service around it is not |
| A3 | Deploy it (needs Blaze)? | With registered sync |
| A4 | Early guests' old Firestore copies | Decide a date after the migration is finished (docs/13) |
| A5 | Clear Firestore's offline copy on sign-out? | Yes, at the next start and only if everything was saved first (docs/48 § 48.6) |
