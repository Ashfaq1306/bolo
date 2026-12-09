import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/unlock_gate.dart';
import 'budgets_savings.dart';

/// Finance → Savings goals. Bolo only keeps track; no money moves anywhere.
class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final goals = ref.watch(savingsGoalsProvider).value ?? const <SavingsGoal>[];
    String tk(int p) => Money.format(p, languageCode: lang);

    return Scaffold(
      appBar: AppBar(title: Text(l.featureSavingsGoalsName)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'goalAdd',
        onPressed: () => _newGoal(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.savingsNewGoal),
      ),
      body: ListView(key: const ValueKey('savingsList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 96), children: [
        Text(l.savingsHonest, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        if (goals.isEmpty)
          BoloCard(key: const ValueKey('savingsEmpty'), child: EmptyState(icon: Icons.savings_outlined, title: l.savingsEmpty)),
        for (final g in goals)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BoloCard(
              key: ValueKey('goal-${g.id}'),
              accent: g.reached ? context.palette.success : null,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                useSafeArea: true,
                builder: (_) => _GoalSheet(goalId: g.id),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  IconBadge(g.reached ? Icons.emoji_events_rounded : Icons.savings_rounded,
                      color: g.reached ? context.palette.success : context.palette.sky, size: 32),
                  const SizedBox(width: Space.md),
                  Expanded(child: Text(g.name, style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  if (g.reached) Text(l.savingsReached, style: theme.textTheme.labelLarge?.copyWith(color: context.palette.receive)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.sm),
                  child: LinearProgressIndicator(
                    value: g.share,
                    minHeight: 8,
                    color: g.reached ? context.palette.receive : context.palette.sky,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 8),
                Text(l.savingsSavedOf(tk(g.savedPoisha), tk(g.targetPoisha))),
                if (g.deadline != null) Text(l.savingsBy(DhakaTime.formatDate(g.deadline!, lang)), style: theme.textTheme.bodySmall),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> _newGoal(BuildContext context, WidgetRef ref) async {
    final result = await showModalBottomSheet<(String, int, DateTime?)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _GoalEditor(),
    );
    if (result == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = AppLocalizations.of(context);
    try {
      await ref.read(budgetsSavingsProvider).addGoal(name: result.$1, targetPoisha: result.$2, deadline: result.$3);
    } on DeviceLocked {
      messenger.showSnackBar(SnackBar(content: Text(l.needUnlock), persist: false));
    }
  }
}

class _GoalEditor extends ConsumerStatefulWidget {
  const _GoalEditor();
  @override
  ConsumerState<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends ConsumerState<_GoalEditor> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  DateTime? _deadline;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final poisha = Money.tryParsePoisha(_target.text);
    final ok = _name.text.trim().isNotEmpty && poisha != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.savingsNewGoal, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('goalName'),
            controller: _name,
            maxLength: 80,
            decoration: InputDecoration(labelText: l.savingsGoalName),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            key: const ValueKey('goalTarget'),
            controller: _target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.savingsTarget,
              prefixText: '৳ ',
              helperText: poisha == null ? null : Money.format(poisha, languageCode: lang),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final now = DhakaTime.toDhaka(ref.read(clockProvider)());
              final picked = await showDatePicker(
                context: context,
                locale: Locale(lang),
                initialDate: now.add(const Duration(days: 30)),
                firstDate: DateTime(now.year, now.month, now.day),
                lastDate: DateTime(now.year + 10),
              );
              if (picked != null) setState(() => _deadline = DhakaTime.at(picked.year, picked.month, picked.day, 12));
            },
            icon: const Icon(Icons.event_rounded),
            label: Text(_deadline == null ? l.savingsDeadline : DhakaTime.formatDate(_deadline!, lang), overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const ValueKey('goalSave'),
                onPressed: ok ? () => Navigator.pop(context, (_name.text.trim(), poisha, _deadline)) : null,
                child: Text(l.save),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// One goal: put money in or take it out (each confirmed), its history, delete.
class _GoalSheet extends ConsumerWidget {
  const _GoalSheet({required this.goalId});
  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final goal = (ref.watch(savingsGoalsProvider).value ?? const <SavingsGoal>[]).where((g) => g.id == goalId).firstOrNull;
    final history = ref.watch(savingsDepositsProvider(goalId)).value ?? const <SavingsDeposit>[];
    if (goal == null) return const SizedBox(height: 120);
    String tk(int p) => Money.format(p, languageCode: lang);
    return SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
        Text(goal.name, style: theme.textTheme.titleLarge),
        Text(l.savingsSavedOf(tk(goal.savedPoisha), tk(goal.targetPoisha))),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            key: const ValueKey('goalIn'),
            onPressed: () => _move(context, ref, goal, out: false),
            icon: const Icon(Icons.add_rounded),
            label: Text(l.savingsAddMoney),
          ),
          OutlinedButton.icon(
            key: const ValueKey('goalOut'),
            onPressed: goal.savedPoisha == 0 ? null : () => _move(context, ref, goal, out: true),
            icon: const Icon(Icons.remove_rounded),
            label: Text(l.savingsTakeOut),
          ),
        ]),
        const SizedBox(height: 16),
        Text(l.savingsHistory, style: theme.textTheme.titleSmall),
        if (history.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(l.savingsHistoryEmpty)),
        for (final d in history)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(d.amountPoisha > 0 ? Icons.south_rounded : Icons.north_rounded,
                color: d.amountPoisha > 0 ? context.palette.receive : context.palette.pay),
            title: Text('${d.amountPoisha > 0 ? '+' : '−'}${tk(d.amountPoisha.abs())}'),
            subtitle: Text(DhakaTime.formatDate(d.at, lang)),
          ),
        const SizedBox(height: 8),
        TextButton.icon(
          key: const ValueKey('goalDelete'),
          onPressed: () => _delete(context, ref, goal),
          icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
          label: Text(l.delete, style: TextStyle(color: theme.colorScheme.error)),
        ),
      ]),
    );
  }

  /// Amount, then an explicit Confirm (money, docs/03 § F4).
  Future<void> _move(BuildContext context, WidgetRef ref, SavingsGoal goal, {required bool out}) async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final messenger = ScaffoldMessenger.of(context);
    // The dialog owns its text field's controller (disposed with the dialog,
    // after its closing animation).
    final amount = await showDialog<int>(
      context: context,
      builder: (_) => _MoveMoneyDialog(goal: goal, out: out, lang: lang),
    );
    if (amount == null) return;
    try {
      // userConfirmed: only because the user tapped Confirm above.
      await ref.read(budgetsSavingsProvider).deposit(goal.id, out ? -amount : amount, userConfirmed: true);
    } on DeviceLocked {
      messenger.showSnackBar(SnackBar(content: Text(l.needUnlock), persist: false));
    } on SavingsAmountInvalid {
      messenger.showSnackBar(SnackBar(content: Text(l.savingsTooMuch), persist: false));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, SavingsGoal goal) async {
    final l = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.savingsDeleteConfirm),
        content: Text(goal.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(key: const ValueKey('goalDeleteConfirm'), onPressed: () => Navigator.pop(c, true), child: Text(l.delete)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(budgetsSavingsProvider).deleteGoal(goal.id);
    navigator.pop();
  }
}

/// The amount to put into / take out of a goal, then Confirm.
class _MoveMoneyDialog extends StatefulWidget {
  const _MoveMoneyDialog({required this.goal, required this.out, required this.lang});
  final SavingsGoal goal;
  final bool out;
  final String lang;

  @override
  State<_MoveMoneyDialog> createState() => _MoveMoneyDialogState();
}

class _MoveMoneyDialogState extends State<_MoveMoneyDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Money.tryParsePoisha(_controller.text);
    final tooMuch = widget.out && p != null && p > widget.goal.savedPoisha;
    return AlertDialog(
      title: Text(widget.out ? l.savingsTakeOut : l.savingsAddMoney),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          key: const ValueKey('goalAmount'),
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: '৳ '),
          onChanged: (_) => setState(() {}),
        ),
        if (p != null && !tooMuch)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(widget.out
                ? l.savingsConfirmOut(Money.format(p, languageCode: widget.lang), widget.goal.name)
                : l.savingsConfirmIn(Money.format(p, languageCode: widget.lang), widget.goal.name)),
          ),
        if (tooMuch)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l.savingsTooMuch, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          key: const ValueKey('goalConfirm'),
          onPressed: p == null || tooMuch ? null : () => Navigator.pop(context, p),
          child: Text(l.confirm),
        ),
      ],
    );
  }
}
