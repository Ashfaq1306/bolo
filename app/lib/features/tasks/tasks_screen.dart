import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
import '../records/records_repository.dart';

/// Reminders and tasks. Everything here also works without voice.
class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key, this.title, this.header, this.footer});

  /// Shown as the app-bar title instead of the default (the shell's tab name).
  final String? title;

  /// Shown above the screen's own content (the tab's tools).
  final Widget? header;

  /// Shown below it (the shell's "Coming to Bolo" strip).
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final reminders = ref.watch(remindersProvider).value ?? const <Reminder>[];
    final tasks = ref.watch(tasksProvider).value ?? const <TaskItem>[];
    final now = ref.watch(clockProvider)();
    final repo = ref.watch(recordsRepositoryProvider);
    final scheduler = ref.watch(reminderSchedulerProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title ?? l.tasksTitle), backgroundColor: Colors.transparent),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'addTask',
        onPressed: () => _addMenu(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(l.addManually),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, 96), children: [
        ?header,
        SectionHeader(l.remindersTitle, icon: Icons.alarm_rounded, color: context.palette.spark, padding: const EdgeInsets.fromLTRB(0, Space.sm, 0, Space.sm)),
        if (reminders.isEmpty) _Empty(l.noReminders, icon: Icons.alarm_add_outlined),
        for (final r in reminders)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: BoloCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.xxs),
              child: ListTile(
                leading: Checkbox(
                  value: r.done,
                  onChanged: (_) async {
                    await scheduler.cancel(r.notificationId);
                    await repo.setReminderDone(r.id, true);
                  },
                ),
                title: Text(r.title),
                subtitle: Text(
                  '${DhakaTime.formatDate(r.remindAt, lang)} · ${DhakaTime.formatTime(r.remindAt, lang)}'
                  '${r.repeat == ReminderRepeat.none ? '' : ' · ${l.repeat(r.repeat)}'}',
                  style: TextStyle(color: r.remindAt.isBefore(now) ? Theme.of(context).colorScheme.error : null),
                ),
                trailing: IconButton(
                  tooltip: l.delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    await scheduler.cancel(r.notificationId);
                    await repo.delete(Collections.reminders, r.id);
                  },
                ),
              ),
            ),
          ),
        SectionHeader(l.tasksTitle, icon: Icons.task_alt_rounded, color: context.palette.accent),
        if (tasks.isEmpty) _Empty(l.noTasks, icon: Icons.playlist_add_check_rounded),
        for (final t in tasks)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: BoloCard(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.xxs),
              child: ListTile(
                leading: Checkbox(
                  value: t.done,
                  onChanged: (_) async {
                    await scheduler.cancel(t.notificationId);
                    await repo.setTaskDone(t.id, true);
                  },
                ),
                title: Text(t.title),
                subtitle: t.dueAt == null
                    ? null
                    : Text(
                        '${t.dueAt!.isBefore(now) ? l.overdue : l.due}: ${DhakaTime.formatDate(t.dueAt!, lang)}',
                        style: TextStyle(color: t.dueAt!.isBefore(now) ? Theme.of(context).colorScheme.error : null),
                      ),
                trailing: IconButton(
                  tooltip: l.delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () async {
                    await scheduler.cancel(t.notificationId);
                    await repo.delete(Collections.tasks, t.id);
                  },
                ),
              ),
            ),
          ),
        if (footer != null) ...[const SizedBox(height: Space.xxl), footer!],
      ]),
    );
  }

  void _addMenu(BuildContext context, WidgetRef ref) {
    final now = ref.read(clockProvider)();
    showConfirmationSheet(
      context,
      ref,
      ParsedCommand(intent: CommandIntent.createTask, date: DhakaTime.isoDate(now)),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text, {required this.icon});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BoloCard(
      child: Row(children: [
        Icon(icon, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: Space.md),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
      ]),
    );
  }
}
