import 'dart:convert';

import 'package:drift/drift.dart';

import '../../data/bolo_database.dart';

/// Backup and restore of the records on this phone (v1.5, You → Backup).
///
/// Guest data lives only on the phone (ADR-11), so a lost or reset phone
/// loses everything (docs/18 § 18.4). A backup is a file the **user** saves
/// where they choose (Android's own "save as" screen) and can protect with a
/// password (AES-256-GCM, BackupCrypto.kt). Nothing is uploaded by Bolo.
///
/// Restoring only adds and updates: a record that isn't on the phone is
/// added; one that is gets the backup's copy only if that copy is newer
/// (`updated_at`); nothing on the phone is ever deleted. Deletions in the
/// backup (tombstones) are ignored: until v1.9.5 a newer one deleted the
/// record on the phone.
class BackupService {
  BackupService(this._db, {required this.ownerScope, this.kinds = tables, DateTime Function() clock = DateTime.now}) : _now = clock;

  final BoloDatabase _db;
  final String ownerScope;

  /// The tables this owner really keeps here: [tables] for a guest,
  /// [accountTables] for an old account.
  final List<String> kinds;
  final DateTime Function() _now;

  static const format = 'bolo-backup';
  static const version = 1;

  /// The personal record tables (schema 4). Never the inbox, metadata or migration bookkeeping.
  static const tables = [
    'reminders', 'tasks', 'expenses', 'ledger_entries', 'notes', 'incomes', 'ledger_payments', 'budgets',
    'savings_goals', 'savings_deposits',
  ];

  /// An account's reminders, tasks, expenses and debts are in Firestore. Put
  /// into the local tables they would never be seen, so they are left out.
  static const accountTables = ['notes', 'incomes', 'ledger_payments', 'budgets', 'savings_goals', 'savings_deposits'];

  /// Every record of this phone's owner, tombstones included.
  Future<Map<String, Object?>> export({String appVersion = ''}) async {
    final out = <String, Object?>{};
    for (final t in kinds) {
      final rows = await _db.customSelect('SELECT * FROM $t WHERE owner_scope = ?', variables: [Variable<String>(ownerScope)]).get();
      out[t] = [
        for (final r in rows)
          {
            for (final e in r.data.entries)
              if (e.value == null || e.value is int || e.value is double || e.value is String) e.key: e.value,
          },
      ];
    }
    return {
      'format': format,
      'version': version,
      'schema': _db.schemaVersion,
      'exportedAt': _now().toUtc().toIso8601String(),
      'app': appVersion,
      'tables': out,
    };
  }

  static Uint8List encode(Map<String, Object?> backup) => Uint8List.fromList(utf8.encode(jsonEncode(backup)));

  /// The backup in [bytes], or null when it isn't a Bolo backup this
  /// version can read (wrong file, damaged, or from a newer Bolo).
  Map<String, Object?>? decode(Uint8List bytes) {
    try {
      final j = jsonDecode(utf8.decode(bytes));
      if (j is! Map<String, Object?>) return null;
      if (j['format'] != format || j['version'] is! int || (j['version'] as int) > version) return null;
      if (j['schema'] is! int || (j['schema'] as int) > _db.schemaVersion) return null;
      if (j['tables'] is! Map) return null;
      return j;
    } catch (_) {
      return null;
    }
  }

  /// Records per table that aren't deleted (for "this backup has …").
  static Map<String, int> liveCounts(Map<String, Object?> backup) {
    final tablesMap = backup['tables'] as Map;
    return {
      for (final t in tables)
        t: ((tablesMap[t] as List?) ?? const []).whereType<Map>().where((r) => r['deleted_at'] == null).length,
    };
  }

  static DateTime? exportedAt(Map<String, Object?> backup) => DateTime.tryParse('${backup['exportedAt']}');

  /// Adds and updates records from [backup] in one transaction (all or
  /// nothing). With [dryRun] nothing is written: the counts say what would
  /// happen, for the question before restoring.
  ///
  /// Never deletes: a record that was deleted in the backup stays as it is
  /// here. Throws [FormatException], before anything is written, when the file
  /// holds something the database couldn't read back.
  Future<RestoreCounts> restore(Map<String, Object?> backup, {bool dryRun = false}) async {
    final tablesMap = backup['tables'] as Map;
    var added = 0, updated = 0, kept = 0, deletedHere = 0, otherOwner = 0;
    final inAccount = liveCounts(backup).entries.where((e) => !kinds.contains(e.key)).fold(0, (a, e) => a + e.value);
    await _db.transaction(() async {
      final checked = {for (final t in kinds) t: _checkedRows(t, tablesMap[t], await _columns(t))};
      for (final MapEntry(key: t, value: rows) in checked.entries) {
        for (final row in rows) {
          final deleted = row['deleted_at'] != null;
          final id = row['id'] as String;
          final existing = await _db.customSelect('SELECT owner_scope, updated_at, deleted_at FROM $t WHERE id = ?', variables: [Variable<String>(id)]).getSingleOrNull();
          if (existing == null) {
            if (deleted) continue;
            added++;
            if (dryRun) continue;
            final names = row.keys.toList();
            await _db.customStatement(
              'INSERT INTO $t (${names.join(', ')}) VALUES (${List.filled(names.length, '?').join(', ')})',
              [for (final n in names) row[n]],
            );
          } else if (existing.data['owner_scope'] != ownerScope) {
            // Another owner's record on this phone: never taken over.
            if (!deleted) otherOwner++;
          } else if (!deleted && (existing.data['updated_at'] as int? ?? 0) < (row['updated_at'] as int)) {
            updated++;
            if (dryRun) continue;
            final names = row.keys.where((n) => n != 'id').toList();
            await _db.customStatement(
              'UPDATE $t SET ${names.map((n) => '$n = ?').join(', ')} WHERE id = ?',
              [for (final n in names) row[n], id],
            );
          } else if (existing.data['deleted_at'] != null) {
            if (!deleted) deletedHere++;
          } else {
            kept++;
          }
        }
      }
    });
    // Raw SQL doesn't tell Drift's live queries; the open screens refresh now.
    if (!dryRun && added + updated > 0) _db.notifyUpdates({for (final t in tables) TableUpdate(t)});
    return (added: added, updated: updated, kept: kept, deletedHere: deletedHere, otherOwner: otherOwner, inAccount: inAccount);
  }

  Future<Map<String, _Column>> _columns(String table) async => {
        for (final c in await _db.customSelect('PRAGMA table_info($table)').get())
          c.data['name'] as String: (
            integer: '${c.data['type']}'.toUpperCase().startsWith('INT'),
            required: (c.data['notnull'] as int? ?? 0) != 0 && c.data['dflt_value'] == null,
            nullable: (c.data['notnull'] as int? ?? 0) == 0,
          ),
      };

  /// The rows of one table, ready to write. Only real column names ever reach
  /// the SQL, never names from the file. SQLite itself would accept a word in
  /// a number column, and the screen that reads it later would fail.
  List<Map<String, Object?>> _checkedRows(String table, Object? rows, Map<String, _Column> columns) {
    Never damaged() => throw FormatException('backup: $table');
    if (rows == null) return const [];
    if (rows is! List) damaged();
    return [
      for (final raw in rows)
        () {
          if (raw is! Map) damaged();
          final row = <String, Object?>{
            for (final e in raw.entries)
              if (columns.containsKey(e.key)) e.key as String: e.value,
          };
          row['owner_scope'] = ownerScope;
          row['sync_state'] = SyncStates.local;
          if (row['id'] == '') damaged();
          for (final MapEntry(key: name, value: c) in columns.entries) {
            final v = row[name];
            final ok = v == null ? (row.containsKey(name) ? c.nullable : !c.required) : (c.integer ? v is int : v is String);
            if (!ok) damaged();
          }
          return row;
        }(),
    ];
  }
}

typedef _Column = ({bool integer, bool required, bool nullable});

/// What a restore did (or would do). [deletedHere]: deleted on this phone
/// after the backup was made, and left deleted. [otherOwner]: belongs to
/// another owner on this phone (an account, or the guest), and left alone.
/// [inAccount]: kinds an account keeps in Firestore, which a file can't restore.
typedef RestoreCounts = ({int added, int updated, int kept, int deletedHere, int otherOwner, int inAccount});
