import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/labels.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/unlock_gate.dart';
import '../records/models.dart';
import 'budgets_savings.dart';

/// Finance → Budgets: monthly limits and how this month is going.
/// [initialCategory]/[initialAmountTaka]: from "set a food budget of 6000
/// taka": the editor opens pre-filled, and nothing is saved until Save.
class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key, this.initialCategory, this.initialAmountTaka, this.openEditor = false});
  final ExpenseCategory? initialCategory;
  final int? initialAmountTaka;

  /// Open the editor right away (asked by voice).
  final bool openEditor;

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.openEditor) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _edit(category: widget.initialCategory, limitPoisha: widget.initialAmountTaka == null ? null : widget.initialAmountTaka! * 100);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final progress = ref.watch(budgetProgressProvider);
    String tk(int p) => Money.format(p, languageCode: lang);

    return Scaffold(
      appBar: AppBar(title: Text(l.featureBudgetsName)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budgetAdd',
        onPressed: () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.budgetSet),
      ),
      body: ListView(key: const ValueKey('budgetsList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 96), children: [
        Text(l.budgetHonest, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        if (progress.isEmpty)
          BoloCard(
            key: const ValueKey('budgetsEmpty'),
            child: EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.budgetsEmpty),
          ),
        for (final p in progress)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BoloCard(
              key: ValueKey('budget-${p.budget.category?.wire ?? 'all'}'),
              // Only a budget that needs attention gets a coloured edge.
              accent: switch (p.state) {
                BudgetState.over => theme.colorScheme.error,
                BudgetState.near => context.palette.warning,
                BudgetState.under => null,
              },
              onTap: () => _edit(category: p.budget.category, limitPoisha: p.budget.limitPoisha, existing: p.budget),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  IconBadge(p.budget.category == null ? Icons.account_balance_wallet_rounded : categoryIcon(p.budget.category!),
                      color: context.palette.sky, size: 32),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Text(p.budget.category == null ? l.budgetAll : l.category(p.budget.category!),
                        style: theme.textTheme.titleMedium),
                  ),
                  IconButton(
                    key: ValueKey('budgetDelete-${p.budget.category?.wire ?? 'all'}'),
                    tooltip: l.delete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _delete(p.budget),
                  ),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.sm),
                  child: LinearProgressIndicator(
                    value: p.share.clamp(0, 1).toDouble(),
                    minHeight: 8,
                    color: p.state == BudgetState.over ? theme.colorScheme.error : (p.state == BudgetState.near ? context.palette.warning : context.palette.accent),
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 8),
                Text(l.budgetSpentOf(tk(p.spentPoisha), tk(p.budget.limitPoisha))),
                // Said in words too: never colour alone.
                Text(
                  switch (p.state) {
                    BudgetState.over => l.budgetOver(tk(-p.remainingPoisha)),
                    BudgetState.near => '${l.budgetNear} · ${l.budgetLeft(tk(p.remainingPoisha))}',
                    BudgetState.under => l.budgetLeft(tk(p.remainingPoisha)),
                  },
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: p.state == BudgetState.over ? theme.colorScheme.error : null,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> _edit({ExpenseCategory? category, int? limitPoisha, Budget? existing}) async {
    final saved = await showModalBottomSheet<(ExpenseCategory?, int)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _BudgetEditor(category: category, limitPoisha: limitPoisha, locked: existing != null),
    );
    if (saved == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    try {
      // userConfirmed: only because the user tapped Save in the editor.
      await ref.read(budgetsSavingsProvider).setBudget(saved.$1, saved.$2, userConfirmed: true);
    } on DeviceLocked {
      messenger.showSnackBar(SnackBar(content: Text(l.needUnlock), persist: false));
    }
  }

  Future<void> _delete(Budget b) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.budgetDeleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(key: const ValueKey('budgetDeleteConfirm'), onPressed: () => Navigator.pop(c, true), child: Text(l.delete)),
        ],
      ),
    );
    if (ok == true) await ref.read(budgetsSavingsProvider).deleteBudget(b.id);
  }
}

class _BudgetEditor extends StatefulWidget {
  const _BudgetEditor({this.category, this.limitPoisha, this.locked = false});
  final ExpenseCategory? category;
  final int? limitPoisha;

  /// Changing an existing budget: the category stays.
  final bool locked;

  @override
  State<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends State<_BudgetEditor> {
  late ExpenseCategory? _category = widget.category;
  late final _amount = TextEditingController(
    text: widget.limitPoisha == null ? '' : (widget.limitPoisha! % 100 == 0 ? '${widget.limitPoisha! ~/ 100}' : (widget.limitPoisha! / 100).toStringAsFixed(2)),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final poisha = Money.tryParsePoisha(_amount.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.locked ? l.budgetEdit : l.budgetSet, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<ExpenseCategory?>(
            key: const ValueKey('budgetCategory'),
            initialValue: _category,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.budgetCategory),
            items: [
              DropdownMenuItem<ExpenseCategory?>(value: null, child: Text(l.budgetAll)),
              for (final c in ExpenseCategory.values) DropdownMenuItem<ExpenseCategory?>(value: c, child: Text(l.category(c))),
            ],
            onChanged: widget.locked ? null : (c) => setState(() => _category = c),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('budgetAmount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.budgetLimit,
              prefixText: '৳ ',
              helperText: poisha == null ? null : Money.format(poisha, languageCode: lang),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const ValueKey('budgetSave'),
                onPressed: poisha == null ? null : () => Navigator.pop(context, (_category, poisha)),
                child: Text(l.save),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
