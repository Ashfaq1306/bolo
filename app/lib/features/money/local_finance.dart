import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/providers.dart';
import '../../data/bolo_database.dart';
import '../../data/device_identity.dart';
import '../records/models.dart';

/// Where money came from (Finance v2).
enum IncomeCategory { salary, business, freelance, gift, other }

/// Money the user received. Integer poisha, like every amount in Bolo.
class Income {
  const Income({
    required this.id,
    required this.amountPoisha,
    required this.receivedAt,
    this.category = IncomeCategory.other,
    this.note = '',
    this.source = RecordSource.manual,
  });

  final String id;
  final int amountPoisha;
  final DateTime receivedAt;
  final IncomeCategory category;
  final String note;
  final RecordSource source;
}

/// One repayment of a debt: what was paid back, when, and in which direction.
class LedgerPayment {
  const LedgerPayment({
    required this.id,
    required this.ledgerId,
    required this.direction,
    required this.amountPoisha,
    required this.paidAt,
    this.settled = false,
  });

  final String id;
  final String ledgerId;
  final LedgerDirection direction;
  final int amountPoisha;
  final DateTime paidAt;

  /// This payment closed the entry.
  final bool settled;
}

/// Income and debt-payment history in the local database (schema 3).
///
/// Kept **on this phone** for every user, registered accounts included,
/// like notes: there is no Firestore copy (and no rules change) until
/// registered sync (Phase 2). Rows are written only by [CommandSaver] after
/// the user's Confirm (CLAUDE.md: AI only proposes; money always confirmed).
class LocalFinance {
  LocalFinance(this._db, {required this.ownerScope, required this.deviceId, DateTime Function() clock = DateTime.now}) : _now = clock;

  final BoloDatabase _db;
  final String ownerScope;
  final String deviceId;
  final DateTime Function() _now;

  int get _nowMs => _now().toUtc().millisecondsSinceEpoch;
  static int _ms(DateTime t) => t.toUtc().millisecondsSinceEpoch;
  static DateTime _at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  // ---- income ----

  Stream<List<Income>> watchIncomeSince(DateTime since) {
    final q = _db.select(_db.incomes)
      ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull() & t.receivedAt.isBiggerOrEqualValue(_ms(since)))
      ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]);
    return q.watch().map((rows) => rows.map(_income).toList());
  }

  Future<String> addIncome(Income income) async {
    final id = income.id.isEmpty ? newRecordId() : income.id;
    final now = _nowMs;
    await _db.into(_db.incomes).insertOnConflictUpdate(IncomesCompanion.insert(
          id: id,
          ownerScope: ownerScope,
          createdAt: now,
          updatedAt: now,
          lastDeviceId: deviceId,
          amountMinor: income.amountPoisha,
          category: income.category.name,
          note: income.note,
          receivedAt: _ms(income.receivedAt),
          source: income.source.name,
        ));
    return id;
  }

  /// Tombstone, like every record delete.
  Future<void> deleteIncome(String id) async {
    final row = await (_db.select(_db.incomes)..where((t) => t.id.equals(id) & t.ownerScope.equals(ownerScope))).getSingleOrNull();
    if (row == null) return;
    await (_db.update(_db.incomes)..where((t) => t.id.equals(id) & t.ownerScope.equals(ownerScope))).write(IncomesCompanion(
          deletedAt: Value(_nowMs),
          updatedAt: Value(_nowMs),
          rev: Value(row.rev + 1),
          lastDeviceId: Value(deviceId),
        ));
  }

  // ---- debt payments ----

  Future<void> addPayment({required String ledgerId, required LedgerDirection direction, required int amountPoisha, required bool settled}) async {
    final now = _nowMs;
    await _db.into(_db.ledgerPayments).insert(LedgerPaymentsCompanion.insert(
          id: newRecordId(),
          ownerScope: ownerScope,
          createdAt: now,
          updatedAt: now,
          lastDeviceId: deviceId,
          ledgerId: ledgerId,
          direction: direction.name,
          amountMinor: amountPoisha,
          paidAt: now,
          settled: Value(settled),
        ));
  }

  /// Payments of one entry, oldest first.
  Stream<List<LedgerPayment>> watchPaymentsFor(String ledgerId) {
    final q = _db.select(_db.ledgerPayments)
      ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull() & t.ledgerId.equals(ledgerId))
      ..orderBy([(t) => OrderingTerm.asc(t.paidAt)]);
    return q.watch().map((rows) => rows.map(_payment).toList());
  }

  Stream<List<LedgerPayment>> watchPaymentsSince(DateTime since) {
    final q = _db.select(_db.ledgerPayments)
      ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull() & t.paidAt.isBiggerOrEqualValue(_ms(since)))
      ..orderBy([(t) => OrderingTerm.desc(t.paidAt)]);
    return q.watch().map((rows) => rows.map(_payment).toList());
  }

  static Income _income(IncomeRow r) => Income(
        id: r.id,
        amountPoisha: r.amountMinor,
        receivedAt: _at(r.receivedAt),
        category: enumByName(IncomeCategory.values, r.category, IncomeCategory.other),
        note: r.note,
        source: enumByName(RecordSource.values, r.source, RecordSource.manual),
      );

  static LedgerPayment _payment(LedgerPaymentRow r) => LedgerPayment(
        id: r.id,
        ledgerId: r.ledgerId,
        direction: enumByName(LedgerDirection.values, r.direction, LedgerDirection.receivable),
        amountPoisha: r.amountMinor,
        paidAt: _at(r.paidAt),
        settled: r.settled,
      );
}

/// The finance history of whoever uses the app now (guest workspace or the
/// registered account), on this phone.
final localFinanceProvider = Provider<LocalFinance>((ref) {
  final identity = ref.watch(deviceIdentityProvider);
  final uid = ref.watch(registeredUidProvider);
  return LocalFinance(
    ref.watch(databaseProvider),
    ownerScope: uid == null ? identity.guestScope : DeviceIdentity.accountScope(uid),
    deviceId: identity.deviceId,
    clock: ref.watch(clockProvider),
  );
});

/// This month's income (Finance tab).
final monthIncomeProvider = StreamProvider<List<Income>>((ref) {
  final now = ref.watch(clockProvider)();
  return ref.watch(localFinanceProvider).watchIncomeSince(DhakaTime.startOfMonth(now));
});

/// Payments of one ledger entry (its history sheet).
final ledgerPaymentsProvider = StreamProvider.family<List<LedgerPayment>, String>(
  (ref, ledgerId) => ref.watch(localFinanceProvider).watchPaymentsFor(ledgerId),
);
