import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bolo_database.dart';
import '../features/migration/guest_migration.dart';
import '../firebase_options.dart';

/// Starting Bolo without ever staying on the launch screen (docs/35 § 35.3).
///
/// Records are local, so neither Firebase nor the notification plugin is
/// needed to show the app. Both get a time limit, and both are tried again
/// once the app is open.

/// Runs one start-up step that must not block the launch. Returns whether it
/// finished in time. A step that is only slow keeps running.
Future<bool> startStep(String name, Future<void> Function() run, {required Duration limit}) async {
  try {
    await run().timeout(limit);
    return true;
  } catch (e) {
    // The step and the kind of error only: messages can hold private details.
    debugPrint('Bolo start: $name not ready (${e.runtimeType})');
    return false;
  }
}

const firebaseStartLimit = Duration(seconds: 8);
const sessionRestoreLimit = Duration(seconds: 5);
const notificationStartLimit = Duration(seconds: 5);

Future<void>? _firebaseStarting;
bool _firebaseConfigured = false;

/// Starts Firebase once. Calls made meanwhile share the same attempt; after a
/// failure the next call tries again.
Future<void> startFirebase() => _firebaseStarting ??= _startFirebase().onError((Object e, StackTrace s) {
      _firebaseStarting = null;
      Error.throwWithStackTrace(e, s);
    });

Future<void> _startFirebase() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (_firebaseConfigured) return;

  // Local development against the Firebase Emulator Suite (free, no real data):
  //   flutter run --dart-define=USE_EMULATORS=true
  // 10.0.2.2 is how the Android emulator reaches your PC's localhost.
  if (const bool.fromEnvironment('USE_EMULATORS')) {
    const host = String.fromEnvironment('EMULATOR_HOST', defaultValue: '10.0.2.2');
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8085);
    FirebaseFunctions.instanceFor(region: 'asia-south1').useFunctionsEmulator(host, 5001);
  }

  // The local Drift database is the source of truth (ADR-10). Firestore's
  // cache still matters: the guest migration reads the old data from it, and
  // accounts registered before Phase 2 still use Firestore.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  _firebaseConfigured = true;
}

/// Who was signed in when Bolo was last open, as far as Firebase could say.
///
/// "Nobody" and "Firebase didn't answer" are different: only a [known]
/// session may decide where old guest data is, or that this is a guest.
class RestoredSession {
  const RestoredSession.known(this.user) : known = true;
  const RestoredSession.unknown()
      : known = false,
        user = null;

  final bool known;
  final User? user;
}

/// Starts Firebase if needed and reads the signed-in user from the phone (no
/// network). Always returns, within the two limits.
Future<RestoredSession> restoreSession({
  Future<void> Function() start = startFirebase,
  Stream<User?> Function()? changes,
  User? Function()? current,
  Duration startLimit = firebaseStartLimit,
  Duration limit = sessionRestoreLimit,
}) async {
  if (!await startStep('firebase', start, limit: startLimit)) return const RestoredSession.unknown();
  User? user;
  final answered = await startStep('session', () async {
    user = await (changes ?? FirebaseAuth.instance.authStateChanges)().first;
  }, limit: limit);
  if (answered) return RestoredSession.known(user);
  try {
    final now = (current ?? () => FirebaseAuth.instance.currentUser)();
    if (now != null) return RestoredSession.known(now);
  } catch (_) {
    // Not known.
  }
  return const RestoredSession.unknown();
}

/// Whether this phone was last used with an account. Kept so that Bolo knows
/// it even when Firebase doesn't start. Never holds the account itself.
abstract final class LastOwner {
  static const prefsKey = 'session.lastOwner';
  static const guest = 'guest';
  static const account = 'account';

  /// The account was here last time and isn't any more, without the user
  /// signing out: its records look gone, so Bolo must say what happened.
  static const lostKey = 'session.accountLost';

  static Future<void> save(SharedPreferences prefs, {required bool registered}) async {
    final value = registered ? account : guest;
    if (registered) {
      if (prefs.containsKey(lostKey)) await prefs.remove(lostKey);
    } else if (prefs.getString(prefsKey) == account) {
      await prefs.setBool(lostKey, true);
    }
    if (prefs.getString(prefsKey) != value) await prefs.setString(prefsKey, value);
  }

  /// Ask before opening the guest records: this phone may belong to an
  /// account whose records can't be reached right now.
  static bool mustAsk(RestoredSession session, SharedPreferences prefs) =>
      !session.known && prefs.getString(prefsKey) != guest;
}

/// Writes down what a [RestoredSession.known] session tells, and nothing for
/// an unknown one: the check for old guest data happens only once, so a wrong
/// "nobody" would leave those records behind for good.
Future<void> rememberSession(RestoredSession session, {required BoloDatabase db, required SharedPreferences prefs}) async {
  if (!session.known) return;
  final user = session.user;
  await LastOwner.save(prefs, registered: user != null && !user.isAnonymous);
  await GuestMigration.rememberLegacyUser(db, anonymousUid: user != null && user.isAnonymous ? user.uid : null);
}

/// Whether it is known who was signed in on this phone, asking Firebase again
/// when the launch couldn't. Only then may a new anonymous session start: it
/// could replace the one that owns the old guest data.
Future<bool> ensureSessionKnown({
  required BoloDatabase db,
  required SharedPreferences prefs,
  required bool firebaseFailed,
  required Future<RestoredSession> Function() restore,
}) async {
  if (!firebaseFailed && await db.meta(MetaKeys.legacyChecked) != null) return true;
  final session = await restore();
  await rememberSession(session, db: db, prefs: prefs);
  return session.known;
}
