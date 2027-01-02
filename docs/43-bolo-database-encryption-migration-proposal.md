# 43. Database encryption: migration proposal (v1.9.5)

**Status: proposal 🔑. Nothing in the app encrypts the database.** The app and its data were not changed. Builds on docs/40 § 40.4 and the prototype in docs/42, and replaces § 40.4 where they differ.

## 43.1 Today

| | |
|---|---|
| File | `bolo.sqlite` in the app's private folder, opened by `driftDatabase(name: 'bolo')`; plus `-wal`, `-shm`, `-journal` |
| Schema | 4. Ten record tables, the inbox, `app_meta`, two migration tables |
| Sensitive | Names of people who owe money, amounts, notes, reminder titles, unprocessed sentences |
| Protection | Android's app sandbox and the phone's own storage encryption; `allowBackup="false"` |
| Not covered | A rooted phone, a forensic copy of an unlocked phone |
| Outside the database | Preferences (user's name, remembered people, settings): also plain |
| Already encrypted | Reply-help memory and pairing token (AES-GCM, Keystore key); backups, if given a password |
| Cloud copy of old accounts | Firestore's own offline cache: a separate plain file this proposal does not touch |

## 43.2 Recommendation

**SQLite3MultipleCiphers**, switched on by one build setting (`hooks: user_defines: sqlite3: source: sqlite3mc`), as in the prototype: ChaCha20-Poly1305, no schema change, no permission, about 0.3 MB more per processor type.

| Alternative | Why not |
|---|---|
| SQLCipher | Works, but its Flutter package is no longer what drift recommends |
| Encrypting single fields | Breaks searching and sorting; easy to miss one |
| Nothing, rely on Android | Honest option. App lock and phone encryption cover the common cases |

## 43.3 Keys

- 32 random bytes, made on the phone, wrapped by an AES-GCM key that stays in the Android Keystore. The wrapped copy is a private file.
- **Not from a PIN**, and **no "user must be present" rule**: reminders must work after a restart, and a changed fingerprint would destroy the data.
- **Rotation:** only the wrapping key is rotated (rewrap 32 bytes, keep the old wrapped file until the new one is read back). Re-encrypting the database itself is not planned.
- **Recovery: none.** If the Keystore loses the key, the file can't be read by anyone. Only a backup helps. This risk does not exist today and is the main cost of the change.
- Never logged, uploaded or put in a backup. SQLite's own error messages can contain the key, so only codes may be logged.
- **App lock** stays separate: it hides, this encrypts. Neither weakens the other.

## 43.4 Moving existing users

One path for guests and old accounts: the whole file moves, and `owner_scope` is copied as it is, so nobody's data changes owner.

1. Get the key, or make one and read it back. No key: stay with the plain file.
2. Check free space (at least twice the file) and run `integrity_check` on the plain file.
3. Copy with `VACUUM INTO` straight into `bolo.enc.tmp`.
4. Reopen the copy with the key; compare the schema version, every definition and every row.
5. Rename to `bolo.enc.sqlite`. **The only step that changes anything.**
6. Keep the plain file through two more good starts, then check again and delete it.

Before step 1, existing users are offered a backup. They can say "later"; they are not forced.

## 43.5 When something fails

| Failure | Result |
|---|---|
| Anything before step 5 (no space, app killed, damaged copy) | Plain file is still the live one; the half-made file is thrown away at the next start |
| Encrypted file can't be opened later | A `locked` screen with "try again" and "restore a backup". Never an empty Bolo, never a new key, never a silent return to the older plain copy |
| Cipher missing from a build | Refuse to open. Plain SQLite ignores the key silently and would write a readable file |

## 43.6 Rollback limits

- **Before step 6:** possible, but entries made since step 5 exist only in the encrypted file.
- **After step 6:** impossible. An older Bolo doesn't know the new file and would start **empty** (the data would still be there, unseen). Once released, this code can never be removed, and the minimum version in Remote Config must be raised first.
- Deleted plain files can leave traces in flash storage.

## 43.7 Backups

The format does not change. Old backups restore into an encrypted database and the other way round (tested in the prototype). An unprotected backup file stays readable by anyone.

## 43.8 Evidence and gaps

The prototype's 32 tests passed on 2026-12-30 on Linux (docs/42; not run again for v1.9.5), including 60 random kills. Cost there: 143 ms once for 12,000 records; saving goes from 2.0 to 3.7 ms.

**Not known:** anything on a phone; the Keystore part (not written); the `locked` screen (not designed); battery loss during step 5.

## 43.9 Tests needed before any user gets it

- Keystore: after a restart, an update, a changed PIN or fingerprint, and a removed screen lock.
- Schemas 1–4 with realistic sizes; kill at every step; full storage; wrong and missing key; missing cipher.
- Android 7, 10, 13 and 17, one slow phone. Limits set beforehand; suggested: under 2 s for 12,000 records, start-up under 100 ms slower.
- Update over v1.9.4 and v1.9.5 with real-looking records; restore from old backups.
- Search the files for known text.

## 43.10 Steps, each with its own approval 🔑

| Step | What | Risk to users |
|---|---|---|
| E1 | Keystore part, and a separate test app (own application ID, made-up records) on 2–3 phones | None |
| E2 | `locked` screen and backup offer, designed and tested | None |
| E3 | New installs only | New users only |
| E4 | Existing users, a small share first, with a stop switch | Their only copy |

**v1.9.6: the E1 app exists and passes on an emulator; phones are missing (docs/42 § 42.7).**

**Recommended now: E1 only.** Decide E3 and E4 on its results.
