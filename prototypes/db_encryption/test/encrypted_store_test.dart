// The questions docs/40 § 40.4 asks, on made-up databases only.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/backup/backup_service.dart';
import 'package:bolo_db_encryption_prototype/encrypted_store.dart';
import 'package:bolo_db_encryption_prototype/test_copies.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const _fixtures = '../../app/test/fixtures';

late Directory _dir;
late FileVault _vault;

File _f(String name) => File('${_dir.path}/$name');
File get _plain => _f('bolo.sqlite');
File get _enc => _f('bolo.enc.sqlite');

EncryptedStore _store({KeyVault? vault, void Function(String)? onStep}) =>
    EncryptedStore(_dir, vault ?? _vault, onStep: onStep);

BoloDatabase _bolo(OpenedStore s) =>
    BoloDatabase(NativeDatabase(s.file, setup: s.key == null ? null : (db) => EncryptedStore.unlock(db, s.key!)));

/// A schema-4 file made by the app's own code.
Future<void> _makeV4({int rows = 40}) async {
  final db = BoloDatabase(NativeDatabase(_plain));
  await db.select(db.budgets).get();
  await db.close();
  final raw = sqlite3.open(_plain.path);
  fill(raw, rows);
  raw.close();
}

Future<void> _make(int version, {int rows = 40}) async => version == 4
    ? _makeV4(rows: rows)
    : makePlain(_plain, '$_fixtures/schema_v$version.sql', version, rows: rows);

Map<String, String> _fingerprint(File f, {String? key}) {
  final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
  try {
    if (key != null) EncryptedStore.unlock(db, key);
    return fingerprint(db);
  } finally {
    db.close();
  }
}

bool _contains(File f, List<int> what) => latin1.decode(f.readAsBytesSync()).contains(latin1.decode(what));

/// No file except the plain original and the test key holds readable text.
void _expectNothingReadable({bool plainToo = false}) {
  for (final f in _dir.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (name == 'key' || (!plainToo && name.startsWith('bolo.sqlite'))) continue;
    for (final t in ['GOPON', secretText, 'CREATE TABLE', 'expenses', 'SQLite format 3']) {
      expect(_contains(f, utf8.encode(t)), isFalse, reason: '"$t" readable in $name');
    }
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUp(() {
    _dir = Directory.systemTemp.createTempSync('bolo_enc_test');
    _vault = FileVault(_f('key'));
  });
  tearDown(() => _dir.deleteSync(recursive: true));

  group('existing users', () {
    for (final version in [1, 2, 3, 4]) {
      test('schema $version: everything arrives, unreadable, and Bolo itself opens and upgrades it', () async {
        await _make(version);
        expect(_contains(_plain, utf8.encode(secretText)), isTrue, reason: 'the search would find it');
        final before = _fingerprint(_plain);
        final bytes = _plain.readAsBytesSync();

        final s = _store().open();
        expect((s.state, s.problem), (StoreState.encrypted, null));
        expect(_fingerprint(_enc, key: s.key), before);
        expect(_plain.readAsBytesSync(), bytes, reason: 'the original is not touched');
        _expectNothingReadable();

        final db = _bolo(s);
        expect(await db.select(db.expenses).get(), hasLength(40));
        expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, 4);
        await db.setMeta('new', 'row');
        await db.close();
        _expectNothingReadable();
        final after = _bolo(_store().open());
        expect(await after.meta('new'), 'row');
        await after.close();
      });
    }

    for (final journal in ['wal', 'delete']) {
      test('a plain file left by a crash ($journal) is finished or undone first', () async {
        final other = Directory('${_dir.path}/other')..createSync();
        final live = File('${other.path}/bolo.sqlite');
        makePlain(live, '$_fixtures/schema_v3.sql', 3, wal: journal == 'wal');
        final db = sqlite3.open(live.path)..execute('PRAGMA cache_size = 2');
        db.execute("INSERT INTO app_meta VALUES ('committed', 'yes')");
        db.execute('BEGIN');
        // More than the cache holds, so half of it is already in the file.
        for (var i = 0; i < 400; i++) {
          db.execute("INSERT INTO app_meta VALUES ('half$i', '${'x' * 500}')");
        }
        for (final f in other.listSync().whereType<File>()) {
          f.copySync('${_dir.path}/${f.uri.pathSegments.last}');
        }
        expect(_f('bolo.sqlite-${journal == 'wal' ? 'wal' : 'journal'}').lengthSync(), greaterThan(0));
        db.close();
        other.deleteSync(recursive: true);

        final s = _store().open();
        expect((s.state, s.problem), (StoreState.encrypted, null));
        final e = sqlite3.open(_enc.path);
        EncryptedStore.unlock(e, s.key!);
        expect(e.select("SELECT value FROM app_meta WHERE key = 'committed'").single.values.first, 'yes');
        expect(e.select("SELECT 1 FROM app_meta WHERE key LIKE 'half%'"), isEmpty);
        e.close();
      });
    }

    test('the plain file goes after two more good starts, not before', () async {
      await _make(4);
      for (final kept in [true, true, true, false]) {
        expect(_store().open().state, StoreState.encrypted);
        expect(_plain.existsSync(), kept);
      }
      expect(_f('bolo.enc.starts').existsSync(), isFalse);
      expect(_store().open().state, StoreState.encrypted);
      _expectNothingReadable(plainToo: true);
    });

    test('the stop switch: plain stays plain, encrypted stays usable', () async {
      await _make(4);
      expect(_store().open(mayConvert: false).state, StoreState.plain);
      expect(_enc.existsSync(), isFalse);
      _store().open();
      expect(_store().open(mayConvert: false).state, StoreState.encrypted);
    });
  });

  test('a new install is encrypted from its first byte', () async {
    final s = _store().open();
    expect(s.state, StoreState.encrypted);
    expect(_enc.lengthSync(), greaterThan(0));
    final db = _bolo(s);
    await db.setMeta('k', secretText);
    await db.close();
    expect(_plain.existsSync(), isFalse);
    _expectNothingReadable(plainToo: true);
  });

  test('the files SQLite writes beside an encrypted database are unreadable too', () async {
    await _make(4);
    final s = _store().open();
    for (final mode in ['DELETE', 'WAL']) {
      final db = sqlite3.open(_enc.path);
      EncryptedStore.unlock(db, s.key!);
      db.execute('PRAGMA journal_mode = $mode');
      db.execute('PRAGMA cache_size = 2');
      db.execute('BEGIN');
      db.execute("UPDATE expenses SET note = note || '$secretText'");
      final beside = _f('bolo.enc.sqlite-${mode == 'WAL' ? 'wal' : 'journal'}');
      expect(beside.lengthSync(), greaterThan(0));
      _expectNothingReadable();
      db.execute('ROLLBACK');
      db.close();
    }
  });

  test('a copy that lost or changed something is refused', () async {
    for (final harm in ["DELETE FROM notes WHERE id = 'id-3'", "UPDATE expenses SET amount_minor = 5 WHERE id = 'id-3'", 'DROP INDEX notes_owner_updated', 'PRAGMA user_version = 3']) {
      if (_plain.existsSync()) _plain.deleteSync();
      await _make(4);
      final s = _store(onStep: (x) {
        if (x != 'verify') return;
        final db = sqlite3.open(_f('bolo.enc.tmp').path);
        EncryptedStore.unlock(db, _vault.read()!);
        db.execute(harm);
        db.close();
      }).open();
      expect(s.state, StoreState.plain, reason: harm);
      expect(s.problem, endsWith('differ${harm.contains('INDEX') || harm.contains('PRAGMA') ? 's' : ''}'));
      expect(_enc.existsSync(), isFalse);
    }
  });

  group('cut short', () {
    // A failure at each step, in this process: the clean-up runs.
    for (final step in ['key', 'copy', 'verify', 'commit']) {
      test('an error at "$step": the plain file is used, nothing is left over, the next start succeeds', () async {
        await _make(4);
        final before = _fingerprint(_plain);
        final s = _store(onStep: (x) => x == step ? throw const StoreProblem('test') : null).open();
        expect((s.state, s.problem), (StoreState.plain, 'test'));
        expect(_enc.existsSync() || _f('bolo.enc.tmp').existsSync(), isFalse);
        final db = _bolo(s);
        expect(await db.select(db.expenses).get(), hasLength(40));
        await db.close();
        expect(_store().open().state, StoreState.encrypted);
        expect(_fingerprint(_enc, key: _vault.read()), before);
      });
    }

    group('really killed (SIGKILL)', () {
      late String exe;
      setUpAll(() {
        final r = Process.runSync('dart', ['build', 'cli', '-t', 'bin/convert.dart', '-o', 'build/cli']);
        exe = '${Directory.current.path}/build/cli/bundle/bin/convert';
        if (!File(exe).existsSync()) fail('${r.stdout}${r.stderr}');
      });

      for (final step in ['key', 'copy', 'verify', 'commit', 'committed']) {
        test('at "$step"', () async {
          await _make(3);
          final before = _fingerprint(_plain);
          final r = Process.runSync(exe, [_dir.path, step]);
          expect(r.exitCode, -9);
          expect(_enc.existsSync(), step == 'committed');
          expect(_store().open().state, StoreState.encrypted);
          expect(_fingerprint(_enc, key: _vault.read()), before);
          expect(_f('bolo.enc.tmp').existsSync(), isFalse);
        });
      }

      test('at 60 random moments', () async {
        await _make(4, rows: 1000);
        final before = _fingerprint(_plain);
        final original = _plain.readAsBytesSync();
        // How long a whole run takes here.
        final w = Stopwatch()..start();
        Process.runSync(exe, [_dir.path]);
        final whole = w.elapsedMicroseconds;
        expect(_enc.existsSync(), isTrue);
        final random = Random(42);
        var unfinished = 0, committed = 0, leftovers = 0;
        for (var i = 0; i < 60; i++) {
          for (final f in _dir.listSync().whereType<File>()) {
            f.deleteSync();
          }
          _plain.writeAsBytesSync(original);
          final child = await Process.start(exe, [_dir.path]);
          await Future<void>.delayed(Duration(microseconds: random.nextInt(whole)));
          child.kill(ProcessSignal.sigkill);
          await child.exitCode;
          if (_f('bolo.enc.tmp').existsSync()) leftovers++;
          _enc.existsSync() ? committed++ : unfinished++;
          expect(_plain.readAsBytesSync(), original);
          expect(_store().open().state, StoreState.encrypted);
          expect(_fingerprint(_enc, key: _vault.read()), before);
        }
        // ignore: avoid_print
        print('killed 60 times: $unfinished before the change ($leftovers with a half-made file), $committed after');
        expect(leftovers, greaterThan(5), reason: 'otherwise this proves little');
      }, timeout: const Timeout(Duration(minutes: 5)));

      test('no room: the system refuses to write more', () async {
        await _make(4, rows: 3000);
        final blocks = _plain.lengthSync() ~/ 1024 ~/ 2; // half of what it needs
        final r = Process.runSync('bash', ['-c', "trap '' XFSZ; ulimit -f $blocks; exec '$exe' '${_dir.path}'"]);
        expect(r.stdout, contains('plain sqlite-'), reason: '${r.stdout}${r.stderr}');
        expect(_f('bolo.enc.tmp').existsSync(), isFalse);
        expect(_store().open().state, StoreState.encrypted);
      });
    });
  });

  group('what must never look like an empty Bolo', () {
    Future<OpenedStore> after(void Function() damage, {KeyVault? vault}) async {
      await _make(4);
      _store().open();
      damage();
      final bytes = _enc.readAsBytesSync();
      final s = _store(vault: vault).open();
      expect(s.state, StoreState.locked);
      expect(s.olderPlainCopy, isTrue);
      expect(s.key, isNull);
      expect(_enc.readAsBytesSync(), bytes, reason: 'kept for recovery');
      return s;
    }

    test('the key is gone', () async {
      expect((await after(() => _f('key').deleteSync())).problem, 'key-missing');
      expect(_vault.read(), isNull, reason: 'no new key is made for an old file');
    });
    test('the wrong key', () async => expect((await after(() => _vault.write('ab' * 32))).problem, 'sqlite-26'));
    test('the Keystore does not answer', () async =>
        expect((await after(() {}, vault: _BrokenVault())).problem, 'key-unavailable'));
    test('a live file of 0 bytes', () async =>
        expect((await after(() => _enc.writeAsBytesSync([]))).problem, 'file-empty'));
    test('a damaged first page', () async => expect(
        (await after(() {
          final b = _enc.readAsBytesSync();
          b[200] ^= 1;
          _enc.writeAsBytesSync(b);
        })).problem,
        startsWith('sqlite-')));

    test('damage elsewhere is noticed before the plain file is deleted', () async {
      await _make(4, rows: 400);
      _store().open();
      final b = _enc.readAsBytesSync();
      b[b.length ~/ 2] ^= 1;
      _enc.writeAsBytesSync(b);
      for (var i = 0; i < 5; i++) {
        _store().open();
      }
      expect(_plain.existsSync(), isTrue);
    });

    test('a Keystore that fails before the change: Bolo works on, plain', () async {
      await _make(4);
      final s = _store(vault: _BrokenVault()).open();
      expect(s.state, StoreState.plain);
      expect(_enc.existsSync(), isFalse);
    });

    test('a damaged plain file is left alone', () async {
      await _make(4, rows: 400);
      final b = _plain.readAsBytesSync();
      b.fillRange(b.length ~/ 2, b.length ~/ 2 + 4096, 0xff);
      _plain.writeAsBytesSync(b);
      final s = _store().open();
      expect(s.state, StoreState.plain);
      expect(_plain.readAsBytesSync(), b);
    });
  });

  test('problems never carry the key or a path', () async {
    await _make(4);
    _store().open();
    final key = _vault.read()!;
    _vault.write('ab' * 32);
    final s = _store().open();
    expect('$s', isNot(anyOf(contains(key), contains('abab'), contains(_dir.path))));
  });

  test('backups move between plain and encrypted, both ways', () async {
    await _make(4);
    final plain = BoloDatabase(NativeDatabase(_plain));
    final fromPlain = await BackupService(plain, ownerScope: 'device:test').export();
    await plain.close();
    final enc = _bolo(_store().open());
    final fromEncrypted = await BackupService(enc, ownerScope: 'device:test').export();
    expect(fromEncrypted['tables'], fromPlain['tables']);
    await enc.close();

    for (final backup in [fromPlain, fromEncrypted]) {
      final d = Directory('${_dir.path}/new')..createSync();
      final s = backup == fromPlain
          ? EncryptedStore(d, FileVault(File('${d.path}/key'))).open()
          : OpenedStore(StoreState.plain, File('${d.path}/bolo.sqlite'));
      final db = _bolo(s);
      final service = BackupService(db, ownerScope: 'device:test');
      final r = await service.restore(service.decode(BackupService.encode(backup))!);
      // Since v1.9.5 a restore leaves out deleted records: 6 of the 40 in
      // each table are marked deleted (every 7th, see test_copies.dart).
      expect(r.added, 34 * BackupService.tables.length);
      await db.close();
      d.deleteSync(recursive: true);
    }
  });
}

class _BrokenVault implements KeyVault {
  @override
  String? read() => throw StateError('keystore');
  @override
  void write(String key) => throw StateError('keystore');
}
