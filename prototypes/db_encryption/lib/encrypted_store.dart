/// PROTOTYPE (docs/42): not part of the Bolo app, for test copies only.
///
/// Decides which database file is the live one and turns a plain Bolo
/// database into an encrypted one without ever moving or rewriting the plain
/// file. Three names, no journal:
///
/// | File | Meaning |
/// |---|---|
/// | `bolo.sqlite` | The plain database, live until the encrypted one exists |
/// | `bolo.enc.tmp` | Unfinished work; thrown away at the next start |
/// | `bolo.enc.sqlite` | Its existence IS the decision: from now on this is the live one |
///
/// The only step that changes anything is the rename from `.tmp`, which the
/// file system does completely or not at all.
library;

import 'dart:convert' show latin1;
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';

/// Where the 32-byte key lives. In the app: a file wrapped by the Android
/// Keystore. Must throw when it can't tell; "no key" is a fact, not a guess.
abstract interface class KeyVault {
  /// The key as 64 hex digits, or null when there certainly is none.
  String? read();

  /// Stores [key] so that it survives a power cut.
  void write(String key);
}

enum StoreState {
  /// The encrypted database is live.
  encrypted,

  /// The plain database is still live: encrypting it failed or is off.
  plain,

  /// There is an encrypted database that can't be opened. Never replaced by
  /// an empty one, and never silently by the older plain copy.
  locked,
}

class OpenedStore {
  const OpenedStore(this.state, this.file, {this.key, this.problem, this.olderPlainCopy = false});

  final StoreState state;
  final File file;
  final String? key;

  /// A code without paths, keys or contents; safe to log.
  final String? problem;

  /// Only with [StoreState.locked]: the plain file from before is still there.
  final bool olderPlainCopy;

  @override
  String toString() => 'OpenedStore(${state.name}, problem: $problem, olderPlainCopy: $olderPlainCopy)';
}

/// Something didn't hold. [code] is safe to log.
class StoreProblem implements Exception {
  const StoreProblem(this.code);
  final String code;
  @override
  String toString() => 'StoreProblem($code)';
}

class EncryptedStore {
  EncryptedStore(this.directory, this.vault, {this.keepPlainFor = 2, this.onStep});

  final Directory directory;
  final KeyVault vault;

  /// Good starts after the change before the plain file is deleted.
  final int keepPlainFor;

  /// Called before each step (tests stop the work there).
  final void Function(String step)? onStep;

  File _f(String name) => File(p.join(directory.path, name));
  File get plain => _f('bolo.sqlite');
  File get encrypted => _f('bolo.enc.sqlite');
  File get _work => _f('bolo.enc.tmp');
  File get _starts => _f('bolo.enc.starts');

  static const _plainHeader = 'SQLite format 3\u0000';

  /// Call once per start, before anything opens the database. With
  /// [mayConvert] false (a stop switch) an existing plain database stays
  /// plain; one that is already encrypted is still opened.
  OpenedStore open({bool mayConvert = true}) {
    if (encrypted.existsSync()) return _openEncrypted();
    try {
      _deleteWork();
      if (!mayConvert) return OpenedStore(StoreState.plain, plain, problem: 'switched-off');
      final key = _keyForNewFile();
      if (plain.existsSync()) {
        _copyEncrypted(key);
      } else {
        _createEmpty(key);
      }
      _step('commit');
      _work.renameSync(encrypted.path);
      _step('committed');
      return OpenedStore(StoreState.encrypted, encrypted, key: key);
    } catch (e) {
      // After the rename the encrypted file is the live one, whatever else
      // went wrong.
      if (encrypted.existsSync()) rethrow;
      try {
        _deleteWork();
      } catch (_) {
        // Tried again at the next start.
      }
      return OpenedStore(StoreState.plain, plain, problem: _code(e));
    }
  }

  /// Prepares a connection to an encrypted file: the first statement.
  static void unlock(CommonDatabase db, String key) {
    _requireCipher();
    db.execute("PRAGMA key = 'raw:${_checked(key)}'");
    db.select('SELECT count(*) FROM sqlite_master'); // a wrong key fails here
  }

  // -------------------------------------------------------------------------

  OpenedStore _openEncrypted() {
    OpenedStore locked(String why) =>
        OpenedStore(StoreState.locked, encrypted, problem: why, olderPlainCopy: plain.existsSync());
    final String? key;
    try {
      key = vault.read();
    } catch (_) {
      return locked('key-unavailable');
    }
    if (key == null) return locked('key-missing');
    if (encrypted.lengthSync() == 0) return locked('file-empty');
    try {
      final db = sqlite3.open(encrypted.path, mode: OpenMode.readWrite);
      try {
        unlock(db, key);
      } finally {
        db.close();
      }
    } catch (e) {
      return locked(_code(e));
    }
    _retirePlain(key);
    return OpenedStore(StoreState.encrypted, encrypted, key: key);
  }

  /// Deletes the plain file after enough good starts. Failing here never
  /// keeps the user from their data.
  void _retirePlain(String key) {
    try {
      if (!plain.existsSync()) {
        if (_starts.existsSync()) _starts.deleteSync();
        return;
      }
      final before = _starts.existsSync() ? int.tryParse(_starts.readAsStringSync()) ?? 0 : 0;
      if (before < keepPlainFor) {
        _starts.writeAsStringSync('${before + 1}', flush: true);
        return;
      }
      // The last look before the way back is gone.
      final db = sqlite3.open(encrypted.path, mode: OpenMode.readOnly);
      try {
        unlock(db, key);
        if (!_intact(db)) return;
      } finally {
        db.close();
      }
      _step('delete-plain');
      for (final suffix in ['-wal', '-shm', '-journal', '']) {
        final f = File('${plain.path}$suffix');
        if (f.existsSync()) f.deleteSync();
      }
      if (_starts.existsSync()) _starts.deleteSync();
    } catch (_) {
      // Tried again at the next start.
    }
  }

  /// A key left by an attempt that was cut short is used again.
  String _keyForNewFile() {
    _step('key');
    final old = vault.read();
    if (old != null) return _checked(old);
    final random = Random.secure();
    final key = [for (var i = 0; i < 32; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
    vault.write(key);
    // Before anything depends on it.
    if (vault.read() != key) throw const StoreProblem('key-not-stored');
    return key;
  }

  void _copyEncrypted(String key) {
    // A file that was never written has nothing to keep.
    if (plain.lengthSync() == 0) return _createEmpty(key);
    // Read-write, so SQLite first finishes or undoes whatever an earlier
    // crash left in -journal or -wal.
    final from = sqlite3.open(plain.path, mode: OpenMode.readWrite, uri: true);
    try {
      _requireCipher();
      if (!_intact(from)) throw const StoreProblem('plain-damaged');
      _step('copy');
      final target = Uri.file(_work.path).replace(queryParameters: {'cipher': 'chacha20', 'key': 'raw:$key'});
      from.execute('VACUUM INTO ?', ['$target']);
      _flush(_work);
      _step('verify');
      _verify(from, key);
    } finally {
      from.close();
    }
  }

  void _createEmpty(String key) {
    final db = sqlite3.open(_work.path);
    try {
      unlock(db, key);
      // Writes a first page, so a live file of 0 bytes is always a fault.
      db.execute('CREATE TABLE bolo_first_page (x)');
      db.execute('DROP TABLE bolo_first_page');
    } finally {
      db.close();
    }
    _requireSecret(_work);
    _flush(_work);
  }

  void _verify(Database from, String key) {
    _requireSecret(_work);
    // A new connection: what is really on the disk, read with the key.
    final to = sqlite3.open(_work.path, mode: OpenMode.readOnly);
    try {
      unlock(to, key);
      if (!_intact(to)) throw const StoreProblem('copy-damaged');
      if (to.userVersion != from.userVersion) throw const StoreProblem('version-differs');
    } finally {
      to.close();
    }
    _sameContents(from, _work.path, key);
  }

  /// Every definition and every row, compared by SQLite itself.
  static void _sameContents(Database from, String copy, String key) {
    from.execute('ATTACH ? AS copy KEY ?', [copy, 'raw:$key']);
    try {
      bool differs(String a, String b) =>
          from.select('SELECT 1 FROM (SELECT * FROM $a EXCEPT SELECT * FROM $b) LIMIT 1').isNotEmpty ||
          from.select('SELECT 1 FROM (SELECT * FROM $b EXCEPT SELECT * FROM $a) LIMIT 1').isNotEmpty ||
          // EXCEPT doesn't see a row that is there twice.
          from.select('SELECT (SELECT count(*) FROM $a) = (SELECT count(*) FROM $b)').first.values.first != 1;
      const definitions = 'SELECT type, name, tbl_name, sql FROM';
      if (differs('($definitions main.sqlite_master)', '($definitions copy.sqlite_master)')) {
        throw const StoreProblem('schema-differs');
      }
      for (final t in from.select("SELECT name FROM main.sqlite_master WHERE type = 'table'")) {
        final name = '"${(t['name'] as String).replaceAll('"', '""')}"';
        if (differs('main.$name', 'copy.$name')) throw const StoreProblem('contents-differ');
      }
    } finally {
      from.execute('DETACH copy');
    }
  }

  static bool _intact(CommonDatabase db) {
    final r = db.select('PRAGMA integrity_check');
    return r.length == 1 && r.first.values.first == 'ok';
  }

  /// Plain SQLite ignores `PRAGMA key` without a word and would write a
  /// readable file. Asked in memory: on a file that is still locked every
  /// question fails, which would look like a missing cipher.
  static void _requireCipher() {
    final db = sqlite3.openInMemory();
    try {
      if (db.select("SELECT sqlite3mc_config('cipher')").first.values.first == 'chacha20') return;
    } on SqliteException {
      // No such function: this is plain SQLite.
    } finally {
      db.close();
    }
    throw const StoreProblem('no-cipher');
  }

  static void _requireSecret(File f) {
    final open = f.openSync();
    try {
      if (latin1.decode(open.readSync(16)) == _plainHeader) throw const StoreProblem('not-encrypted');
    } finally {
      open.closeSync();
    }
  }

  static String _checked(String key) =>
      RegExp(r'^[0-9a-f]{64}$').hasMatch(key) ? key : throw const StoreProblem('key-malformed');

  static void _flush(File f) {
    final open = f.openSync(mode: FileMode.append);
    try {
      open.flushSync();
    } finally {
      open.closeSync();
    }
  }

  void _deleteWork() {
    for (final suffix in ['', '-journal', '-wal', '-shm']) {
      final f = File('${_work.path}$suffix');
      if (f.existsSync()) f.deleteSync();
    }
  }

  void _step(String name) => onStep?.call(name);

  /// Never the message: SQLite's can hold the statement, and so the key.
  static String _code(Object e) => switch (e) {
        StoreProblem(:final code) => code,
        SqliteException(:final resultCode) => 'sqlite-$resultCode',
        FileSystemException(:final osError) => 'file-${osError?.errorCode}',
        _ => '${e.runtimeType}',
      };
}
