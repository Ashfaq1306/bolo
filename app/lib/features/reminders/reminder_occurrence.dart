import '../../core/dhaka_time.dart';
import '../records/models.dart';

/// When a reminder actually rings (docs/14 F7).
///
/// A repeating reminder is stored once, with its **first** time in
/// `remindAt`; Android repeats the notification every day / week at that
/// time (reminder_scheduler.dart, `matchDateTimeComponents`). So "is it
/// today?" and "when is it next?" must be computed, never read straight
/// from `remindAt`.

/// The time [r] rings on the Dhaka calendar day containing [day], or null
/// if it doesn't ring that day.
DateTime? occurrenceOn(Reminder r, DateTime day) {
  final first = DhakaTime.toDhaka(r.remindAt);
  final d = DhakaTime.toDhaka(day);
  final candidate = DhakaTime.at(d.year, d.month, d.day, first.hour, first.minute);
  if (candidate.isBefore(r.remindAt)) return null; // before its first time
  switch (r.repeat) {
    case ReminderRepeat.none:
      return DhakaTime.isoDate(candidate) == DhakaTime.isoDate(r.remindAt) ? r.remindAt : null;
    case ReminderRepeat.daily:
      return candidate;
    case ReminderRepeat.weekly:
      return candidate.weekday == first.weekday ? candidate : null;
  }
}

/// The next time [r] rings after [now], or null if it never will again.
DateTime? nextOccurrence(Reminder r, DateTime now) {
  if (r.repeat == ReminderRepeat.none || r.remindAt.isAfter(now)) {
    return r.remindAt.isAfter(now) ? r.remindAt : null;
  }
  final today = DhakaTime.toDhaka(now);
  for (var i = 0; i <= 7; i++) {
    final occ = occurrenceOn(r, DhakaTime.at(today.year, today.month, today.day + i, 12));
    if (occ != null && occ.isAfter(now)) return occ;
  }
  return null;
}
