import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/dhaka_time.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../records/models.dart';
import 'budgets_savings.dart';
import 'local_finance.dart';
import 'monthly_report.dart';

/// How many months the report can look back (including this one).
const reportMonths = 12;

DateTime _since(Ref ref) => MonthReport.monthStart(ref.watch(dhakaDayProvider), offset: reportMonths - 1);

final _reportExpensesProvider = StreamProvider<List<Expense>>(
  (ref) => ref.watch(recordsRepositoryProvider).watchExpensesSince(_since(ref)),
);
final _reportIncomeProvider = StreamProvider<List<Income>>(
  (ref) => ref.watch(localFinanceProvider).watchIncomeSince(_since(ref)),
);
final _reportPaymentsProvider = StreamProvider<List<LedgerPayment>>(
  (ref) => ref.watch(localFinanceProvider).watchPaymentsSince(_since(ref)),
);
final _reportDepositsProvider = StreamProvider<List<SavingsDeposit>>(
  (ref) => ref.watch(budgetsSavingsProvider).watchDepositsSince(_since(ref)),
);

/// Finance → Monthly reports. Loaded only when opened.
class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  ConsumerState<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  int _offset = 0; // 0 = this month

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final report = MonthReport.compute(
      start: MonthReport.monthStart(now, offset: _offset),
      expenses: ref.watch(_reportExpensesProvider).value ?? const [],
      incomes: ref.watch(_reportIncomeProvider).value ?? const [],
      payments: ref.watch(_reportPaymentsProvider).value ?? const [],
      deposits: ref.watch(_reportDepositsProvider).value ?? const [],
    );
    String tk(int p) => Money.format(p, languageCode: lang);
    String monthName(int offset) => DateFormat.yMMMM(lang).format(DhakaTime.toDhaka(MonthReport.monthStart(now, offset: offset)));

    Widget row(String label, int poisha, {Color? color, IconData? icon, bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            if (icon != null) ...[Icon(icon, size: 18, color: color), const SizedBox(width: 8)],
            Expanded(child: Text(label, style: bold ? theme.textTheme.titleMedium : null)),
            const SizedBox(width: 8),
            Text(tk(poisha),
                style: (bold ? theme.textTheme.titleMedium : theme.textTheme.bodyLarge)
                    ?.copyWith(color: color, fontWeight: FontWeight.w700, fontFeatures: BoloTheme.numberFeatures)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.featureMonthlyReportsName)),
      body: ListView(key: const ValueKey('reportList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
        DropdownButtonFormField<int>(
          key: const ValueKey('reportMonth'),
          initialValue: _offset,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.reportMonth),
          items: [for (var i = 0; i < reportMonths; i++) DropdownMenuItem(value: i, child: Text(monthName(i)))],
          onChanged: (v) => setState(() => _offset = v ?? 0),
        ),
        const SizedBox(height: 16),
        if (report.isEmpty)
          BoloCard(key: const ValueKey('reportEmpty'), child: EmptyState(icon: Icons.insert_chart_outlined_rounded, title: l.reportEmpty))
        else ...[
          BoloCard(
            child: Column(children: [
              row(l.reportIncome, report.incomeTotal, color: context.palette.receive, icon: Icons.south_west_rounded),
              row(l.reportSpent, report.spentTotal, color: context.palette.pay, icon: Icons.north_east_rounded),
              const Divider(),
              row(l.reportNet, report.net, bold: true, color: report.net < 0 ? theme.colorScheme.error : null),
              if (report.savedPoisha != 0) row(l.reportSaved, report.savedPoisha, icon: Icons.savings_rounded),
            ]),
          ),
          if (report.spentByCategory.isNotEmpty) ...[
            _Header(l.reportByCategory),
            BoloCard(
              child: Column(children: [
                for (final e in report.spentByCategory) row(l.category(e.key), e.value, icon: categoryIcon(e.key)),
                if (report.biggestExpense case final b?) ...[
                  const Divider(),
                  row('${l.reportBiggest}: ${b.note.isEmpty ? l.category(b.category) : b.note}', b.amountPoisha),
                ],
              ]),
            ),
          ],
          if (report.incomeBySource.isNotEmpty) ...[
            _Header(l.reportIncomeBySource),
            BoloCard(
              child: Column(children: [
                for (final e in report.incomeBySource.entries) row(l.incomeCategory(e.key), e.value, icon: incomeCategoryIcon(e.key)),
              ]),
            ),
          ],
          if (report.repaidToYou > 0 || report.youRepaid > 0) ...[
            _Header(l.paymentHistory),
            BoloCard(
              child: Column(children: [
                if (report.repaidToYou > 0) row(l.reportRepaidToYou, report.repaidToYou, color: context.palette.receive, icon: Icons.call_received_rounded),
                if (report.youRepaid > 0) row(l.reportYouRepaid, report.youRepaid, color: context.palette.pay, icon: Icons.call_made_rounded),
              ]),
            ),
          ],
        ],
        const SizedBox(height: 16),
        Text(l.financeLocalNote, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => SectionHeader(text);
}
