import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bangla_digits.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../assistant/tools/records_query.dart';
import '../records/models.dart';
import 'budgets_savings.dart';
import 'local_finance.dart';
import 'spending_insights.dart';

final _insightExpensesProvider = StreamProvider<List<Expense>>(
  (ref) => ref.watch(recordsRepositoryProvider).watchExpensesSince(expensesSince(ref.watch(dhakaDayProvider))),
);
final _insightIncomeProvider = StreamProvider<List<Income>>((ref) {
  final now = ref.watch(dhakaDayProvider);
  return ref.watch(localFinanceProvider).watchIncomeSince(SpendingInsights.compute(now: now, expenses: const []).monthStart);
});
final _insightBudgetsProvider = StreamProvider<List<Budget>>((ref) => ref.watch(budgetsSavingsProvider).watchBudgets());

/// Finance → Insights (v1.5): this month against last month, where the money
/// goes, what grew, and a labelled month-end estimate. Read-only, computed on
/// the phone from the user's own records ([SpendingInsights]).
class SpendingInsightsScreen extends ConsumerWidget {
  const SpendingInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final en = lang == 'en';
    String t(String bn, String e) => en ? e : bn;
    String tk(int p) => Money.format(p, languageCode: lang);
    String n(int v) => en ? '$v' : toBanglaDigits('$v');
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final expenses = ref.watch(_insightExpensesProvider);
    final i = SpendingInsights.compute(
      now: now,
      expenses: expenses.value ?? const [],
      incomes: ref.watch(_insightIncomeProvider).value ?? const [],
      budgets: ref.watch(_insightBudgetsProvider).value ?? const [],
    );

    Widget stat(String label, String value, {Color? color, String? note}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: theme.textTheme.bodyLarge),
                if (note != null) Text(note, style: theme.textTheme.bodySmall),
              ]),
            ),
            const SizedBox(width: 8),
            Text(value, style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700, fontFeatures: BoloTheme.numberFeatures)),
          ]),
        );

    final maxCat = i.byCategory.isEmpty ? 1 : i.byCategory.first.value;
    final pct = i.changePercent;
    final rise = i.biggestRise;
    return Scaffold(
      appBar: AppBar(title: Text(t('খরচের বিশ্লেষণ', 'Spending insights'))),
      body: expenses.isLoading && !expenses.hasValue
          ? const Center(child: LoadingState())
          : ListView(key: const ValueKey('insightsList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
              Text(t('সব হিসাব এই ফোনেই, আপনার লেখা খরচ থেকে। কিছু কোথাও পাঠানো হয় না।', 'Worked out on this phone from the expenses you recorded. Nothing is sent anywhere.'),
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              if (i.isEmpty)
                BoloCard(child: Text(i.describe(lang)))
              else ...[
                BoloCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CardTitle(Icons.calendar_month_rounded, t('এই মাস', 'This month'), color: context.palette.sky),
                    const SizedBox(height: Space.xs),
                    stat(t('এ পর্যন্ত খরচ', 'Spent so far'), tk(i.thisMonth), note: t('${n(i.count)}টি খরচ, ${n(i.daysElapsed)} দিনে', '${i.count} expenses in ${i.daysElapsed} days')),
                    stat(t('দিনে গড়ে', 'Daily average'), tk(i.dailyAverage)),
                    if (pct != null)
                      stat(
                        t('গত মাসের এই সময়ের তুলনায়', 'Against this point last month'),
                        pct.abs() < 5 ? t('প্রায় সমান', 'about the same') : '${pct > 0 ? '+' : '−'}${n(pct.abs())}%',
                        color: pct >= 5 ? theme.colorScheme.error : (pct <= -5 ? context.palette.success : null),
                        note: t('তখন ছিল ${tk(i.lastMonthSamePoint)}', 'It was ${tk(i.lastMonthSamePoint)}'),
                      ),
                    if (i.projected != null)
                      stat(t('মাস শেষে আনুমানিক', 'Month-end estimate'), tk(i.projected!),
                          note: t('দিনের গড় × মাসের দিন; বড় এককালীন খরচে বদলাতে পারে', 'Daily average × days in the month; one-off big expenses change it')),
                    if (i.incomeThisMonth > 0)
                      stat(t('এ মাসের আয় থেকে বাকি', 'Left from this month’s income'), tk(i.incomeThisMonth - i.thisMonth),
                          color: i.incomeThisMonth >= i.thisMonth ? context.palette.success : theme.colorScheme.error),
                    stat(t('গত মাসে মোট', 'Last month in total'), tk(i.lastMonthTotal)),
                  ]),
                ),
                const SizedBox(height: 12),
                if (i.byCategory.isNotEmpty)
                  BoloCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CardTitle(Icons.pie_chart_outline_rounded, t('টাকা কোথায় যাচ্ছে', 'Where the money goes'), color: context.palette.accent),
                      const SizedBox(height: 8),
                      for (final e in i.byCategory)
                        Padding(
                          key: ValueKey('insightCat_${e.key.name}'),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(en ? _cap(categoryNameEn(e.key)) : categoryNameBn(e.key))),
                              Text(tk(e.value), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: BoloTheme.numberFeatures)),
                            ]),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(Radii.sm),
                              child: LinearProgressIndicator(value: e.value / maxCat, minHeight: 8),
                            ),
                            // Only when there is last month to compare with.
                            if (i.lastMonthTotal > 0)
                              Text(
                                t('গত মাসে এই সময়ে: ${tk(i.lastByCategory[e.key] ?? 0)}', 'This point last month: ${tk(i.lastByCategory[e.key] ?? 0)}'),
                                style: theme.textTheme.bodySmall,
                              ),
                          ]),
                        ),
                    ]),
                  ),
                if (rise != null || i.over.isNotEmpty || i.near.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  BoloCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CardTitle(Icons.visibility_outlined, t('লক্ষ রাখুন', 'Worth a look'), color: context.palette.warning),
                      if (rise != null)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.trending_up_rounded, color: theme.colorScheme.error),
                          title: Text(t('${categoryNameBn(rise.category)}-এ খরচ বেড়েছে', '${_cap(categoryNameEn(rise.category))} went up')),
                          subtitle: Text(t('${tk(rise.now)}, গত মাসে এই সময়ে ${tk(rise.before)}', '${tk(rise.now)}, against ${tk(rise.before)} by this point last month')),
                        ),
                      for (final b in i.over)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
                          title: Text(t('বাজেট পার: ${_budgetName(b, en)}', 'Over budget: ${_budgetName(b, en)}')),
                          subtitle: Text(t('${tk(-b.remainingPoisha)} বেশি', '${tk(-b.remainingPoisha)} over')),
                        ),
                      for (final b in i.near)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.info_outline_rounded),
                          title: Text(t('সীমার কাছে: ${_budgetName(b, en)}', 'Close to the limit: ${_budgetName(b, en)}')),
                          subtitle: Text(t('বাকি ${tk(b.remainingPoisha)}', '${tk(b.remainingPoisha)} left')),
                        ),
                    ]),
                  ),
                ],
                const SizedBox(height: 12),
                Text(t('বলোকে জিজ্ঞেস করুন: “টাকা কোথায় বেশি যাচ্ছে?”', 'Ask Bolo: “Where is my money going?”'), style: theme.textTheme.bodySmall),
              ],
            ]),
    );
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _budgetName(BudgetProgress b, bool en) => b.budget.category == null
      ? (en ? 'all spending' : 'সব খরচ')
      : (en ? categoryNameEn(b.budget.category!) : categoryNameBn(b.budget.category!));
}
