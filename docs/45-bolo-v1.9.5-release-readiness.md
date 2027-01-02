# 45. Bolo v1.9.5: audit and release readiness

2026-12-31 to 2027-01-01. Version `1.9.5+19`, on top of `a015d5a`. Since committed and merged into `main`, not released. **Newer: docs/48.**

**Verdict: not ready to release.** The code passes its automated checks, but nothing since v1.9.2 has written results from a real phone (v1.9.4 was checked on an emulator), and sending messages and sign-out have never run on one.

## 45.1 The brief against the repository

| Reported | Found |
|---|---|
| 1.9.4+18, `main`, public 1.9.0 | Correct when the audit began. **v1.9.4 was released on 2026-12-31**, so F1–F10 affect the public version |
| `bd.bolo.bolo_app`, Android 7+, schema 4 | Correct |
| 80 capabilities: 45 / 2 / 33 | Correct, counted from the registry |
| Older accounts have no sign-out or deletion | Correct. Also: **nobody can create an account or sign in** |
| "Remote Config build 10" | The template said 14 (v1.9.0), and **18** since the v1.9.4 release. Not changed by this work. The live value was not looked up |
| Encryption prototype, 32 tests | Exists, not in the app (docs/42) |
| README outdated | It was current for v1.9.4; updated for v1.9.5 |

## 45.2 Findings

| # | Finding | Severity | State |
|---|---|---|---|
| F1 | An old account's backup silently left out its notes, income, budgets and savings | **High (data loss)** | Fixed |
| F2 | Restoring could delete: a deletion in a newer backup removed the record here, though the screen promised otherwise | **High (data loss)** | Fixed |
| F3 | "Sent" could be said when nothing was sent, and another chat could pass as the right one (docs/44) | **High** | Fixed |
| F4 | A damaged backup could put words into number columns and break a screen | Medium | Fixed: refused before writing |
| F5 | Restoring didn't say what it would replace | Medium | Fixed: counts first |
| F6 | A half-written backup could stay behind and look complete | Medium | Fixed: removed, and a finished file is read back |
| F7 | Restored reminders might not ring until the next start | Medium | Fixed |
| F8 | After an account change, alarms and the daily summary stayed with the previous owner | Medium | Fixed |
| F9 | An account that ended by itself looked like lost data | Medium | Fixed: explained |
| F10 | The permission page said nothing is uploaded; speech, weather and reply help do send something | Medium (honesty) | Fixed: details for each permission |
| F11 | No sign-out | Medium | Built; hidden in v1.9.6 until sign-in exists (docs/47) |
| F12 | No account deletion | High for Google Play | Design only 🔑 |
| F13 | Database not encrypted | Medium | Proposal only 🔑 (docs/43) |
| F14 | No sign-in, so a lost session can't be recovered in the app | High for old accounts | Open 🔑 |
| F15 | Cloud Functions don't require App Check | Low now (not deployed) | Before any deployment |
| F16 | Backups don't include the name, remembered people, settings or inbox | Low | Now said on the screen |
| F17 | A backup made while the phone's date was in the future always counts as newer | Low | Open |
| F18 | The dialog for a backup password used its text fields after throwing them away; in a debug build the page turned red. Since v1.5 | Medium | Fixed in v1.9.6 |

## 45.3 Capabilities

| Group | Count | Note |
|---|---|---|
| Available | 45 | "Available" means the code works in tests. Several still need a phone check (`CAPABILITY_MATRIX.md`) |
| Needs setup | 2 | Weather, general questions |
| Coming soon | 33 | Of these, **concept only:** Bolo Home and Plans (Premium, Business, Government) |
| Experimental | – | AI keyboard and WhatsApp reply help. Not in the registry; listed in You under devices |

No status changed.

## 45.4 Permissions

All are optional and asked for when first used. **None was added.** To take one back: You → Phone access → "Turn off in Android settings".

| Permission | Used for | When | Kept | Leaves the phone | Without it |
|---|---|---|---|---|---|
| Microphone | Talking, "Hey Bolo" | Tap, answer, hands-free | No sound | Speech may go to the recogniser's maker; keyboard dictation to your PC | Type |
| Contacts | Call or message by name | When a name is said | People you ask it to remember | No | Pick or type a number |
| Calls | Placing a call | After you confirm | No | The call | The dialer opens |
| Call log | Who called, call back, briefing | When asked | No | No | Say a name |
| SMS | Money SMS, latest SMS, alerts | When asked; each new SMS if alerts are on | Confirmed records, a number per handled SMS | No | Enter by hand |
| Calendar | Today's events, briefing | When asked | No | No | Bolo's own plan |
| Location (approximate) | Where am I, weather, sharing | When asked | No | About 10 km for weather; what you share | Say a city |
| Notification access | Reading them, reply help | When asked; each WhatsApp message if reply help is on | Only reply help's memory, encrypted | Reply help: to your PC, when asked | Read them yourself |
| Accessibility | Screen control, Send, typing | When asked; Android also reports which app is in front | No | No | Do it yourself |
| Notifications, exact alarms | Reminders | At the set time | – | No | Reminders are silent or late; Bolo says so |
| Display over apps, lock screen, brightness, silent mode, battery | Hands-free and phone settings | When used | No | No | That feature only |

**Wake word:** listens only with hands-free on, always with a notification; recognised on the phone, not recorded. If the microphone is taken away, Android refuses the service and it stops. After a restart Bolo asks for one tap. Read in the code; not checked on a phone.

## 45.5 Before a release

| # | Item | State |
|---|---|---|
| 1 | Phone matrix (docs/49) on two phones, results written down | ❌ |
| 2 | Decision A1, sign-out without sign-in (docs/47) | ✅ Hidden |
| 3 | Signed release build, update over 1.9.4 with real records | ❌ |
| 4 | Release notes and Remote Config notice | After approval |

**Also before Google Play:** SMS, call log and accessibility declarations or a build without them (docs/22 C1); account deletion in the app and on a web page; a public privacy policy; the Play data form.

## 45.6 Draft release notes

- Backups of older accounts now include their notes, income, budgets and savings. **If you have an older account, please make a new backup.**
- Restoring never deletes, and tells you first what will be replaced.
- Messages: you see the number before you confirm, and Bolo says exactly what it saw.
- You can see what every permission does, and turn it off.

## 45.7 Next

v1.9.5 on two phones first. Then E1 (encryption test app, docs/43) and `deleteMyAccount` in the emulator (docs/47). No new features until the phone results are written down.
