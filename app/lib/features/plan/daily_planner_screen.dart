import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bangla_digits.dart';
import '../../core/dhaka_time.dart';
import '../../core/labels.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../command/confirmation_sheet.dart';
import '../command/parsed_command.dart';
import '../records/models.dart';
import 'day_plan.dart';

/// Plan → Daily planner: today from the user's own reminders and tasks.
/// Read from the same providers as the Plan tab; nothing new is stored.
class DailyPlannerScreen extends ConsumerWidget {
  const DailyPlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final reminders = ref.watch(remindersProvider).value ?? const <Reminder>[];
    final tasks = ref.watch(tasksProvider).value ?? const <TaskItem>[];
    final plan = DayPlan.compute(now: now, reminders: reminders, tasks: tasks);

    Widget section(String title, IconData icon, Color color, List<PlanItem> items, {bool showDate = false}) => Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionHeader(title, icon: icon, color: color, padding: const EdgeInsets.fromLTRB(0, Space.md, 0, Space.sm)),
            BoloCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.xs),
              child: Column(children: [
                for (final (i, item) in items.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 56),
                  _PlanTile(item: item, now: now, showDate: showDate, lang: lang),
                ],
              ]),
            ),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.featureDailyPlannerName)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'plannerAdd',
        onPressed: () => showConfirmationSheet(
          context,
          ref,
          ParsedCommand(intent: CommandIntent.createTask, date: DhakaTime.isoDate(now)),
        ),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.addManually),
      ),
      body: ListView(key: const ValueKey('plannerList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 96), children: [
        Text(DhakaTime.formatDate(now, lang), style: theme.textTheme.titleLarge),
        const SizedBox(height: Space.sm),
        if (plan.isEmpty)
          BoloCard(key: const ValueKey('plannerEmpty'), child: EmptyState(icon: Icons.wb_sunny_outlined, title: l.plannerEmpty))
        else ...[
          if (plan.overdue.isNotEmpty) section(l.overdue, Icons.history_rounded, theme.colorScheme.error, plan.overdue, showDate: true),
          if (plan.today.isNotEmpty) section(l.plannerToday, Icons.today_rounded, context.palette.accent, plan.today),
          if (plan.anytime.isNotEmpty) section(l.plannerAnytime, Icons.all_inclusive_rounded, context.palette.sky, plan.anytime),
        ],
        if (plan.tomorrowCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l.plannerTomorrow(localDigits('${plan.tomorrowCount}', lang)),
              key: const ValueKey('plannerTomorrow'),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
      ]),
    );
  }
}

class _PlanTile extends ConsumerWidget {
  const _PlanTile({required this.item, required this.now, required this.showDate, required this.lang});
  final PlanItem item;
  final DateTime now;
  final bool showDate;
  final String lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final at = item.at;
    final past = at != null && at.isBefore(now);
    final reminder = item.reminder;
    final repeating = reminder != null && reminder.repeat != ReminderRepeat.none;
    final when = at == null
        ? null
        : showDate
            ? '${DhakaTime.formatDate(at, lang)} · ${DhakaTime.formatTime(at, lang)}'
            : DhakaTime.formatTime(at, lang);
    final subtitle = [
      ?when,
      if (repeating) l.repeat(reminder.repeat),
      if (item.highPriority) l.plannerHighPriority,
    ].join(' · ');

    return ListTile(
      key: ValueKey('plan-${item.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      // A repeating reminder can't be ticked here: on the Tasks screen that
      // stops it for good, which would be a surprise from a "today" view.
      leading: repeating
          ? const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.repeat_rounded))
          : Checkbox(
              value: false,
              semanticLabel: item.title,
              onChanged: (_) => _complete(ref),
            ),
      title: Text(item.title, style: past ? TextStyle(color: theme.colorScheme.onSurfaceVariant) : null),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      trailing: Icon(
        item.isReminder ? Icons.alarm_rounded : (item.highPriority ? Icons.flag_rounded : Icons.task_alt_rounded),
        color: item.isReminder ? context.palette.spark : (item.highPriority ? theme.colorScheme.error : context.palette.accent),
        semanticLabel: item.isReminder ? l.remindersTitle : l.tasksTitle,
      ),
    );
  }

  /// The same two steps as the Tasks screen: cancel the alarm, mark done.
  Future<void> _complete(WidgetRef ref) async {
    final scheduler = ref.read(reminderSchedulerProvider);
    final repo = ref.read(recordsRepositoryProvider);
    if (item.reminder case final r?) {
      await scheduler.cancel(r.notificationId);
      await repo.setReminderDone(r.id, true);
    } else if (item.task case final t?) {
      await scheduler.cancel(t.notificationId);
      await repo.setTaskDone(t.id, true);
    }
  }
}
