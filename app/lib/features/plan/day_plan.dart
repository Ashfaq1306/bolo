import '../../core/dhaka_time.dart';
import '../records/models.dart';
import '../reminders/reminder_occurrence.dart';

/// One line of the daily planner: a reminder ringing, or a task due.
class PlanItem {
  const PlanItem.reminder(Reminder this.reminder, this.at)
      : task = null,
        highPriority = false;
  PlanItem.task(TaskItem this.task)
      : reminder = null,
        at = task.dueAt,
        highPriority = task.highPriority;

  final Reminder? reminder;
  final TaskItem? task;

  /// When it rings / is due (for repeating reminders: today's occurrence).
  final DateTime? at;
  final bool highPriority;

  bool get isReminder => reminder != null;
  String get id => reminder?.id ?? task!.id;
  String get title => reminder?.title ?? task!.title;
}

/// Today, planned from the user's own reminders and tasks (Plan → Daily
/// planner, docs/16 § 16.10). Computed on the phone; nothing is invented,
/// suggested or sent anywhere. All days are Asia/Dhaka days.
class DayPlan {
  const DayPlan({required this.overdue, required this.today, required this.anytime, required this.tomorrowCount});

  /// Open tasks due before today, and one-time reminders from earlier days
  /// that were never marked done. Oldest first.
  final List<PlanItem> overdue;

  /// Everything that rings or is due today, by time (including earlier today).
  final List<PlanItem> today;

  /// Open tasks with no due date: high priority first, then by title.
  final List<PlanItem> anytime;

  /// How many reminders and tasks fall on tomorrow (a look ahead).
  final int tomorrowCount;

  bool get isEmpty => overdue.isEmpty && today.isEmpty && anytime.isEmpty;

  static DayPlan compute({required DateTime now, required List<Reminder> reminders, required List<TaskItem> tasks}) {
    final start = DhakaTime.startOfDay(now);
    final end = DhakaTime.endOfDay(now);
    final local = DhakaTime.toDhaka(now);
    final tomorrowNoon = DhakaTime.at(local.year, local.month, local.day + 1, 12);
    final tomorrowStart = DhakaTime.startOfDay(tomorrowNoon);
    final tomorrowEnd = DhakaTime.endOfDay(tomorrowNoon);
    bool within(DateTime t, DateTime a, DateTime b) => !t.isBefore(a) && t.isBefore(b);

    final overdue = <PlanItem>[];
    final today = <PlanItem>[];
    final anytime = <PlanItem>[];
    var tomorrow = 0;

    for (final r in reminders.where((r) => !r.done)) {
      final occ = occurrenceOn(r, now);
      if (occ != null) {
        today.add(PlanItem.reminder(r, occ));
      } else if (r.repeat == ReminderRepeat.none && r.remindAt.isBefore(start)) {
        overdue.add(PlanItem.reminder(r, r.remindAt));
      }
      if (occurrenceOn(r, tomorrowNoon) != null) tomorrow++;
    }
    for (final t in tasks.where((t) => !t.done)) {
      final due = t.dueAt;
      if (due == null) {
        anytime.add(PlanItem.task(t));
      } else if (due.isBefore(start)) {
        overdue.add(PlanItem.task(t));
      } else if (within(due, start, end)) {
        today.add(PlanItem.task(t));
      } else if (within(due, tomorrowStart, tomorrowEnd)) {
        tomorrow++;
      }
    }

    int byTime(PlanItem a, PlanItem b) {
      final c = a.at!.compareTo(b.at!);
      return c != 0 ? c : a.title.compareTo(b.title);
    }

    overdue.sort(byTime);
    today.sort(byTime);
    anytime.sort((a, b) {
      if (a.highPriority != b.highPriority) return a.highPriority ? -1 : 1;
      return a.title.compareTo(b.title);
    });
    return DayPlan(overdue: overdue, today: today, anytime: anytime, tomorrowCount: tomorrow);
  }
}
