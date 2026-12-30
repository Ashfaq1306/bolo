/// Made-up databases in the exact shape of every Bolo schema. No real data.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

import 'encrypted_store.dart';

/// Looked for in the raw bytes of every file.
const secretText = 'GOPON-করিমের-ধার-7731';

/// A key in a plain file. For tests only: it protects nothing.
class FileVault implements KeyVault {
  FileVault(this.file);
  final File file;
  @override
  String? read() => file.existsSync() ? file.readAsStringSync() : null;
  @override
  void write(String key) {
    final t = File('${file.path}.tmp')..writeAsStringSync(key, flush: true);
    t.renameSync(file.path);
  }
}

/// Writes schema [version] from the app's own captured SQL and fills every
/// table with [rows] rows.
void makePlain(File file, String fixture, int version, {int rows = 40, bool wal = false}) {
  final db = sqlite3.open(file.path);
  if (wal) db.execute('PRAGMA journal_mode = WAL');
  final sql = File(fixture).readAsLinesSync().where((l) => !l.startsWith('--')).join('\n');
  db.execute(sql);
  db.userVersion = version;
  fill(db, rows);
  db.close();
}

/// Fills any Bolo schema by looking at its columns.
void fill(Database db, int rows) {
  db.execute('BEGIN');
  for (final t in db.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'")) {
    final columns = db.select('PRAGMA table_info("${t['name']}")');
    final st = db.prepare('INSERT INTO "${t['name']}" (${columns.map((c) => '"${c['name']}"').join(', ')}) '
        'VALUES (${List.filled(columns.length, '?').join(', ')})');
    for (var i = 0; i < rows; i++) {
      st.execute([for (final c in columns) _value(c, i)]);
    }
    st.close();
  }
  db.execute('COMMIT');
}

Object? _value(Row c, int i) {
  final name = c['name'] as String;
  if (name == 'deleted_at' || name == 'server_updated_at') return i % 7 == 0 ? 1700000000 + i : null;
  if (name == 'owner_scope') return 'device:test';
  if (name == 'currency') return 'BDT';
  if (c['type'] == 'INTEGER') {
    const flags = {'from_voice', 'pinned', 'done', 'settled', 'active', 'archived'};
    return flags.contains(name) ? i % 2 : 1700000000 + i;
  }
  if (c['pk'] != 0) return 'id-$i';
  return '$secretText ${'লেখা ' * (i % 5)}$i';
}

/// The definition and every row of every table, as hashes by name.
/// On purpose not how the store itself compares: a second opinion.
Map<String, String> fingerprint(Database db) {
  final out = <String, String>{};
  for (final o in db.select("SELECT type, name, tbl_name, sql FROM sqlite_master ORDER BY type, name")) {
    final name = o['name'] as String;
    out['${o['type']} $name'] = '${o['tbl_name']} ${o['sql']}';
    if (o['type'] != 'table') continue;
    final quoted = '"${name.replaceAll('"', '""')}"';
    final columns = db.select('PRAGMA table_info($quoted)').length;
    final order = [for (var i = 1; i <= columns; i++) i].join(', ');
    final sink = _Digest();
    final hash = sha256.startChunkedConversion(sink);
    final statement = db.prepare('SELECT * FROM $quoted ORDER BY $order');
    try {
      final rows = statement.selectCursor();
      while (rows.moveNext()) {
        // With the type, so 1 and '1' differ.
        hash.add(utf8.encode(jsonEncode([
          for (final v in rows.current.values) [v.runtimeType == int ? 'i' : v is double ? 'r' : v is String ? 't' : v == null ? 'n' : 'b', v],
        ])));
        hash.add(const [10]);
      }
    } finally {
      statement.close();
    }
    hash.close();
    out['rows $name'] = '${sink.value}';
  }
  return out;
}

class _Digest implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
