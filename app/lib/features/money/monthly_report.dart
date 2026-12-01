import '../../core/dhaka_time.dart';
import '../records/models.dart';
import 'budgets_savings.dart';
import 'local_finance.dart';

/// One month of the user's own money records (Finance → Monthly reports,
/// docs/16 § 16.11). Computed on the phone; every number is a sum of real
/// records, never an estimate. All months are Asia/Dhaka calendar months.
class MonthReport {
  const MonthReport({
    required this.start,
    required this.incomeTotal,
    required this.incomeBySource,
    required this.spentTotal,
    required this.spentByCategory,
    required this.biggestExpense,
    required this.repaidToYou,
    required this.youRepaid,
    this.savedPoisha = 0,
  });

  /// The first instant of the month (Dhaka).
  final DateTime start;
  final int incomeTotal;
  final Map<IncomeCategory, int> incomeBySource;
  final int spentTotal;

  /// Largest first.
  final List<MapEntry<ExpenseCategory, int>> spentByCategory;
  final Expense? biggestExpense;

  /// Debt payments made back to the user (receivable entries) / by the user.
  final int repaidToYou;
  final int youRepaid;

  /// Put into savings goals minus taken out, this month.
  final int savedPoisha;

  /// Income minus spending (can be negative).
  int get net => incomeTotal - spentTotal;

  bool get isEmpty => incomeTotal == 0 && spentTotal == 0 && repaidToYou == 0 && youRepaid == 0 && savedPoisha == 0;

  /// The first instant of the month [offset] months before the one containing [now].
  static DateTime monthStart(DateTime now, {int offset = 0}) {
    final d = DhakaTime.toDhaka(now);
    return DhakaTime.startOfMonth(DhakaTime.at(d.year, d.month - offset, 1, 12));
  }

  static MonthReport compute({
    required DateTime start,
    required List<Expense> expenses,
    required List<Income> incomes,
    required List<LedgerPayment> payments,
    List<SavingsDeposit> deposits = const [],
  }) {
    final s = DhakaTime.toDhaka(start);
    final end = DhakaTime.startOfMonth(DhakaTime.at(s.year, s.month + 1, 1, 12));
    bool inMonth(DateTime t) => !t.isBefore(start) && t.isBefore(end);

    final monthExpenses = expenses.where((e) => inMonth(e.spentAt)).toList();
    final monthIncome = incomes.where((i) => inMonth(i.receivedAt)).toList();
    final monthPayments = payments.where((p) => inMonth(p.paidAt)).toList();

    final byCategory = <ExpenseCategory, int>{};
    Expense? biggest;
    for (final e in monthExpenses) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amountPoisha;
      if (biggest == null || e.amountPoisha > biggest.amountPoisha) biggest = e;
    }
    final bySource = <IncomeCategory, int>{};
    for (final i in monthIncome) {
      bySource[i.category] = (bySource[i.category] ?? 0) + i.amountPoisha;
    }
    int sumPayments(LedgerDirection d) =>
        monthPayments.where((p) => p.direction == d).fold(0, (a, p) => a + p.amountPoisha);

    return MonthReport(
      start: start,
      incomeTotal: monthIncome.fold(0, (a, i) => a + i.amountPoisha),
      incomeBySource: bySource,
      spentTotal: monthExpenses.fold(0, (a, e) => a + e.amountPoisha),
      spentByCategory: byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      biggestExpense: biggest,
      repaidToYou: sumPayments(LedgerDirection.receivable),
      youRepaid: sumPayments(LedgerDirection.payable),
      savedPoisha: deposits.where((d) => inMonth(d.at)).fold(0, (a, d) => a + d.amountPoisha),
    );
  }
}
