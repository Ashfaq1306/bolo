// Upgrades that are interrupted (app killed, phone off, crash) must be safe to
// run again on the next launch, and must never lose or duplicate records.
//
// Drift sets `PRAGMA user_version` only after `onUpgrade` finished. If the
// process dies half-way, the next launch runs the same steps again on a file
// that already has some of the new tables and indexes.
import 'dart:io';

import 'package:bolo_app/data/bolo_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// A database built from the exact SQL of schema [version]
/// (test/fixtures/schema_v[version].sql), then [partial] (the statements an
/// interrupted upgrade had already run), with `user_version` still [version].
void _build(dynamic raw, int version, List<String> partial, void Function(dynamic raw)? seed) {
  final sql = File('test/fixtures/schema_v$version.sql')
      .readAsLinesSync()
      .where((l) => !l.startsWith('--'))
      .join('\n')
      .split(';\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty);
  for (final statement in sql) {
    raw.execute(statement.endsWith(';') ? statement : '$statement;');
  }
  seed?.call(raw);
  for (final statement in partial) {
    raw.execute(statement);
  }
  raw.execute('PRAGMA user_version = $version;');
}

/// A database built from the exact SQL of schema [version]
/// (test/fixtures/schema_v[version].sql), then [partial] (the statements an
/// interrupted upgrade had already run), with `user_version` still [version].
BoloDatabase _interrupted(int version, {List<String> partial = const [], void Function(dynamic raw)? seed}) =>
    BoloDatabase(NativeDatabase.memory(setup: (raw) => _build(raw, version, partial, seed)));

Future<int> _userVersion(BoloDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).data.values.first as int;

/// The CREATE statements a fresh install has, by object name.
Future<Map<String, String>> _schema(BoloDatabase db) async => {
      for (final r in await db
          .customSelect("SELECT name, sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'")
          .get())
        r.read<String>('name'): r.read<String>('sql').replaceAll('IF NOT EXISTS ', ''),
    };

void main() {
  const budgetsTable = 'CREATE TABLE IF NOT EXISTS "budgets" ("id" TEXT NOT NULL, "owner_scope" TEXT NOT NULL, '
      '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
      '"rev" INTEGER NOT NULL DEFAULT 1, "last_device_id" TEXT NOT NULL, '
      '"sync_state" TEXT NOT NULL DEFAULT \'local\', "server_updated_at" INTEGER NULL, '
      '"origin" TEXT NOT NULL DEFAULT \'local\', "schema_version" INTEGER NOT NULL DEFAULT 1, '
      '"category" TEXT NOT NULL, "limit_minor" INTEGER NOT NULL, "currency" TEXT NOT NULL DEFAULT \'BDT\', '
      'PRIMARY KEY ("id"));';
  const budgetsIndex = 'CREATE INDEX budgets_owner_category ON budgets (owner_scope, deleted_at, category);';

  group('interrupted upgrade', () {
    test('3 → 4 stopped after the budgets table and its index: the next launch opens and keeps the data', () async {
      final db = _interrupted(3, partial: [budgetsTable, budgetsIndex], seed: (raw) {
        raw.execute(
          "INSERT INTO expenses (id, owner_scope, created_at, updated_at, last_device_id, amount_minor, category, note, spent_at, source) "
          "VALUES ('e1', 'device:d1', 1, 1, 'd1', 25000, 'food', 'lunch', 1, 'voice');",
        );
        raw.execute(
          "INSERT INTO incomes (id, owner_scope, created_at, updated_at, last_device_id, amount_minor, category, note, received_at, source) "
          "VALUES ('i1', 'device:d1', 1, 1, 'd1', 3000000, 'salary', '', 1, 'voice');",
        );
      });
      addTearDown(db.close);

      expect(await _userVersion(db), db.schemaVersion);
      expect((await db.select(db.expenses).get()).single.amountMinor, 25000);
      expect((await db.select(db.incomes).get()).single.amountMinor, 3000000);
      expect(await db.select(db.savingsGoals).get(), isEmpty);
      expect(await db.select(db.savingsDeposits).get(), isEmpty);
    });

    test('1 → 4 stopped after the notes index: the next launch opens', () async {
      final db = _interrupted(1, partial: [
        'CREATE TABLE IF NOT EXISTS "notes" ("id" TEXT NOT NULL, "owner_scope" TEXT NOT NULL, '
            '"created_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, "deleted_at" INTEGER NULL, '
            '"rev" INTEGER NOT NULL DEFAULT 1, "last_device_id" TEXT NOT NULL, '
            '"sync_state" TEXT NOT NULL DEFAULT \'local\', "server_updated_at" INTEGER NULL, '
            '"origin" TEXT NOT NULL DEFAULT \'local\', "schema_version" INTEGER NOT NULL DEFAULT 1, '
            '"body" TEXT NOT NULL, "pinned" INTEGER NOT NULL DEFAULT 0 CHECK ("pinned" IN (0, 1)), '
            'PRIMARY KEY ("id"));',
        'CREATE INDEX notes_owner_updated ON notes (owner_scope, deleted_at, updated_at);',
      ]);
      addTearDown(db.close);

      expect(await _userVersion(db), db.schemaVersion);
      expect(await db.select(db.notes).get(), isEmpty);
    });

    test('a repaired database matches a fresh install', () async {
      final repaired = _interrupted(3, partial: [budgetsTable, budgetsIndex]);
      final fresh = BoloDatabase(NativeDatabase.memory());
      addTearDown(repaired.close);
      addTearDown(fresh.close);
      await repaired.select(repaired.budgets).get();
      await fresh.select(fresh.budgets).get();
      expect(await _schema(repaired), await _schema(fresh));
    });

    test('every upgrade step is safe to run twice', () async {
      // Runs the whole upgrade on a database that already has everything,
      // which is what a retry after the very last statement looks like.
      for (final from in [1, 2, 3]) {
        final db = BoloDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await db.select(db.budgets).get();
        await db.migration.onUpgrade(db.createMigrator(), from, db.schemaVersion);
      }
    });
  });

  group('interruption at every boundary', () {
    // The statements onUpgrade runs, in order. Their SQL is taken from a fresh
    // install, so a "partial" database has exactly what the real run made.
    const order = [
      'notes', 'notes_owner_updated', // from < 2
      'incomes', 'incomes_owner_time', 'ledger_payments', 'ledger_payments_owner_ledger', // from < 3
      'budgets', 'budgets_owner_category', 'savings_goals', 'savings_goals_owner', // from < 4
      'savings_deposits', 'savings_deposits_owner_goal',
    ];
    const firstOfVersion = {1: 0, 2: 2, 3: 6}; // where each starting version's steps begin

    late Map<String, String> freshSql;
    late Map<String, String> freshSchema;
    setUpAll(() async {
      final fresh = BoloDatabase(NativeDatabase.memory());
      await fresh.select(fresh.budgets).get();
      freshSql = {
        for (final r in await fresh.customSelect('SELECT name, sql FROM sqlite_master WHERE sql IS NOT NULL').get())
          r.read<String>('name'): r.read<String>('sql'),
      };
      freshSchema = await _schema(fresh);
      await fresh.close();
    });

    for (final from in [1, 2, 3]) {
      final steps = order.length - firstOfVersion[from]!;
      for (var done = 0; done <= steps; done++) {
        test('from v$from, stopped after $done of $steps statements: opens, records kept, schema = fresh', () async {
          final partial = order.skip(firstOfVersion[from]!).take(done).map((n) => '${freshSql[n]!};').toList();
          final db = _interrupted(from, partial: partial, seed: (raw) {
            raw.execute(
              "INSERT INTO expenses (id, owner_scope, created_at, updated_at, last_device_id, amount_minor, category, note, spent_at, source) "
              "VALUES ('e1', 'device:d1', 1, 1, 'd1', 25000, 'food', 'lunch', 1, 'voice');",
            );
          });
          addTearDown(db.close);
          expect(await _userVersion(db), db.schemaVersion);
          expect((await db.select(db.expenses).get()).single.amountMinor, 25000);
          expect(await _schema(db), freshSchema);
        });
      }
    }
  });

  group('interrupted first launch (fresh install)', () {
    // A new install (or the first Drift launch after a Firestore-era version)
    // creates everything with user_version still 0 until it finishes.
    test('stopped after some tables and indexes: the next launch opens', () async {
      final fresh = BoloDatabase(NativeDatabase.memory());
      await fresh.select(fresh.budgets).get();
      // Drift creates every table, then the indexes: cut after the second index.
      final all = [
        for (final r in await fresh
            .customSelect("SELECT sql FROM sqlite_master WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' ORDER BY rowid")
            .get())
          '${r.read<String>('sql')};',
      ];
      var indexes = 0;
      final created = all.takeWhile((sql) => !sql.startsWith('CREATE INDEX') || ++indexes <= 2).toList();
      final freshSchema = await _schema(fresh);
      await fresh.close();
      expect(created.where((s) => s.startsWith('CREATE INDEX')), isNotEmpty, reason: 'the cut must include an index');

      final db = BoloDatabase(NativeDatabase.memory(setup: (raw) {
        for (final s in created) {
          raw.execute(s);
        }
      }));
      addTearDown(db.close);
      expect(await _userVersion(db), db.schemaVersion);
      expect(await _schema(db), freshSchema);
    });
  });

  group('a failing upgrade', () {
    test('keeps user_version and every record; the file opens again once the cause is gone', () async {
      final dir = await Directory.systemTemp.createTemp('bolo_mig');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/bolo.sqlite');

      // A v3 file with a record, plus something that makes the 3 → 4 step
      // fail: a table where the new index's name is needed.
      BoloDatabase v3() => _interruptedFile(file, 3, partial: ['CREATE TABLE savings_goals_owner (x INTEGER);'], seed: (raw) {
            raw.execute(
              "INSERT INTO expenses (id, owner_scope, created_at, updated_at, last_device_id, amount_minor, category, note, spent_at, source) "
              "VALUES ('e1', 'device:d1', 1, 1, 'd1', 25000, 'food', 'lunch', 1, 'voice');",
            );
          });
      final broken = v3();
      await expectLater(broken.select(broken.expenses).get(), throwsA(anything));
      await broken.close();

      // Nothing was wiped or replaced, and the version did not move.
      final raw = BoloDatabase(NativeDatabase(file, setup: (r) {
        expect(r.select('PRAGMA user_version').single.values.first, 3);
        expect(r.select('SELECT amount_minor FROM expenses').single.values.first, 25000);
        r.execute('DROP TABLE savings_goals_owner;'); // "the fix in the next build"
      }));
      // Opening runs the upgrade again, now successfully.
      expect((await raw.select(raw.expenses).get()).single.amountMinor, 25000);
      expect(await _userVersion(raw), raw.schemaVersion);
      await raw.close();
    });
  });
}

/// Like [_interrupted], but in a real file (so it can be opened again):
/// built on the first open only.
BoloDatabase _interruptedFile(File file, int version, {List<String> partial = const [], void Function(dynamic raw)? seed}) =>
    BoloDatabase(NativeDatabase(file, setup: (raw) {
      if (raw.select("SELECT 1 FROM sqlite_master WHERE name = 'expenses'").isEmpty) _build(raw, version, partial, seed);
    }));
