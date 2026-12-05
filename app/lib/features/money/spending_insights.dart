import '../../core/bangla_digits.dart';
import '../../core/dhaka_time.dart';
import '../../core/money.dart';
import '../records/models.dart';
import 'budgets_savings.dart';
import 'local_finance.dart';

/// Spending insights (v1.5, Finance → Insights and "where is my money
/// going?"). Computed on the phone from the user's own records; every number
/// is a sum of real expenses. The only estimate is the month-end projection,
/// which is labelled as one and shown only after a week with enough entries.
class SpendingInsights {
  const SpendingInsights({
    required this.monthStart,
    required this.daysElapsed,
    required this.daysInMonth,
    required this.thisMonth,
    required this.count,
    required this.lastMonthSamePoint,
    required this.lastMonthTotal,
    required this.byCategory,
    required this.lastByCategory,
    required this.incomeThisMonth,
    required this.budgets,
  });

  final DateTime monthStart;

  /// Days of this month so far, today included (1 on the 1st).
  final int daysElapsed;
  final int daysInMonth;

  /// This month's spending so far, and how many expenses.
  final int thisMonth;
  final int count;

  /// Last month up to the same point (same time since the 1st), and all of it.
  final int lastMonthSamePoint;
  final int lastMonthTotal;

  /// This month by category, largest first.
  final List<MapEntry<ExpenseCategory, int>> byCategory;

  /// Last month by category, up to the same point.
  final Map<ExpenseCategory, int> lastByCategory;
  final int incomeThisMonth;
  final List<BudgetProgress> budgets;

  /// Enough data for a projection: a week in, at least 5 expenses.
  static const minDaysForProjection = 7;
  static const minExpensesForProjection = 5;

  /// A category "went up" by at least this much and this share.
  static const risePoisha = 50000; // ৳500
  static const risePercent = 30;

  bool get isEmpty => thisMonth == 0 && lastMonthTotal == 0;

  int get dailyAverage => daysElapsed == 0 ? 0 : thisMonth ~/ daysElapsed;

  /// Change against last month at the same point, in percent; null without last month's data.
  int? get changePercent => lastMonthSamePoint == 0 ? null : ((thisMonth - lastMonthSamePoint) * 100 / lastMonthSamePoint).round();

  /// Spending by the end of the month at this month's daily average, or null when too early.
  int? get projected =>
      daysElapsed >= minDaysForProjection && count >= minExpensesForProjection ? dailyAverage * daysInMonth : null;

  MapEntry<ExpenseCategory, int>? get top => byCategory.isEmpty ? null : byCategory.first;
  int get topSharePercent => thisMonth == 0 || top == null ? 0 : (top!.value * 100 / thisMonth).round();

  /// The category that grew the most against last month (at the same point), if any grew enough.
  ({ExpenseCategory category, int now, int before})? get biggestRise {
    ({ExpenseCategory category, int now, int before})? best;
    for (final e in byCategory) {
      final before = lastByCategory[e.key] ?? 0;
      final up = e.value - before;
      if (up < risePoisha || before == 0 || up * 100 < before * risePercent) continue;
      if (best == null || up > best.now - best.before) best = (category: e.key, now: e.value, before: before);
    }
    return best;
  }

  List<BudgetProgress> get over => budgets.where((b) => b.state == BudgetState.over).toList();
  List<BudgetProgress> get near => budgets.where((b) => b.state == BudgetState.near).toList();

  static SpendingInsights compute({
    required DateTime now,
    required List<Expense> expenses,
    List<Income> incomes = const [],
    List<Budget> budgets = const [],
  }) {
    final monthStart = DhakaTime.startOfMonth(now);
    final d = DhakaTime.toDhaka(monthStart);
    final lastStart = DhakaTime.startOfMonth(DhakaTime.at(d.year, d.month - 1, 1, 12));
    final nextStart = DhakaTime.startOfMonth(DhakaTime.at(d.year, d.month + 1, 1, 12));
    final daysInMonth = DhakaTime.toDhaka(nextStart.subtract(const Duration(hours: 12))).day;
    final daysElapsed = DhakaTime.toDhaka(now).day;
    // Same point last month: as long after the 1st as now is (never past the month).
    var samePoint = lastStart.add(now.difference(monthStart));
    if (samePoint.isAfter(monthStart)) samePoint = monthStart;

    var thisMonth = 0, count = 0, lastSame = 0, lastTotal = 0;
    final byCat = <ExpenseCategory, int>{};
    final lastByCat = <ExpenseCategory, int>{};
    final monthExpenses = <Expense>[];
    for (final e in expenses) {
      final t = e.spentAt;
      if (!t.isBefore(monthStart) && !t.isAfter(now)) {
        thisMonth += e.amountPoisha;
        count++;
        byCat[e.category] = (byCat[e.category] ?? 0) + e.amountPoisha;
        monthExpenses.add(e);
      } else if (!t.isBefore(lastStart) && t.isBefore(monthStart)) {
        lastTotal += e.amountPoisha;
        if (t.isBefore(samePoint)) {
          lastSame += e.amountPoisha;
          lastByCat[e.category] = (lastByCat[e.category] ?? 0) + e.amountPoisha;
        }
      }
    }
    final income = incomes.where((i) => !i.receivedAt.isBefore(monthStart) && !i.receivedAt.isAfter(now)).fold(0, (a, i) => a + i.amountPoisha);
    return SpendingInsights(
      monthStart: monthStart,
      daysElapsed: daysElapsed,
      daysInMonth: daysInMonth,
      thisMonth: thisMonth,
      count: count,
      lastMonthSamePoint: lastSame,
      lastMonthTotal: lastTotal,
      byCategory: byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      lastByCategory: lastByCat,
      incomeThisMonth: income,
      budgets: BudgetProgress.forMonth(budgets, monthExpenses),
    );
  }

  /// The spoken/shown summary: the most useful 3–6 sentences, in [lang].
  String describe(String lang) {
    final en = lang == 'en';
    String tk(int p) => Money.format(p, languageCode: lang);
    String n(int v) => en ? '$v' : toBanglaDigits('$v');
    if (isEmpty) {
      return en
          ? 'There are no expenses recorded this month or last month yet, so there is nothing to analyse. Add expenses by voice, like "lunch 250 taka".'
          : 'এই মাসে বা গত মাসে কোনো খরচ লেখা নেই, তাই বিশ্লেষণ করার কিছু নেই। মুখে বলেই খরচ যোগ করুন, যেমন "দুপুরের খাবার ২৫০ টাকা"।';
    }
    final out = <String>[];
    if (thisMonth == 0) {
      out.add(en ? 'Nothing recorded this month yet (last month: ${tk(lastMonthTotal)}).' : 'এই মাসে এখনো কোনো খরচ লেখা নেই (গত মাসে ছিল ${tk(lastMonthTotal)})।');
    } else {
      out.add(en
          ? 'This month so far: ${tk(thisMonth)} in ${n(count)} ${count == 1 ? 'expense' : 'expenses'}, about ${tk(dailyAverage)} a day.'
          : 'এই মাসে এ পর্যন্ত ${tk(thisMonth)} খরচ (${n(count)}টি), দিনে গড়ে প্রায় ${tk(dailyAverage)}।');
      final pct = changePercent;
      if (pct != null) {
        if (pct.abs() < 5) {
          out.add(en ? 'That is about the same as by this point last month.' : 'গত মাসের এই সময়ের প্রায় সমান।');
        } else if (pct > 0) {
          out.add(en
              ? "That's $pct% more than by this point last month (${tk(lastMonthSamePoint)})."
              : 'গত মাসের এই সময়ের (${tk(lastMonthSamePoint)}) চেয়ে ${n(pct)}% বেশি।');
        } else {
          out.add(en
              ? "That's ${-pct}% less than by this point last month (${tk(lastMonthSamePoint)})."
              : 'গত মাসের এই সময়ের (${tk(lastMonthSamePoint)}) চেয়ে ${n(-pct)}% কম।');
        }
      }
      final t = top;
      if (t != null && byCategory.length > 1) {
        out.add(en
            ? 'Most of it goes to ${categoryNameEn(t.key)}: ${tk(t.value)} ($topSharePercent%).'
            : 'সবচেয়ে বেশি যাচ্ছে ${categoryNameBn(t.key)}-এ: ${tk(t.value)} (${n(topSharePercent)}%)।');
      }
      final rise = biggestRise;
      if (rise != null) {
        out.add(en
            ? '${categoryNameEn(rise.category)} went up the most: ${tk(rise.now)}, against ${tk(rise.before)} by this point last month.'
            : '${categoryNameBn(rise.category)}-এ খরচ সবচেয়ে বেড়েছে: ${tk(rise.now)}, গত মাসে এই সময়ে ছিল ${tk(rise.before)}।');
      }
      final p = projected;
      if (p != null) {
        out.add(en ? 'At this pace the month would end at about ${tk(p)} (an estimate).' : 'এভাবে চললে মাস শেষে মোট প্রায় ${tk(p)} হতে পারে (আনুমানিক)।');
      }
      if (incomeThisMonth > 0) {
        final left = incomeThisMonth - thisMonth;
        out.add(left >= 0
            ? (en ? 'Income recorded this month: ${tk(incomeThisMonth)}, so ${tk(left)} is left.' : 'এ মাসের লেখা আয় ${tk(incomeThisMonth)}, অর্থাৎ ${tk(left)} বাকি।')
            : (en ? 'Spending is ${tk(-left)} above the income recorded this month (${tk(incomeThisMonth)}).' : 'এ মাসের লেখা আয়ের (${tk(incomeThisMonth)}) চেয়ে ${tk(-left)} বেশি খরচ হয়েছে।'));
      }
    }
    String names(List<BudgetProgress> l) => l
        .map((b) => b.budget.category == null ? (en ? 'all spending' : 'সব খরচ') : (en ? categoryNameEn(b.budget.category!) : categoryNameBn(b.budget.category!)))
        .join(', ');
    if (over.isNotEmpty) out.add(en ? 'Over budget: ${names(over)}.' : 'বাজেট পার হয়েছে: ${names(over)}।');
    if (near.isNotEmpty) out.add(en ? 'Close to the limit: ${names(near)}.' : 'সীমার কাছাকাছি: ${names(near)}।');
    return out.join(' ');
  }
}

String categoryNameEn(ExpenseCategory c) => switch (c) {
      ExpenseCategory.food => 'food',
      ExpenseCategory.transport => 'transport',
      ExpenseCategory.bills => 'bills',
      ExpenseCategory.shopping => 'shopping',
      ExpenseCategory.health => 'health',
      ExpenseCategory.education => 'education',
      ExpenseCategory.mobileRecharge => 'mobile recharge',
      ExpenseCategory.family => 'family',
      ExpenseCategory.other => 'other things',
    };

String categoryNameBn(ExpenseCategory c) => switch (c) {
      ExpenseCategory.food => 'খাবার',
      ExpenseCategory.transport => 'যাতায়াত',
      ExpenseCategory.bills => 'বিল',
      ExpenseCategory.shopping => 'কেনাকাটা',
      ExpenseCategory.health => 'স্বাস্থ্য',
      ExpenseCategory.education => 'শিক্ষা',
      ExpenseCategory.mobileRecharge => 'মোবাইল রিচার্জ',
      ExpenseCategory.family => 'পরিবার',
      ExpenseCategory.other => 'অন্যান্য',
    };
