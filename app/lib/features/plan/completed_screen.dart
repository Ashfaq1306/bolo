import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../records/models.dart';

/// How many finished items the screen shows (newest first).
const completedLimit = 100;

final completedTasksProvider = StreamProvider<List<TaskItem>>(
  (ref) => ref.watch(recordsRepositoryProvider).watchCompletedTasks(limit: completedLimit),
);

final doneRemindersProvider = StreamProvider<List<Reminder>>(
  (ref) => ref.watch(recordsRepositoryProvider).watchDoneReminders(limit: completedLimit),
);

/// Plan → Completed: what the user has finished. Loaded only when opened.
class CompletedScreen extends ConsumerWidget {
  const CompletedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final tasks = ref.watch(completedTasksProvider).value ?? const <TaskItem>[];
    final reminders = ref.watch(doneRemindersProvider).value ?? const <Reminder>[];

    Widget header(String text, IconData icon, Color color) =>
        SectionHeader(text, icon: icon, color: color, padding: const EdgeInsets.fromLTRB(0, Space.lg, 0, Space.sm));

    return Scaffold(
      appBar: AppBar(title: Text(l.featureCompletedName)),
      body: ListView(key: const ValueKey('completedList'), padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxxl), children: [
        if (tasks.isEmpty && reminders.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: BoloCard(key: const ValueKey('completedEmpty'), child: EmptyState(icon: Icons.done_all_rounded, title: l.completedEmpty)),
          ),
        if (tasks.isNotEmpty) ...[
          header(l.completedTasks, Icons.task_alt_rounded, context.palette.accent),
          for (final t in tasks)
            ListTile(
              key: ValueKey('done-${t.id}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(Icons.check_circle_rounded, color: context.palette.accent),
              title: Text(t.title, style: const TextStyle(decoration: TextDecoration.lineThrough)),
              subtitle: t.completedAt == null ? null : Text(l.completedOn(DhakaTime.formatDate(t.completedAt!, lang))),
              trailing: IconButton(
                key: ValueKey('restore-${t.id}'),
                tooltip: l.completedRestore,
                icon: const Icon(Icons.undo_rounded),
                onPressed: () => _restore(context, ref, t),
              ),
            ),
        ],
        if (reminders.isNotEmpty) ...[
          header(l.completedReminders, Icons.alarm_on_rounded, context.palette.spark),
          for (final r in reminders)
            ListTile(
              key: ValueKey('done-${r.id}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(Icons.check_circle_outline_rounded, color: context.palette.spark),
              title: Text(r.title),
              subtitle: Text('${DhakaTime.formatDate(r.remindAt, lang)} · ${DhakaTime.formatTime(r.remindAt, lang)}'),
            ),
        ],
        if (tasks.length >= completedLimit || reminders.length >= completedLimit)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(l.completedShowingLatest, style: theme.textTheme.bodySmall),
          ),
      ]),
    );
  }

  /// Back to the open tasks; a task reminder still in the future rings again.
  Future<void> _restore(BuildContext context, WidgetRef ref, TaskItem t) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final now = ref.read(clockProvider)();
    await ref.read(recordsRepositoryProvider).setTaskDone(t.id, false);
    if (t.remindAt != null && t.remindAt!.isAfter(now)) {
      await ref.read(reminderSchedulerProvider).scheduleTask(TaskItem(
            id: t.id,
            title: t.title,
            dueAt: t.dueAt,
            remindAt: t.remindAt,
            highPriority: t.highPriority,
            source: t.source,
          ));
    }
    messenger.showSnackBar(SnackBar(content: Text(l.completedRestored)));
  }
}
