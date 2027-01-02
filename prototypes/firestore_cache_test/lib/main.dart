// TEST APP (docs/48): what Firestore keeps on the phone when an account signs
// out, and what clearing it does. Emulators and made-up records only.
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

const _host = '10.0.2.2'; // this computer, seen from the Android emulator
const _secret = 'GOPON-made-up-7731';
final _log = ValueNotifier<List<String>>([]);

void say(String s) {
  debugPrint('CACHETEST $s');
  _log.value = [..._log.value, s];
}

FirebaseFirestore get db => FirebaseFirestore.instance;
FirebaseAuth get auth => FirebaseAuth.instance;

/// As in Bolo's core/startup.dart, but always the emulators.
void setUpFirestore() {
  db.useFirestoreEmulator(_host, 8185);
  db.settings = db.settings.copyWith(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MaterialApp(
    home: Scaffold(body: SafeArea(child: ValueListenableBuilder(valueListenable: _log, builder: (_, l, _) => ListView(children: [for (final s in l) Text(s)])))),
  ));
  await Firebase.initializeApp(
    options: const FirebaseOptions(apiKey: 'fake', appId: '1:1:android:1', messagingSenderId: '1', projectId: 'demo-bolo-cache'),
  );
  await auth.useAuthEmulator(_host, 9199);
  setUpFirestore();
  try {
    await run();
  } catch (e) {
    say('STOPPED: $e');
  }
  say('END');
}

final _data = Directory('/data/data/bd.bolo.cachetest');

/// Firestore's own files, and whether the made-up text can be read in them.
String cacheFiles() {
  final files = Directory('${_data.path}/databases').existsSync()
      ? [for (final f in Directory('${_data.path}/databases').listSync().whereType<File>()) if (f.path.contains('firestore')) f]
      : <File>[];
  final readable = files.any((f) => latin1.decode(f.readAsBytesSync()).contains(_secret));
  return '${files.length} files, ${files.fold(0, (a, f) => a + f.lengthSync()) ~/ 1024} KB, record text ${readable ? 'READABLE' : 'not found'}';
}

Future<String> tryIt(Future<Object?> Function() f) async {
  try {
    return 'ok ${await f().timeout(const Duration(seconds: 8))}';
  } on FirebaseException catch (e) {
    return 'refused (${e.code})';
  } catch (e) {
    return '${e.runtimeType}';
  }
}

CollectionReference<Map<String, dynamic>> notes(String uid) => db.collection('users/$uid/expenses');
Future<int> cached(String uid) async => (await notes(uid).get(const GetOptions(source: Source.cache))).size;
Future<int> onServer(String uid) async => (await notes(uid).get(const GetOptions(source: Source.server))).size;

/// An expense Bolo's real rules accept.
Map<String, Object?> expense(String note) => {
      'amountPoisha': 100, 'currency': 'BDT', 'category': 'food', 'note': note, 'spentAt': Timestamp.now(),
      'source': 'manual', 'schemaVersion': 1, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp(),
    };

Future<String> enter(String name) async {
  final email = '$name@example.test';
  try {
    return (await auth.signInWithEmailAndPassword(email: email, password: 'made-up-1')).user!.uid;
  } on FirebaseAuthException {
    return (await auth.createUserWithEmailAndPassword(email: email, password: 'made-up-1')).user!.uid;
  }
}

Future<void> run() async {
  final guest = File('${_data.path}/files/guest-records.txt');
  final marker = File('${_data.path}/files/second');
  if (marker.existsSync()) return secondStart(marker.readAsStringSync(), guest);
  guest.writeAsStringSync('guest records, not Firestore');

  say('--- 1. An account signs out');
  final alice = await enter('alice');
  for (var i = 0; i < 3; i++) {
    await notes(alice).doc('r$i').set(expense('$_secret $i'));
  }
  await db.waitForPendingWrites();
  await auth.signOut();
  say('after sign-out: ${cacheFiles()}');
  say('nobody signed in, read from the cache: ${await tryIt(() => cached(alice))}');
  say('nobody signed in, read from the server: ${await tryIt(() => onServer(alice))}');

  say('--- 2. Another account on the same phone');
  final bob = await enter('bob');
  say("bob reads alice's path from the cache: ${await tryIt(() => cached(alice))}");
  say('bob reads his own: ${await tryIt(() => cached(bob))}');

  say('--- 3. Changes made offline, then a sign-out without waiting');
  await auth.signOut();
  await enter('alice');
  await db.disableNetwork();
  notes(alice).doc('offline').set(expense('$_secret offline')).ignore();
  say('asked to wait in the same moment: ${await tryIt(() async => db.waitForPendingWrites())}');
  await Future<void>.delayed(const Duration(seconds: 1));
  say('asked to wait a second later: ${await tryIt(() async => db.waitForPendingWrites())} (right: a timeout)');
  await auth.signOut();
  await db.enableNetwork();
  await enter('bob');
  say("bob waits for pending writes (does he see alice's?): ${await tryIt(() async => db.waitForPendingWrites())}");
  await auth.signOut();
  await enter('alice');
  say('alice is back, waits: ${await tryIt(() async => db.waitForPendingWrites())}; on the server: ${await tryIt(() => onServer(alice))} (3 before, 4 with the offline one)');

  say('--- 4. Clearing while Firestore is in use');
  say('clearPersistence: ${await tryIt(() async => db.clearPersistence())}');

  say('--- 5. Sign out, terminate, clear, with one change not sent');
  await db.disableNetwork();
  notes(alice).doc('lost').set(expense('$_secret lost')).ignore();
  await Future<void>.delayed(const Duration(seconds: 1));
  final open = notes(alice).snapshots().listen((_) {}, onError: (Object e) => say('an open listener got: ${e is FirebaseException ? e.code : e.runtimeType}'), onDone: () => say('an open listener ended'));
  await auth.signOut();
  say('terminate: ${await tryIt(() async => db.terminate())}');
  say('clearPersistence: ${await tryIt(() async => db.clearPersistence())}');
  say('after clearing: ${cacheFiles()}');
  say('guest file: ${guest.existsSync() ? 'untouched' : 'GONE'}');
  say('use Firestore again without setting it up: ${await tryIt(() async => '${db.settings.host}')}');
  await open.cancel();
  marker.writeAsStringSync(alice);
  say('Now restart the app.');
}

Future<void> secondStart(String alice, File guest) async {
  say('--- 6. After a restart');
  say('guest file: ${guest.existsSync() ? 'untouched' : 'GONE'}; ${cacheFiles()}');
  say('signed in: ${auth.currentUser != null}');
  final again = await enter('alice');
  say('same account: ${again == alice}; cache: ${await tryIt(() => cached(alice))}; server: ${await tryIt(() => onServer(alice))} (4: the unsent change is lost for good)');
  say('cache after reading: ${await tryIt(() => cached(alice))}');

  say('--- 7. Clearing at the start, before Firestore is used');
  await auth.signOut();
  await db.terminate();
  say('clear: ${await tryIt(() async => db.clearPersistence())}; ${cacheFiles()}');
  setUpFirestore();
  await enter('alice');
  say('works again in the same run: ${await tryIt(() => onServer(alice))}');
}
