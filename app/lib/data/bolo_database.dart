import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'bolo_database.g.dart';

/// The app's local database: the source of truth for personal records on the
/// phone (ADR-10). Schema notes: docs/05-database-schema.md § 5.7.
///
/// All times are stored as **UTC milliseconds** in integer columns (we don't
/// use Drift's DateTime columns, which store seconds). Money is integer minor
/// units (poisha) with a currency code.
///
/// Regenerate `bolo_database.g.dart` after changing a table:
///   dart run build_runner build
/// and add a step to [BoloDatabase.migration] when [schemaVersion] goes up.

/// Ownership and sync bookkeeping shared by every personal record table.
mixin RecordColumns on Table {
  /// Stable text id. Records migrated from Firestore keep their document id.
  TextColumn get id => text()();

  /// `device:<deviceId>` for a guest, `account:<uid>` for a registered user.
  TextColumn get ownerScope => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  /// Tombstone: set instead of deleting the row, so sync can propagate it.
  IntColumn get deletedAt => integer().nullable()();

  /// Bumped on every local change.
  IntColumn get rev => integer().withDefault(const Constant(1))();
  TextColumn get lastDeviceId => text()();

  /// `local` (guest, never syncs), `pending`, `synced`, `conflict`.
  TextColumn get syncState => text().withDefault(const Constant(SyncStates.local))();

  /// Firestore `updatedAt` of the copy this row was last reconciled with.
  IntColumn get serverUpdatedAt => integer().nullable()();

  /// `local`, `migrated` (copied from the old Firestore guest data), `imported`.
  TextColumn get origin => text().withDefault(const Constant(RecordOrigins.local))();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SyncStates {
  static const local = 'local';
  static const pending = 'pending';
  static const synced = 'synced';
  static const conflict = 'conflict';
}

class RecordOrigins {
  static const local = 'local';
  static const migrated = 'migrated';
  static const imported = 'imported';
}

@TableIndex(name: 'reminders_owner_status', columns: {#ownerScope, #deletedAt, #status})
@TableIndex(name: 'reminders_owner_time', columns: {#ownerScope, #remindAt})
@TableIndex(name: 'reminders_sync', columns: {#syncState})
@DataClassName('ReminderRow')
class Reminders extends Table with RecordColumns {
  TextColumn get title => text()();
  IntColumn get remindAt => integer()();
  TextColumn get repeat => text()();

  /// `pending` or `done`.
  TextColumn get status => text()();
  TextColumn get source => text()();

  /// IANA zone the user meant the time in.
  TextColumn get timeZone => text().withDefault(const Constant('Asia/Dhaka'))();
}

@TableIndex(name: 'tasks_owner_status', columns: {#ownerScope, #deletedAt, #status})
@TableIndex(name: 'tasks_sync', columns: {#syncState})
@DataClassName('TaskRow')
class Tasks extends Table with RecordColumns {
  TextColumn get title => text()();
  IntColumn get dueAt => integer().nullable()();
  IntColumn get remindAt => integer().nullable()();

  /// `normal` or `high`.
  TextColumn get priority => text()();

  /// `open` or `done`.
  TextColumn get status => text()();
  IntColumn get completedAt => integer().nullable()();
  TextColumn get source => text()();
  TextColumn get timeZone => text().withDefault(const Constant('Asia/Dhaka'))();
}

@TableIndex(name: 'expenses_owner_time', columns: {#ownerScope, #spentAt})
@TableIndex(name: 'expenses_sync', columns: {#syncState})
@DataClassName('ExpenseRow')
class Expenses extends Table with RecordColumns {
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
  TextColumn get category => text()();
  TextColumn get note => text()();
  IntColumn get spentAt => integer()();
  TextColumn get source => text()();
}

@TableIndex(name: 'ledger_owner_status', columns: {#ownerScope, #deletedAt, #status})
@TableIndex(name: 'ledger_sync', columns: {#syncState})
@DataClassName('LedgerRow')
class LedgerEntries extends Table with RecordColumns {
  /// `receivable` or `payable`.
  TextColumn get direction => text()();
  TextColumn get person => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
  IntColumn get dueAt => integer().nullable()();

  /// `open` or `settled`.
  TextColumn get status => text()();
  IntColumn get settledAt => integer().nullable()();
  TextColumn get note => text()();
  TextColumn get source => text()();
}

/// Plain notes (Plan v2, schema 2, docs/16 § 16.10). Kept on this phone for
/// every user, including registered accounts: they have no Firestore copy
/// until registered sync (Phase 2) adds one. Deleting sets [deletedAt].
@TableIndex(name: 'notes_owner_updated', columns: {#ownerScope, #deletedAt, #updatedAt})
@DataClassName('NoteRow')
class Notes extends Table with RecordColumns {
  TextColumn get body => text()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
}

/// Money received (Finance v2, schema 3, docs/16 § 16.11). Like [Notes],
/// kept on this phone for every user until registered sync (Phase 2).
/// Amounts are integer poisha; saved only after the user's Confirm.
@TableIndex(name: 'incomes_owner_time', columns: {#ownerScope, #deletedAt, #receivedAt})
@DataClassName('IncomeRow')
class Incomes extends Table with RecordColumns {
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();

  /// `salary`, `business`, `freelance`, `gift`, `other`.
  TextColumn get category => text()();
  TextColumn get note => text()();
  IntColumn get receivedAt => integer()();
  TextColumn get source => text()();
}

/// One repayment of a debt (Finance v2, schema 3): the history behind a
/// ledger entry's remaining amount. The entry's `amount` is what is still
/// owed; the payments say what was paid and when. On this phone only.
@TableIndex(name: 'ledger_payments_owner_ledger', columns: {#ownerScope, #ledgerId, #paidAt})
@DataClassName('LedgerPaymentRow')
class LedgerPayments extends Table with RecordColumns {
  TextColumn get ledgerId => text()();

  /// The entry's direction (`receivable` / `payable`), kept so reports can
  /// tell money received back from money paid back after the entry closes.
  TextColumn get direction => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
  IntColumn get paidAt => integer()();

  /// True when this payment closed the entry.
  BoolColumn get settled => boolean().withDefault(const Constant(false))();
}

/// A monthly spending limit (schema 4, docs/16 § 16.12): one per expense
/// category (`ExpenseCategory.wire`), or `all` for total spending. The same
/// limit applies every month; progress is this month's real expenses.
/// On this phone for every user, like income.
@TableIndex(name: 'budgets_owner_category', columns: {#ownerScope, #deletedAt, #category})
@DataClassName('BudgetRow')
class Budgets extends Table with RecordColumns {
  TextColumn get category => text()();
  IntColumn get limitMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
}

/// Something the user is saving towards (schema 4). The amount saved is
/// the sum of its [SavingsDeposits], never stored twice.
@TableIndex(name: 'savings_goals_owner', columns: {#ownerScope, #deletedAt})
@DataClassName('SavingsGoalRow')
class SavingsGoals extends Table with RecordColumns {
  TextColumn get name => text()();
  IntColumn get targetMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
  IntColumn get deadline => integer().nullable()();
}

/// Money put into (positive) or taken out of (negative) a savings goal.
/// Each one was confirmed by the user.
@TableIndex(name: 'savings_deposits_owner_goal', columns: {#ownerScope, #goalId, #depositedAt})
@DataClassName('SavingsDepositRow')
class SavingsDeposits extends Table with RecordColumns {
  TextColumn get goalId => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
  IntColumn get depositedAt => integer()();
}

/// Captures that could not be understood yet (usually offline). Never synced.
@TableIndex(name: 'inbox_owner_time', columns: {#ownerScope, #createdAt})
@DataClassName('InboxRow')
class InboxItems extends Table {
  TextColumn get id => text()();
  TextColumn get ownerScope => text()();
  TextColumn get body => text()();
  BoolColumn get fromVoice => boolean()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Small key/value facts about this install (device id, legacy uid, flags).
@DataClassName('AppMetaRow')
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Journal of the one-time copy of old Firestore guest data (docs/13 § 11).
@DataClassName('MigrationRunRow')
class MigrationRuns extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// started, copied_cache, cache_only, copied_server, verified, done, failed.
  TextColumn get state => text()();
  IntColumn get startedAt => integer()();
  IntColumn get updatedAt => integer()();

  /// JSON: per-collection counts. Never contains record content.
  TextColumn get counts => text().withDefault(const Constant('{}'))();

  /// Error class only (e.g. `FirebaseException:unavailable`), never a message with user data.
  TextColumn get errorCode => text().nullable()();
}

/// One row per source document the migration has copied or kept.
@DataClassName('MigrationItemRow')
class MigrationItems extends Table {
  IntColumn get runId => integer()();
  TextColumn get collection => text()();
  TextColumn get sourceId => text()();

  /// Checksum of the copied record's fields, or `kept_local` when a newer
  /// local version was kept instead.
  TextColumn get checksum => text()();

  @override
  Set<Column<Object>> get primaryKey => {collection, sourceId};
}

@DriftDatabase(tables: [
  Reminders,
  Tasks,
  Expenses,
  LedgerEntries,
  Notes,
  Incomes,
  LedgerPayments,
  Budgets,
  SavingsGoals,
  SavingsDeposits,
  InboxItems,
  AppMeta,
  MigrationRuns,
  MigrationItems,
])
class BoloDatabase extends _$BoloDatabase {
  BoloDatabase(super.e);

  /// Opens `bolo.sqlite` in the app's private documents folder.
  factory BoloDatabase.open() => BoloDatabase(driftDatabase(name: 'bolo'));

  /// 1: Phase 1 records. 2: notes (Plan v2). 3: incomes, ledger payments
  /// (Finance v2). 4: budgets, savings goals and deposits.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        // Same as `m.createAll()` (same objects, same order), but safe to
        // run again: a first launch cut short leaves user_version at 0, so
        // the next launch creates everything again over what exists.
        onCreate: (m) async {
          for (final entity in allSchemaEntities) {
            if (entity is Index) {
              await _createIndexIfMissing(m, entity);
            } else {
              await m.create(entity);
            }
          }
        },
        // Each `from < N` step only adds; existing rows are never touched.
        // Tested from the exact SQL of every earlier version (test/fixtures/schema_v*.sql).
        // Every step must be safe to run again: Drift writes the new
        // user_version only after onUpgrade, so an upgrade cut short (app
        // killed, phone off) runs again from the start on the next launch.
        // Tables are `CREATE TABLE IF NOT EXISTS`; indexes go through
        // [_createIndexIfMissing] (test/migration_safety_test.dart). The
        // same holds for onCreate above.
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(notes);
            await _createIndexIfMissing(m, notesOwnerUpdated);
          }
          if (from < 3) {
            await m.createTable(incomes);
            await _createIndexIfMissing(m, incomesOwnerTime);
            await m.createTable(ledgerPayments);
            await _createIndexIfMissing(m, ledgerPaymentsOwnerLedger);
          }
          if (from < 4) {
            await m.createTable(budgets);
            await _createIndexIfMissing(m, budgetsOwnerCategory);
            await m.createTable(savingsGoals);
            await _createIndexIfMissing(m, savingsGoalsOwner);
            await m.createTable(savingsDeposits);
            await _createIndexIfMissing(m, savingsDepositsOwnerGoal);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// Drift's generated `CREATE INDEX` has no `IF NOT EXISTS`, so a retried
  /// upgrade would fail on an index the interrupted run already made, and
  /// the database would never open again.
  Future<void> _createIndexIfMissing(Migrator m, Index index) async {
    final existing = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'index' AND name = ?",
      variables: [Variable<String>(index.entityName)],
    ).getSingleOrNull();
    if (existing == null) await m.createIndex(index);
  }

  Future<String?> meta(String key) async =>
      (await (select(appMeta)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setMeta(String key, String value) =>
      into(appMeta).insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: value));
}

/// Keys used in [AppMeta].
class MetaKeys {
  static const deviceId = 'device_id';

  /// The anonymous Firebase uid that owned this phone's data before Phase 1.
  static const legacyAnonUid = 'legacy_anon_uid';

  /// Set once the first launch of the Drift version has checked for legacy data.
  static const legacyChecked = 'legacy_checked';

  /// Set once the SharedPreferences inbox was copied into [InboxItems].
  static const inboxImported = 'inbox_imported';
}
