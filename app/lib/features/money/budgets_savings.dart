import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../data/bolo_database.dart';
import '../../data/device_identity.dart';
import '../assistant/unlock_gate.dart';
import '../security/app_lock.dart';
import '../records/models.dart';

// Budgets and savings goals (schema 4, docs/16 § 16.12). Everything here is
// computed from the user's own records on this phone; nothing is suggested
// or invented, and money is written only after the user's Confirm.

/// A monthly spending limit. [category] null = all spending.
class Budget {
  const Budget({required this.id, required this.category, required this.limitPoisha});
  final String id;
  final ExpenseCategory? category;
  final int limitPoisha;
}

enum BudgetState { under, near, over }

/// How a budget stands this month, from the month's real expenses.
class BudgetProgress {
  const BudgetProgress(this.budget, this.spentPoisha);
  final Budget budget;
  final int spentPoisha;

  /// "Near" from this share of the limit.
  static const nearShare = 0.8;

  int get remainingPoisha => budget.limitPoisha - spentPoisha;
  double get share => budget.limitPoisha == 0 ? 0 : spentPoisha / budget.limitPoisha;
  BudgetState get state => spentPoisha > budget.limitPoisha
      ? BudgetState.over
      : (share >= nearShare ? BudgetState.near : BudgetState.under);

  /// [monthExpenses]: this month's expenses (already limited to the month).
  static List<BudgetProgress> forMonth(List<Budget> budgets, List<Expense> monthExpenses) => [
        for (final b in budgets)
          BudgetProgress(
            b,
            monthExpenses.where((e) => b.category == null || e.category == b.category).fold(0, (a, e) => a + e.amountPoisha),
          ),
      ];
}

class SavingsGoal {
  const SavingsGoal({required this.id, required this.name, required this.targetPoisha, required this.savedPoisha, this.deadline});
  final String id;
  final String name;
  final int targetPoisha;

  /// The sum of the goal's deposits and withdrawals (never below zero).
  final int savedPoisha;
  final DateTime? deadline;

  bool get reached => savedPoisha >= targetPoisha;
  double get share => targetPoisha == 0 ? 0 : (savedPoisha / targetPoisha).clamp(0, 1).toDouble();
  int get leftPoisha => reached ? 0 : targetPoisha - savedPoisha;
}

class SavingsDeposit {
  const SavingsDeposit({required this.id, required this.goalId, required this.amountPoisha, required this.at});
  final String id;
  final String goalId;

  /// Positive: put in. Negative: taken out.
  final int amountPoisha;
  final DateTime at;
}

/// Raised when money would be written without the user's Confirm.
class SavingsConfirmationRequired implements Exception {
  const SavingsConfirmationRequired();
}

/// A withdrawal larger than what is saved, or an invalid amount.
class SavingsAmountInvalid implements Exception {
  const SavingsAmountInvalid();
}

/// Budgets, goals and deposits in the local database, for one owner.
class BudgetsSavings {
  BudgetsSavings(
    this._db, {
    required this.ownerScope,
    required this.deviceId,
    required this.unlockCheck,
    DateTime Function() clock = DateTime.now,
  }) : _now = clock;

  final BoloDatabase _db;
  final String ownerScope;
  final String deviceId;

  /// Fail closed: nothing is written while the phone is locked or its state
  /// is unknown (docs/14 F1b), as in CommandSaver.
  final Future<bool> Function() unlockCheck;
  final DateTime Function() _now;

  int get _nowMs => _now().toUtc().millisecondsSinceEpoch;
  static DateTime _at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  Future<void> _requireUnlocked() async {
    var ok = false;
    try {
      ok = await unlockCheck();
    } catch (_) {
      ok = false;
    }
    if (!ok) throw const DeviceLocked();
  }

  // ---- budgets ----

  /// Overall budget first, then by category name order.
  Stream<List<Budget>> watchBudgets() {
    final q = _db.select(_db.budgets)..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull());
    return q.watch().map((rows) => rows
        .map((r) => Budget(id: r.id, category: r.category == 'all' ? null : ExpenseCategory.fromWire(r.category), limitPoisha: r.limitMinor))
        .toList()
      ..sort((a, b) {
        if (a.category == null) return -1;
        if (b.category == null) return 1;
        return a.category!.index.compareTo(b.category!.index);
      }));
  }

  /// One budget per category: sets a new one or changes the existing limit.
  Future<void> setBudget(ExpenseCategory? category, int limitPoisha, {required bool userConfirmed}) async {
    if (!userConfirmed) throw const SavingsConfirmationRequired();
    if (!Money.isValid(limitPoisha)) throw const SavingsAmountInvalid();
    await _requireUnlocked();
    final key = category?.wire ?? 'all';
    final now = _nowMs;
    await _db.transaction(() async {
      final existing = await (_db.select(_db.budgets)
            ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull() & t.category.equals(key)))
          .getSingleOrNull();
      if (existing != null) {
        await (_db.update(_db.budgets)..where((t) => t.id.equals(existing.id))).write(BudgetsCompanion(
              limitMinor: Value(limitPoisha),
              updatedAt: Value(now),
              rev: Value(existing.rev + 1),
              lastDeviceId: Value(deviceId),
            ));
      } else {
        await _db.into(_db.budgets).insert(BudgetsCompanion.insert(
              id: newRecordId(),
              ownerScope: ownerScope,
              createdAt: now,
              updatedAt: now,
              lastDeviceId: deviceId,
              category: key,
              limitMinor: limitPoisha,
            ));
      }
    });
  }

  Future<void> deleteBudget(String id) async {
    await _requireUnlocked();
    await _tombstone(_db.budgets, id);
  }

  // ---- goals ----

  /// Goals with what is saved in each; not yet reached first, then by name.
  /// One query over both tables, so it updates when either changes.
  Stream<List<SavingsGoal>> watchGoals() => _db
      .customSelect(
        'SELECT g.id, g.name, g.target_minor, g.deadline, '
        'COALESCE((SELECT SUM(d.amount_minor) FROM savings_deposits d '
        'WHERE d.goal_id = g.id AND d.owner_scope = g.owner_scope AND d.deleted_at IS NULL), 0) AS saved '
        'FROM savings_goals g WHERE g.owner_scope = ? AND g.deleted_at IS NULL',
        variables: [Variable<String>(ownerScope)],
        readsFrom: {_db.savingsGoals, _db.savingsDeposits},
      )
      .watch()
      .map((rows) => rows
          .map((r) => SavingsGoal(
                id: r.read<String>('id'),
                name: r.read<String>('name'),
                targetPoisha: r.read<int>('target_minor'),
                savedPoisha: r.read<int>('saved').clamp(0, Money.maxPoisha),
                deadline: r.readNullable<int>('deadline') == null ? null : _at(r.read<int>('deadline')),
              ))
          .toList()
        ..sort((a, b) {
          if (a.reached != b.reached) return a.reached ? 1 : -1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }));

  Future<String> addGoal({required String name, required int targetPoisha, DateTime? deadline}) async {
    final n = name.trim();
    if (n.isEmpty || !Money.isValid(targetPoisha)) throw const SavingsAmountInvalid();
    await _requireUnlocked();
    final id = newRecordId();
    final now = _nowMs;
    await _db.into(_db.savingsGoals).insert(SavingsGoalsCompanion.insert(
          id: id,
          ownerScope: ownerScope,
          createdAt: now,
          updatedAt: now,
          lastDeviceId: deviceId,
          name: n.length > 80 ? n.substring(0, 80) : n,
          targetMinor: targetPoisha,
          deadline: Value(deadline?.toUtc().millisecondsSinceEpoch),
        ));
    return id;
  }

  /// Deletes the goal and its history ("Delete this goal and its history?"):
  /// both are tombstoned together, never removed from the file.
  Future<void> deleteGoal(String id) async {
    await _requireUnlocked();
    await _db.transaction(() async {
      await _tombstone(_db.savingsGoals, id);
      final now = _nowMs;
      await (_db.update(_db.savingsDeposits)
            ..where((t) => t.goalId.equals(id) & t.ownerScope.equals(ownerScope) & t.deletedAt.isNull()))
          .write(RawValuesInsertable<SavingsDepositRow>({
        'deleted_at': Variable<int>(now),
        'updated_at': Variable<int>(now),
        'rev': _db.savingsDeposits.rev + const Constant(1),
        'last_device_id': Variable<String>(deviceId),
      }));
    });
  }

  /// Puts money in (positive) or takes it out (negative). Money: only after
  /// the user's Confirm, and never more out than is saved.
  Future<void> deposit(String goalId, int amountPoisha, {required bool userConfirmed}) async {
    if (!userConfirmed) throw const SavingsConfirmationRequired();
    if (amountPoisha == 0 || !Money.isValid(amountPoisha.abs())) throw const SavingsAmountInvalid();
    await _requireUnlocked();
    await _db.transaction(() async {
      final goal = await (_db.select(_db.savingsGoals)
            ..where((t) => t.id.equals(goalId) & t.ownerScope.equals(ownerScope) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (goal == null) throw const SavingsAmountInvalid();
      if (amountPoisha < 0) {
        final saved = (await (_db.select(_db.savingsDeposits)
                  ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull() & t.goalId.equals(goalId)))
                .get())
            .fold(0, (a, d) => a + d.amountMinor);
        if (-amountPoisha > saved) throw const SavingsAmountInvalid();
      }
      final now = _nowMs;
      await _db.into(_db.savingsDeposits).insert(SavingsDepositsCompanion.insert(
            id: newRecordId(),
            ownerScope: ownerScope,
            createdAt: now,
            updatedAt: now,
            lastDeviceId: deviceId,
            goalId: goalId,
            amountMinor: amountPoisha,
            depositedAt: now,
          ));
    });
  }

  Stream<List<SavingsDeposit>> watchDepositsFor(String goalId) => (_db.select(_db.savingsDeposits)
        ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull() & t.goalId.equals(goalId))
        ..orderBy([(t) => OrderingTerm.desc(t.depositedAt)]))
      .watch()
      .map((rows) => rows.map(_deposit).toList());

  /// Deposits of goals that still exist (a goal deleted by v1.4.0 left its
  /// deposits untouched; the join keeps them out of the monthly report).
  Stream<List<SavingsDeposit>> watchDepositsSince(DateTime since) {
    final d = _db.savingsDeposits, g = _db.savingsGoals;
    final q = _db.select(d).join([
      innerJoin(g, g.id.equalsExp(d.goalId) & g.ownerScope.equalsExp(d.ownerScope) & g.deletedAt.isNull(), useColumns: false),
    ])
      ..where(d.ownerScope.equals(ownerScope) & d.deletedAt.isNull() & d.depositedAt.isBiggerOrEqualValue(since.toUtc().millisecondsSinceEpoch));
    return q.watch().map((rows) => rows.map((r) => _deposit(r.readTable(d))).toList());
  }

  static SavingsDeposit _deposit(SavingsDepositRow r) =>
      SavingsDeposit(id: r.id, goalId: r.goalId, amountPoisha: r.amountMinor, at: _at(r.depositedAt));

  Future<void> _tombstone<T extends Table, D>(TableInfo<T, D> table, String id) {
    final cols = table.columnsByName;
    final idCol = cols['id']! as GeneratedColumn<String>;
    final ownerCol = cols['owner_scope']! as GeneratedColumn<String>;
    final revCol = cols['rev']! as GeneratedColumn<int>;
    return (_db.update(table)..where((_) => idCol.equals(id) & ownerCol.equals(ownerScope))).write(RawValuesInsertable<D>({
      'deleted_at': Variable<int>(_nowMs),
      'updated_at': Variable<int>(_nowMs),
      'rev': revCol + const Constant(1),
      'last_device_id': Variable<String>(deviceId),
    }));
  }
}

final budgetsSavingsProvider = Provider<BudgetsSavings>((ref) {
  final identity = ref.watch(deviceIdentityProvider);
  final uid = ref.watch(registeredUidProvider);
  return BudgetsSavings(
    ref.watch(databaseProvider),
    ownerScope: uid == null ? identity.guestScope : DeviceIdentity.accountScope(uid),
    deviceId: identity.deviceId,
    unlockCheck: ref.watch(unlockCheckProvider),
    clock: ref.watch(clockProvider),
  );
});

final budgetsProvider = StreamProvider<List<Budget>>((ref) => ref.watch(budgetsSavingsProvider).watchBudgets());

/// This month's progress for every budget, from this month's expenses.
final budgetProgressProvider = Provider<List<BudgetProgress>>((ref) => BudgetProgress.forMonth(
      ref.watch(budgetsProvider).value ?? const [],
      ref.watch(monthExpensesProvider).value ?? const [],
    ));

final savingsGoalsProvider = StreamProvider<List<SavingsGoal>>((ref) => ref.watch(budgetsSavingsProvider).watchGoals());

final savingsDepositsProvider = StreamProvider.family<List<SavingsDeposit>, String>(
  (ref, goalId) => ref.watch(budgetsSavingsProvider).watchDepositsFor(goalId),
);
