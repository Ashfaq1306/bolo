# 40. Bolo v1.9.2: security and privacy review

2026-12-30, by reading the code and running automated tests. Not an outside audit, and not checked on a phone.

## 40.1 Findings

| # | Finding | Severity | State |
|---|---|---|---|
| S1 | The database is not encrypted by Bolo. Android's sandbox protects it and `allowBackup` is off; a rooted phone or a forensic copy of an unlocked phone can read it | Medium | **Proposal, § 40.4** |
| S2 | Anyone holding the unlocked phone could open Bolo and see money and notes | Medium | **Fixed:** optional app lock, § 40.3 |
| S3 | The privacy text didn't say that speech goes through the phone's recogniser (usually Google's), which may use its maker's servers | Medium (honesty) | **Fixed:** said on the privacy page |
| S4 | The README said guest data "lives in your account" | Low (honesty) | **Fixed:** it is on the phone only |
| S5 | A backup saved without a password can be read by anyone with the file | Medium | Said on the page; a password stays the user's choice |
| S6 | Records of very early guests were copied to the phone; the old Firestore copy was never deleted | Medium | Said on the page. Deleting it is a founder decision (docs/13) |
| S7 | Reminder notifications show titles on the lock screen, also with app lock on | Low | **Fixed in v1.9.3:** they can be hidden (You → Notifications) |
| S8 | There is no sign-out or account-deletion control for the old registered accounts | Medium | Sign-out: **v1.9.5**. Deletion: designed, not built (docs/47). Google Play requires account deletion for apps with accounts |
| S9 | The AI keyboard's PC link may use plain HTTP on the home network | Medium | Unchanged, known (docs/17) |

Unchanged and checked by existing tests: AI and voice only propose; money needs Confirm; every save checks the lock again; OTP, PIN and card text is dropped; no user text in logs.

## 40.2 Where data is

| Data | Place | Leaves the phone |
|---|---|---|
| Guest records, notes, income, budgets, savings | `bolo.sqlite`, private app folder | No |
| Reminders, tasks, expenses, debts of an old registered account | Firestore, encrypted by Google but **not** end to end | Yes |
| Voice | Phone's speech recogniser. Bolo keeps none | Possibly, to its maker |
| "Hey Bolo" listening | On the phone, not recorded | No |
| Weather, Wikipedia | City position or topic, after consent | Yes |
| Launch | Random Firebase id; Remote Config check for a new version | Yes, no records |
| AI | No provider connected | No |

## 40.3 App lock (implemented, off by default)

- You → Privacy and data → **Lock Bolo**. Android's own screen asks for fingerprint, face, PIN or pattern (`createConfirmDeviceCredentialIntent`). Bolo never sees it, has no PIN of its own and **needs no new permission**. The API is deprecated but works on every version Bolo supports.
- Locks at every start and after 0, 1, 5 or 30 minutes away. Setting the clock back locks it.
- `unlockCheckProvider` and `ensureOwner` check the phone **and** Bolo, so records, answers, messages and calls are refused while it is locked. Torch, timer and similar still work by voice. Default from the approved plan; blocking everything instead is a small change.
- No usable answer from Android means locked. If the phone's screen lock was removed, Bolo opens: staying shut would lose the owner's records, and removing it needs the phone's PIN.
- Recent apps: Android 13+ hides only that picture. Before 13, screenshots of Bolo are blocked too.
- **Limits:** it hides, it doesn't encrypt. Reminder notifications, the keyboard and reply help are not covered.

## 40.4 Proposal: encrypt the database 🔑

**Prototype done on test copies (2026-12-30): results and a simpler design in docs/42.**

**Not in the app. It changes how every user's only copy is stored, so it needs your approval.**

1. **Today.** Drift 2 on SQLite, schema 4, one file opened by `driftDatabase(name: 'bolo')`. No key. The file is never wiped automatically when it can't be opened.
2. **What needs protecting.** Notes, debts with people's names, expenses, income, savings, reminders, inbox sentences. Also SQLite's `-wal`, `-shm` and temporary files, and preferences holding the user's name and memory (outside the database, so a separate step).
3. **Recommended.** SQLite3MultipleCiphers through the `sqlite3` 3.x build hook (`source: sqlite3mc`), which drift's documentation now describes; it says `sqlcipher_flutter_libs` is no longer needed. No schema change, but a new native library in the APK. Check at run time that the cipher is really present, or an unencrypted file would go unnoticed.
4. **Keys.** 32 random bytes made on the phone, wrapped by an AES-GCM key in the Android Keystore, stored in a private file. Not derived from a PIN, never logged or uploaded. No "user must be present" requirement on the key: reminders must work after a restart, and changing a fingerprint would destroy the data.
5. **Existing users.** Before opening: check free space → copy to a new file while no connection is open → encrypt the copy → reopen it with the key, run `integrity_check`, compare the row count of every table → swap names → keep the old file until two later launches succeed, then delete it. A journal records each step so a killed app continues or starts again. SQLite3MultipleCiphers refuses `rekey` in WAL mode because it can corrupt the file: leave WAL first.
6. **Backups.** The backup is a separate file of records, so its format doesn't change; old backups restore into an encrypted database and the reverse. The key is never in a backup. Restoring stays "adds and updates, never deletes".
7. **If it fails.** Any failed check: keep using the old file, say nothing was lost, try again at a later launch. Key lost (Keystore fault, phone reset): the data **can't** be recovered; show that plainly and offer restore, never an empty app.
8. **Avoiding loss.** Ask for a backup before migrating; start with new installs only, then a small share of existing ones; a stop switch in Remote Config. Losing data is worse than the risk being fixed.
9. **Tests.** Every schema 1–4 file with real shapes; kill at each step; full disk; wrong key; missing cipher; a search of the file for known text; speed on a low-end phone; Android 7 to 17; updating over v1.9.1.

**Recommendation:** approve a prototype on copies of test databases first, then decide on users. App lock and the phone's own encryption cover the common cases meanwhile.

Sources: [drift: encryption](https://drift.simonbinder.eu/platforms/encryption), [SQLite3MultipleCiphers](https://utelle.github.io/SQLite3MultipleCiphers), [its change log](https://github.com/psarna/SQLite3MultipleCiphers/blob/main/CHANGELOG.md) (a fork's copy; confirm against the version used).

## 40.5 Crash reporting: options 🔑

Nothing is installed or sent today.

| Option | For | Against |
|---|---|---|
| **A. Report on the phone, shared by the user** (recommended first) | No service, no new data collection | Only what people choose to send |
| B. Firebase Crashlytics | Free, already on Firebase | Device data goes to Google; consent, privacy text and Play data form needed |
| C. Sentry | Better filtering, can be self-hosted | A new company or a server to run |

Any of them: off until the user agrees; error types and stack traces only; never messages that could contain records, names or speech.
