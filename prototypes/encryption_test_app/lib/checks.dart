import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bolo_db_encryption_prototype/encrypted_store.dart';
import 'package:bolo_db_encryption_prototype/test_copies.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'phone_vault.dart';

Future<EncryptedStore> storeIn(Directory dir, String name, {int keepPlainFor = 2, void Function(String)? onStep}) async {
  final probe = File(p.join(dir.path, 'bolo.enc.sqlite'));
  return EncryptedStore(dir, await PhoneVault.load(name, mayCreate: !probe.existsSync()), keepPlainFor: keepPlainFor, onStep: onStep);
}

Database openKeyed(OpenedStore s) {
  final db = sqlite3.open(s.file.path);
  EncryptedStore.unlock(db, s.key!);
  return db;
}

Map<String, String> printOf(OpenedStore s) {
  final db = openKeyed(s);
  try {
    return fingerprint(db);
  } finally {
    db.close();
  }
}

bool same(Map<String, String> a, Map<String, String> b) => jsonEncode(a) == jsonEncode(b);

/// Every row of every table as JSON (made-up records).
String exportAll(Database db) => jsonEncode({
      'version': db.userVersion,
      'schema': [
        for (final r in db.select("SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY type = 'table' DESC, name")) r['sql'],
      ],
      'rows': {
        for (final t in db.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'"))
          t['name'] as String: [for (final r in db.select('SELECT * FROM "${t['name']}"')) Map.of(r)],
      },
    });

/// Into an empty database, all or nothing.
void importAll(Database db, String text) {
  final all = jsonDecode(text) as Map<String, Object?>;
  db.execute('BEGIN');
  try {
    for (final sql in all['schema']! as List) {
      db.execute(sql as String);
    }
    for (final MapEntry(key: table, value: rows) in (all['rows']! as Map<String, Object?>).entries) {
      for (final r in (rows! as List).cast<Map<String, Object?>>()) {
        db.execute('INSERT INTO "$table" (${r.keys.map((k) => '"$k"').join(', ')}) VALUES (${List.filled(r.length, '?').join(', ')})', r.values.toList());
      }
    }
    db.userVersion = all['version']! as int;
    db.execute('COMMIT');
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}

/// Runs in its own folder with its own key, so it never touches the records
/// that are kept to see whether they survive a restart.
Future<List<(String, bool, String)>> runChecks(Directory base, String fixture) async {
  final out = <(String, bool, String)>[];
  final dir = Directory(p.join(base.path, 'checks'));
  const name = 'checks';

  Future<void> fresh() async {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    await phone.invokeMethod<void>('forget', {'name': name});
  }

  Future<OpenedStore> filled() async {
    await fresh();
    makePlain(File(p.join(dir.path, 'bolo.sqlite')), fixture, 3);
    return (await storeIn(dir, name)).open();
  }

  Future<void> check(String what, Future<(bool, String)> Function() run) async {
    try {
      final (ok, note) = await run();
      out.add((what, ok, note));
    } catch (e) {
      out.add((what, false, '${e.runtimeType}')); // never the message: it can hold the key
    }
  }

  await check('Key is made, wrapped and read back', () async {
    await fresh();
    final key = (await PhoneVault.load(name, mayCreate: true)).read()!;
    final again = (await PhoneVault.load(name, mayCreate: false)).read();
    final raw = File(p.join(base.path, '$name.key')).readAsBytesSync();
    final bare = Uint8List.fromList([for (var i = 0; i < 64; i += 2) int.parse(key.substring(i, i + 2), radix: 16)]);
    final hidden = !latin1.decode(raw).contains(latin1.decode(bare)) && !latin1.decode(raw).contains(key);
    return (again == key && hidden, '${await phone.invokeMethod<String>('where', {'name': name})}');
  });

  await check('Plain database becomes encrypted, every row the same', () async {
    await fresh();
    final plain = File(p.join(dir.path, 'bolo.sqlite'));
    makePlain(plain, fixture, 3);
    final db = sqlite3.open(plain.path);
    final before = fingerprint(db);
    db.close();
    final s = (await storeIn(dir, name)).open();
    return (s.state == StoreState.encrypted && same(before, printOf(s)), s.problem ?? '');
  });

  await check('No record can be read in the files', () async {
    final s = await filled();
    final text = utf8.encode(secretText);
    bool has(File f) => latin1.decode(f.readAsBytesSync()).contains(latin1.decode(text));
    final plainHasIt = has(File(p.join(dir.path, 'bolo.sqlite'))); // the search itself works
    final others = dir.listSync().whereType<File>().where((f) => p.basename(f.path) != 'bolo.sqlite');
    return (plainHasIt && s.state == StoreState.encrypted && !others.any(has), '${others.length} files');
  });

  await check('The plain file is deleted after good starts, nothing lost', () async {
    final before = printOf(await filled());
    OpenedStore? s;
    for (var i = 0; i < 4; i++) {
      s = (await storeIn(dir, name)).open();
    }
    return (!File(p.join(dir.path, 'bolo.sqlite')).existsSync() && same(before, printOf(s!)), '');
  });

  Future<void> locked(String what, Future<void> Function(File encrypted) harm, {String? why}) => check(what, () async {
        final s = await filled();
        await harm(s.file);
        final bytes = s.file.readAsBytesSync();
        final after = (await storeIn(dir, name)).open();
        final kept = base64Encode(bytes) == base64Encode(s.file.readAsBytesSync());
        return (after.state == StoreState.locked && kept && (why == null || after.problem == why), after.problem ?? '');
      });

  await locked('Keystore lost its key: locked, file kept', (_) async => phone.invokeMethod<void>('loseKeystoreKey', {'name': name}), why: 'key-unavailable');
  await locked('Key file gone: locked, no new key made', (_) async => File(p.join(base.path, '$name.key')).deleteSync(), why: 'key-missing');
  await locked('Another key: locked, file kept', (_) => phone.invokeMethod<void>('write', {'name': name, 'key': '0' * 64}));
  await locked('Key file damaged: locked', (_) async {
    final f = File(p.join(base.path, '$name.key'));
    final b = f.readAsBytesSync();
    b[b.length - 1] ^= 1;
    f.writeAsBytesSync(b, flush: true);
  }, why: 'key-unavailable');
  await locked('Start of the database damaged: locked', (f) async {
    final b = f.readAsBytesSync();
    b.setRange(0, 200, List.filled(200, 7));
    f.writeAsBytesSync(b, flush: true);
  });

  await check('One changed byte in the middle is noticed', () async {
    final s = await filled();
    final b = s.file.readAsBytesSync();
    b[b.length ~/ 2] ^= 1;
    s.file.writeAsBytesSync(b, flush: true);
    final after = (await storeIn(dir, name)).open();
    if (after.state == StoreState.locked) return (true, 'locked when opening');
    try {
      printOf(after);
      return (false, 'read without an error');
    } on SqliteException catch (e) {
      return (true, 'opens; sqlite-${e.resultCode} when reading');
    }
  });

  await check('Backup restored under a new key, every row the same', () async {
    final s = await filled();
    final before = printOf(s);
    final db = openKeyed(s);
    final text = exportAll(db);
    db.close();
    final oldKey = s.key;
    await fresh();
    final target = (await storeIn(dir, name)).open();
    final into = openKeyed(target);
    importAll(into, text);
    into.close();
    return (target.key != oldKey && same(before, printOf(target)), '');
  });

  await fresh();
  return out;
}

/// Plain against encrypted on this phone. Middle of nine tries.
Future<List<String>> measure(Directory base, String fixture) async {
  final out = <String>[];
  for (final rows in [100, 1000]) {
    final dir = Directory(p.join(base.path, 'speed'));
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    await phone.invokeMethod<void>('forget', {'name': 'speed'});
    final plain = File(p.join(dir.path, 'bolo.sqlite'));
    makePlain(plain, fixture, 3, rows: rows);
    final t = sqlite3.open(plain.path);
    final n = rows * t.select("SELECT name FROM sqlite_master WHERE type = 'table'").length;
    t.close();

    final keyWatch = Stopwatch()..start();
    final store = await storeIn(dir, 'speed', keepPlainFor: 1000);
    keyWatch.stop();
    final w = Stopwatch()..start();
    final s = store.open();
    w.stop();
    if (s.state != StoreState.encrypted) return ['speed: ${s.problem}'];

    double ms(void Function() f) {
      final all = [for (var i = 0; i < 9; i++) _time(f)]..sort();
      return all[4] / 1000;
    }

    Database open(bool enc) {
      final db = sqlite3.open(enc ? s.file.path : plain.path);
      if (enc) EncryptedStore.unlock(db, s.key!);
      return db;
    }

    void read(bool enc) {
      final db = open(enc);
      db.select('SELECT * FROM expenses');
      db.select("SELECT count(*) FROM reminders WHERE title LIKE '%x%'");
      db.close();
    }

    void write(bool enc) {
      final db = open(enc);
      for (var i = 0; i < 20; i++) {
        db.execute('UPDATE expenses SET amount_minor = amount_minor + 1 WHERE id = ?', ['id-$i']);
      }
      db.close();
    }

    final again = Stopwatch()..start();
    await PhoneVault.load('speed', mayCreate: false);
    again.stop();
    String f(double v) => v.toStringAsFixed(1);
    out
      ..add('$n records (${plain.lengthSync() ~/ 1024} KB):')
      ..add('  one-time change ${w.elapsedMilliseconds} ms, first key ${keyWatch.elapsedMilliseconds} ms, key at a later start ${again.elapsedMilliseconds} ms')
      ..add('  open and read: plain ${f(ms(() => read(false)))} ms, encrypted ${f(ms(() => read(true)))} ms')
      ..add('  20 saves: plain ${f(ms(() => write(false)))} ms, encrypted ${f(ms(() => write(true)))} ms');
    dir.deleteSync(recursive: true);
  }
  await phone.invokeMethod<void>('forget', {'name': 'speed'});
  return out;
}

int _time(void Function() f) {
  final w = Stopwatch()..start();
  f();
  return w.elapsedMicroseconds;
}
