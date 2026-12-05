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
/// backup (tombstones) come along like any other change.
class BackupService {
  BackupService(this._db, {required this.ownerScope, DateTime Function() clock = DateTime.now}) : _now = clock;

  final BoloDatabase _db;
  final String ownerScope;
  final DateTime Function() _now;

  static const format = 'bolo-backup';
  static const version = 1;

  /// The personal record tables (schema 4). Never the inbox, metadata or migration bookkeeping.
  static const tables = [
    'reminders', 'tasks', 'expenses', 'ledger_entries', 'notes', 'incomes', 'ledger_payments', 'budgets',
    'savings_goals', 'savings_deposits',
  ];

  /// Every record of this phone's owner, tombstones included.
  Future<Map<String, Object?>> export({String appVersion = ''}) async {
    final out = <String, Object?>{};
    for (final t in tables) {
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

  /// Adds and updates records from [backup] in one transaction (all or nothing).
  Future<({int added, int updated, int kept})> restore(Map<String, Object?> backup) async {
    final tablesMap = backup['tables'] as Map;
    var added = 0, updated = 0, kept = 0;
    await _db.transaction(() async {
      for (final t in tables) {
        final rows = (tablesMap[t] as List?) ?? const [];
        if (rows.isEmpty) continue;
        // Only real column names ever reach the SQL (never names from the file).
        final columns = {
          for (final c in await _db.customSelect('PRAGMA table_info($t)').get()) c.data['name'] as String,
        };
        for (final raw in rows) {
          if (raw is! Map) continue;
          final id = raw['id'];
          final updatedAt = raw['updated_at'];
          if (id is! String || id.isEmpty || updatedAt is! int) continue;
          final row = <String, Object?>{
            for (final e in raw.entries)
              if (e.key is String && columns.contains(e.key) && (e.value == null || e.value is int || e.value is double || e.value is String))
                e.key as String: e.value,
          };
          row['owner_scope'] = ownerScope;
          if (columns.contains('sync_state')) row['sync_state'] = SyncStates.local;
          final existing = await _db.customSelect('SELECT owner_scope, updated_at FROM $t WHERE id = ?', variables: [Variable<String>(id)]).getSingleOrNull();
          if (existing == null) {
            final names = row.keys.toList();
            await _db.customStatement(
              'INSERT INTO $t (${names.join(', ')}) VALUES (${List.filled(names.length, '?').join(', ')})',
              [for (final n in names) row[n]],
            );
            added++;
          } else if (existing.data['owner_scope'] == ownerScope && (existing.data['updated_at'] as int? ?? 0) < updatedAt) {
            final names = row.keys.where((n) => n != 'id').toList();
            await _db.customStatement(
              'UPDATE $t SET ${names.map((n) => '$n = ?').join(', ')} WHERE id = ?',
              [for (final n in names) row[n], id],
            );
            updated++;
          } else {
            kept++;
          }
        }
      }
    });
    // Raw SQL doesn't tell Drift's live queries; the open screens refresh now.
    if (added + updated > 0) _db.notifyUpdates({for (final t in tables) TableUpdate(t)});
    return (added: added, updated: updated, kept: kept);
  }
}
