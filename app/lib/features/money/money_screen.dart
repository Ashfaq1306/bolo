import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/depth_card.dart';
import '../../l10n/app_localizations.dart';
import '../command/confirmation_sheet.dart';
import '../command/parsed_command.dart';
import '../receipt/scan_flow.dart';
import '../assistant/unlock_gate.dart';
import '../records/models.dart';
import 'budgets_savings.dart';
import 'local_finance.dart';

/// Expenses for the month plus the receivable/payable ledger.
class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key, this.title, this.header});

  /// Shown as the app-bar title instead of the default (the shell's tab name).
  final String? title;

  /// Shown above the screen's own content (the shell's "Coming to Bolo" strip).
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final expenses = ref.watch(monthExpensesProvider).value ?? const <Expense>[];
    final ledger = ref.watch(openLedgerProvider).value ?? const <LedgerEntry>[];
    final summary = ref.watch(dailySummaryProvider);
    final incomes = ref.watch(monthIncomeProvider).value ?? const <Income>[];
    final incomeTotal = incomes.fold(0, (a, i) => a + i.amountPoisha);
    // Budgets this month that are close to or over their limit.
    final watch = ref.watch(budgetProgressProvider).where((p) => p.state != BudgetState.under).toList();

    final byCategory = <ExpenseCategory, int>{};
    for (final e in expenses) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amountPoisha;
    }
    final sortedCats = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final monthTotal = summary.spentMonthPoisha;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(title ?? l.navMoney),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: l.scanReceipt,
            icon: const Icon(Icons.document_scanner_rounded),
            onPressed: () => scanReceiptFlow(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'addMoney',
        onPressed: () => showConfirmationSheet(context, ref, const ParsedCommand(intent: CommandIntent.addExpense)),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.addManually),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: [
        ?header,
        DepthCard(
          accent: BoloColors.violet,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.expensesTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(Money.format(monthTotal, languageCode: lang),
                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            if (sortedCats.isEmpty) Text(l.noExpenses),
            // Category bars: a simple, accessible "chart" (text + bar).
            for (final entry in sortedCats)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Icon(categoryIcon(entry.key), size: 18),
                  const SizedBox(width: 8),
                  // Flexible label (was a fixed 96 dp, which overflowed with
                  // large text on small phones); the amount is never cut.
                  Flexible(flex: 2, fit: FlexFit.tight, child: Text(l.category(entry.key), overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: monthTotal == 0 ? 0 : entry.value / monthTotal,
                        minHeight: 10,
                        color: BoloColors.teal,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(Money.format(entry.value, languageCode: lang)),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        for (final e in expenses.take(30))
          ListTile(
            leading: CircleAvatar(child: Icon(categoryIcon(e.category), size: 20)),
            title: Text(e.note.isEmpty ? l.category(e.category) : e.note),
            subtitle: Text(DhakaTime.formatDate(e.spentAt, lang)),
            trailing: Text(Money.format(e.amountPoisha, languageCode: lang),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        for (final p in watch)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(key: ValueKey('budgetWarning-${p.budget.category?.wire ?? 'all'}'), children: [
              Icon(Icons.warning_amber_rounded, color: p.state == BudgetState.over ? theme.colorScheme.error : BoloColors.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${p.budget.category == null ? l.budgetAll : l.category(p.budget.category!)}: '
                  '${p.state == BudgetState.over ? l.budgetOver(Money.format(-p.remainingPoisha, languageCode: lang)) : '${l.budgetNear} · ${l.budgetLeft(Money.format(p.remainingPoisha, languageCode: lang))}'}',
                ),
              ),
            ]),
          ),
        const SizedBox(height: 16),
        // Income this month (Finance v2; on this phone only).
        DepthCard(
          key: const ValueKey('incomeCard'),
          accent: BoloColors.receive,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Wraps: on a small phone with large text the button goes below.
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(l.incomeThisMonth, style: theme.textTheme.titleMedium),
              TextButton.icon(
                key: const ValueKey('addIncome'),
                onPressed: () => showConfirmationSheet(context, ref, const ParsedCommand(intent: CommandIntent.addIncome)),
                icon: const Icon(Icons.add_rounded),
                label: Text(l.addIncome),
              ),
            ]),
            Text(Money.format(incomeTotal, languageCode: lang),
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: BoloColors.receive)),
            if (incomes.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.incomeEmpty)),
            for (final i in incomes.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(incomeCategoryIcon(i.category)),
                title: Text(i.note.isEmpty ? l.incomeCategory(i.category) : i.note),
                subtitle: Text(DhakaTime.formatDate(i.receivedAt, lang)),
                trailing: Text(Money.format(i.amountPoisha, languageCode: lang),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text(l.ledgerTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          TextButton.icon(
            onPressed: () => showConfirmationSheet(context, ref, const ParsedCommand(intent: CommandIntent.addReceivable)),
            icon: const Icon(Icons.add_rounded),
            label: Text(l.addManually),
          ),
        ]),
        if (ledger.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(l.noLedger)),
        for (final e in ledger)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DepthCard(
              accent: e.direction == LedgerDirection.receivable ? BoloColors.receive : BoloColors.pay,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                leading: Icon(
                  e.direction == LedgerDirection.receivable ? Icons.call_received_rounded : Icons.call_made_rounded,
                  color: e.direction == LedgerDirection.receivable ? BoloColors.receive : BoloColors.pay,
                ),
                title: Text('${e.person} · ${Money.format(e.amountPoisha, languageCode: lang)}'),
                subtitle: Text([
                  e.direction == LedgerDirection.receivable ? l.intentReceivable : l.intentPayable,
                  if (e.dueAt != null) DhakaTime.formatDate(e.dueAt!, lang),
                  if (e.note.isNotEmpty) e.note,
                ].join(' · ')),
                onTap: () => _showPayments(context, e),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    key: ValueKey('pay-${e.id}'),
                    tooltip: l.recordPayment,
                    icon: const Icon(Icons.payments_rounded),
                    // A part-payment goes through the card and Confirm, like all money.
                    onPressed: () => showConfirmationSheet(
                      context,
                      ref,
                      ParsedCommand(intent: CommandIntent.settleLedger, person: e.person),
                      settleEntryId: e.id,
                    ),
                  ),
                  IconButton(
                    key: ValueKey('settle-${e.id}'),
                    tooltip: l.settle,
                    icon: const Icon(Icons.handshake_rounded),
                    onPressed: () => _settle(context, ref, e, lang),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  /// Settling money is financial too: always an explicit confirmation.
  Future<void> _settle(BuildContext context, WidgetRef ref, LedgerEntry e, String lang) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.settle),
        content: Text(l.settleConfirm(e.person, Money.format(e.amountPoisha, languageCode: lang))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.confirm)),
        ],
      ),
    );
    if (ok != true) return;
    // Through the saver: the unlock check, and the payment kept in the history.
    try {
      await ref.read(commandSaverProvider).save(
            ParsedCommand(intent: CommandIntent.settleLedger, person: e.person),
            userConfirmed: true,
            settleEntryId: e.id,
          );
    } on DeviceLocked {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.needUnlock), persist: false));
    }
  }

  /// The payments recorded for one debt (on this phone).
  void _showPayments(BuildContext context, LedgerEntry e) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => _PaymentsSheet(entry: e),
      );
}

class _PaymentsSheet extends ConsumerWidget {
  const _PaymentsSheet({required this.entry});
  final LedgerEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final payments = ref.watch(ledgerPaymentsProvider(entry.id)).value ?? const <LedgerPayment>[];
    final paid = payments.fold(0, (a, p) => a + p.amountPoisha);
    return SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
        Text('${entry.person} · ${Money.format(entry.amountPoisha, languageCode: lang)}', style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(l.paymentHistory, style: theme.textTheme.titleSmall),
        if (payments.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(l.paymentHistoryEmpty)),
        for (final p in payments)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.payments_rounded),
            title: Text(Money.format(p.amountPoisha, languageCode: lang)),
            subtitle: Text([DhakaTime.formatDate(p.paidAt, lang), if (p.settled) l.paymentSettled].join(' · ')),
          ),
        if (paid > 0) Text(l.paidSoFar(Money.format(paid, languageCode: lang)), style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Text(l.financeLocalNote, style: theme.textTheme.bodySmall),
      ]),
    );
  }
}
