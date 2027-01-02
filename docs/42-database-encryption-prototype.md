# 42. Database encryption prototype (2026-12-30)

**Status: prototype, not in the app.** The founder approved a prototype on test copies (docs/40 § 40.4). Code: `prototypes/db_encryption/`. It used made-up records only. Putting it in Bolo needs a separate approval 🔑.

**Result: it works on a computer.** Nothing was lost in any test. It hasn't run on a phone, and the Android Keystore part isn't written.

## 42.1 How it works

| File | Meaning |
|---|---|
| `bolo.sqlite` | Today's plain database; live until the encrypted one exists |
| `bolo.enc.tmp` | Unfinished work; thrown away at the next start |
| `bolo.enc.sqlite` | Once it exists, this is the live database |

1. Get the key, or make one and read it back.
2. Check the plain file. Copy it with `VACUUM INTO` straight into an encrypted file, so no second plain copy is written.
3. Open the copy with the key: `integrity_check`, schema version, every definition and every row compared.
4. Rename `.tmp` to the live name. This is the only step that changes anything.
5. After two more good starts and one more check, delete the plain file.

**Changed from docs/40:** no swapping of names and no journal. The plain file is never moved or rewritten, and the files themselves say which state applies. Row contents are compared, not only counts.

If anything fails before step 4, Bolo carries on with the plain file. If the encrypted file can't be opened later, the state is `locked`: no empty database, no new key, and no silent return to the older copy.

## 42.2 What was tested

32 tests, all passed (Linux, SQLite 3.53.4 with SQLite3MultipleCiphers 2.5.0, ChaCha20-Poly1305).

| Question | Result |
|---|---|
| Schemas 1–4 | Every row arrives; Bolo's own database class opens and upgrades the encrypted file |
| Can text be found in the files? | No, `-journal` and `-wal` included |
| Killed (SIGKILL) at each step and at 60 random moments | Nothing lost; 47 of the 60 left a half-made file, which the next start cleared |
| No room to write | Stays plain, cleans up, works at the next start |
| Damaged copy, missing row, changed amount, missing index | Refused |
| Key missing, wrong, or Keystore not answering | `locked`; the file is kept |
| Left-over `-journal` or `-wal` from a crash | Finished or undone first |
| Backups | Plain to encrypted and back |
| Bolo's own 926 tests with the encrypted library | All pass (in a scratch copy) |
| APK | Builds; about 0.3 MB more per processor type; 16 KB pages OK |

**Times on this computer (a phone will be slower):**

| Records | One-time change | Open and read, plain → encrypted | 20 saves, plain → encrypted |
|---|---|---|---|
| 1,200 | 18 ms | 0.9 → 1.4 ms | 2.0 → 3.6 ms |
| 12,000 | 143 ms | 6 → 10 ms | 2.0 → 3.7 ms |
| 60,000 | 750 ms | 32 → 49 ms | 2.1 → 3.7 ms |

## 42.3 Found on the way

- **Plain SQLite ignores `PRAGMA key` silently** and writes a readable file. The code refuses to continue without the cipher.
- That check must not be asked of the locked file: every question fails there, which looks like a missing cipher. It is asked in memory.
- **SQLite's error messages can contain the key.** Only codes may be logged.

## 42.4 Not covered

- A real phone: speed, Android 7 to 17, updating over an installed version, a battery that dies (killing an app doesn't test that).
- The key in the Android Keystore. The tests keep it in an ordinary file, which protects nothing.
- What the user sees: the `locked` screen, the offer to back up first, restoring from there.
- Preferences (name, memory) and backups without a password stay readable.
- Deleted plain files can leave traces in flash storage.
- An app version without this code would not see `bolo.enc.sqlite` and would start **empty** once the plain file is gone. After release, the code can never be taken out.
- A phone whose Keystore loses the key loses its records, unless there is a backup. That risk doesn't exist today.

## 42.5 Recommendation

Next, if approved 🔑: write the Keystore part and a **separate test app** (its own application ID, made-up records) and run it on two or three real phones, one of them slow. Then decide: new installs first, existing users later and only with a backup offered.

## 42.6 Running it

```
cd prototypes/db_encryption
flutter test                                   # about 2 minutes, Linux
dart build cli -t bin/measure.dart -o build/measure
build/measure/bundle/bin/measure ../../app/test/fixtures/schema_v3.sql
```

CI doesn't run it.

## 42.7 The test app, on an emulator (v1.9.6, step E1)

`prototypes/encryption_test_app/`: a separate app (`bd.bolo.enctest`), made-up records, no internet permission, no Firebase, no Bolo code. A random key is wrapped by an AES-GCM key in the Android Keystore.

**Android 15 emulator only. Its Keystore is software; no real phone was used.**

| Question | Result |
|---|---|
| Encrypting, decrypting | Every record the same; no readable text in the files |
| Key made, wrapped, read back | Yes |
| App restart, app update, phone restart | Records still there, 5 starts |
| Keystore key lost, key file lost or damaged, another key, start of the database damaged | Locked, file kept, no new key made |
| One byte damaged in the middle | ⚠️ The database **opens**; the error comes only when that part is read. Bolo would have to handle it |
| Reinstall | Database and key are gone; a saved backup restores every record |
| Backup after the key was lost | Every record back, under a new key |

| Records | Change to encrypted | Open and read, before → after | 20 saves, before → after |
|---|---|---|---|
| 1,200 | 149 ms | 6.1 → 7.8 ms | 226 → 226 ms |
| 12,000 | 827 ms | 40 → 62 ms | 208 → 232 ms |

First key 70 to 145 ms, later about 10 ms.

**Prototype tests again:** the first two tries showed one outdated expectation (v1.9.5 ignores deletions in backups; corrected) and a 5-minute time limit on a busy computer. Without that limit, all 32 pass: killed at 60 random moments, no record lost.

**Not tested:** real phones and their Keystores, Android 7 to 14, battery loss, changing the key, Bolo's present schema 4. The phone rows are K1 to K5 in docs/49.
