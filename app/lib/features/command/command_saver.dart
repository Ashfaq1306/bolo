import '../../core/dhaka_time.dart';
import '../assistant/unlock_gate.dart';
import '../records/models.dart';
import '../records/records_repository.dart';
import '../reminders/reminder_scheduler.dart';
import 'parsed_command.dart';
import '../money/local_finance.dart';

/// Thrown when code tries to save a financial record without the user's
/// explicit confirmation. This is a programming error, never a user error:
/// it exists so that a future bug cannot silently skip the Confirm step.
class FinancialConfirmationRequired implements Exception {
  @override
  String toString() => 'Financial records require explicit user confirmation.';
}

class DraftInvalid implements Exception {
  DraftInvalid(this.problems);
  final List<DraftProblem> problems;
  @override
  String toString() => 'Draft invalid: $problems';
}

/// Something that didn't work although the record itself was saved. The user
/// is always told (v1.9.2); "Saved" alone would be untrue.
enum SaveProblem { alarmNotSet, historyNotSaved, calendarNotOpened }

/// Result of a save: lets the UI offer "Undo" for non-financial records.
class SaveResult {
  const SaveResult(this.collection, this.id, {this.problem});
  final String collection;
  final String id;
  final SaveProblem? problem;
  SaveResult withProblem(SaveProblem p) => SaveResult(collection, id, problem: problem ?? p);
}

/// The ONLY place that turns a confirmed proposal into stored records.
class CommandSaver {
  CommandSaver({required this.repo, required this.scheduler, required this.now, required this.unlockCheck, this.finance});

  /// Income and repayment history on this phone (Finance v2). Null in
  /// tests/builds without it: income can't be saved then, and repayments
  /// still update the debt, just without a history row.

  final RecordsRepository repo;
  final ReminderScheduler scheduler;
  final DateTime Function() now;

  /// Non-interactive, fail-closed "is the phone unlocked?". Nothing is
  /// written (or undone) while the phone is locked or its state is unknown,
  /// even if a card was somehow shown over the lock screen (docs/14 F1b).
  final Future<bool> Function() unlockCheck;
  final LocalFinance? finance;

  /// An id for one card's record (see [save]'s `recordId`).
  String newRecordId() => repo.newId(Collections.reminders);

  Future<void> _requireUnlocked() async {
    var unlocked = false;
    try {
      unlocked = await unlockCheck();
    } catch (_) {
      unlocked = false;
    }
    if (!unlocked) throw const DeviceLocked();
  }

  /// Android may refuse an alarm, or the plugin may fail. The record is
  /// saved either way.
  Future<SaveProblem?> _alarm(Future<bool> Function() schedule) async {
    try {
      return await schedule() ? null : SaveProblem.alarmNotSet;
    } catch (_) {
      return SaveProblem.alarmNotSet;
    }
  }

  /// [recordId]: the card's own id for its record. Saving the same card again
  /// (after an error whose outcome is unknown) then writes the same record
  /// instead of a second one.
  Future<SaveResult> save(
    ParsedCommand draft, {
    required bool userConfirmed,
    String? settleEntryId,
    String? recordId,
  }) async {
    if (draft.intent.isFinancial && !userConfirmed) {
      throw FinancialConfirmationRequired();
    }
    final problems = validateDraft(draft, now());
    if (problems.isNotEmpty) throw DraftInvalid(problems);
    await _requireUnlocked();

    switch (draft.intent) {
      case CommandIntent.createReminder:
        final id = recordId ?? repo.newId(Collections.reminders);
        final reminder = Reminder(
          id: id,
          title: draft.title.trim(),
          remindAt: draft.instant!,
          repeat: draft.repeat,
          source: draft.source,
        );
        await repo.saveReminder(reminder);
        return SaveResult(Collections.reminders, id, problem: await _alarm(() => scheduler.scheduleReminder(reminder)));

      case CommandIntent.createTask:
        final id = recordId ?? repo.newId(Collections.tasks);
        // A task's deadline defaults to the end of the working day (18:00).
        final dueAt = DhakaTime.combine(draft.date, draft.time, defaultHour: 18);
        final offset = draft.reminderOffsetMinutes;
        DateTime? remindAt;
        if (dueAt != null && offset != null && offset > 0) {
          final candidate = dueAt.subtract(Duration(minutes: offset));
          if (candidate.isAfter(now())) remindAt = candidate;
        }
        final task = TaskItem(
          id: id,
          title: draft.title.trim(),
          dueAt: dueAt,
          remindAt: remindAt,
          source: draft.source,
        );
        await repo.saveTask(task);
        return SaveResult(Collections.tasks, id, problem: remindAt == null ? null : await _alarm(() => scheduler.scheduleTask(task)));

      case CommandIntent.addExpense:
        final id = recordId ?? repo.newId(Collections.expenses);
        // "today" expenses without a time are stamped with the current time.
        final spentAt = draft.date == null || draft.date == DhakaTime.isoDate(now())
            ? now()
            : DhakaTime.combine(draft.date, draft.time, defaultHour: 12)!;
        await repo.saveExpense(Expense(
          id: id,
          amountPoisha: draft.amountPoisha!,
          spentAt: spentAt,
          category: draft.category,
          note: draft.title.trim(),
          source: draft.source,
        ));
        return SaveResult(Collections.expenses, id);

      case CommandIntent.addIncome:
        final store = finance;
        if (store == null) throw DraftInvalid([DraftProblem.notSavable]);
        final receivedAt = draft.date == null || draft.date == DhakaTime.isoDate(now())
            ? now()
            : DhakaTime.combine(draft.date, draft.time, defaultHour: 12)!;
        final id = await store.addIncome(Income(
          id: recordId ?? '',
          amountPoisha: draft.amountPoisha!,
          receivedAt: receivedAt,
          category: draft.incomeCategory,
          note: draft.title.trim(),
          source: draft.source,
        ));
        return SaveResult(Collections.incomes, id);

      case CommandIntent.addReceivable || CommandIntent.addPayable:
        final id = recordId ?? repo.newId(Collections.ledger);
        await repo.saveLedgerEntry(LedgerEntry(
          id: id,
          direction: draft.intent == CommandIntent.addReceivable
              ? LedgerDirection.receivable
              : LedgerDirection.payable,
          person: draft.person.trim(),
          amountPoisha: draft.amountPoisha!,
          dueAt: DhakaTime.combine(draft.date, draft.time, defaultHour: 10),
          note: draft.title.trim(),
          source: draft.source,
        ));
        return SaveResult(Collections.ledger, id);

      case CommandIntent.settleLedger:
        // Never guess which entry to settle: the user must have picked one.
        if (settleEntryId == null) throw DraftInvalid([DraftProblem.missingPerson]);
        final entry = (await repo.watchOpenLedger().first).where((e) => e.id == settleEntryId).firstOrNull;
        if (entry == null) throw DraftInvalid([DraftProblem.missingPerson]);
        final paid = draft.amountPoisha;
        // More than is owed is never accepted (a misheard zero, or the wrong entry).
        if (paid != null && paid > entry.amountPoisha) throw DraftInvalid([DraftProblem.overpayment]);
        if (paid == null || paid == entry.amountPoisha) {
          await repo.settleLedgerEntry(entry.id);
          return SaveResult(Collections.ledger, settleEntryId, problem: await _history(entry, entry.amountPoisha, settled: true));
        } else {
          // A part-payment: the entry stays open with what is still owed.
          await repo.setLedgerAmount(entry.id, entry.amountPoisha - paid);
          return SaveResult(Collections.ledger, settleEntryId, problem: await _history(entry, paid, settled: false));
        }

      case CommandIntent.addLedger:
        // Never saved with an unknown direction (validateDraft already
        // refuses it; this is the execution-layer guard).
        throw DraftInvalid([DraftProblem.missingDirection]);

      case CommandIntent.querySummary || CommandIntent.unknown || CommandIntent.callContact || CommandIntent.playMedia || CommandIntent.openApp:
        throw DraftInvalid([DraftProblem.notSavable]);
    }
  }

  /// The history row, after the debt itself changed. Its failure must not
  /// look like a failed save: a second try would take the money off twice.
  Future<SaveProblem?> _history(LedgerEntry entry, int paid, {required bool settled}) async {
    try {
      await finance?.addPayment(ledgerId: entry.id, direction: entry.direction, amountPoisha: paid, settled: settled);
      return null;
    } catch (_) {
      return SaveProblem.historyNotSaved;
    }
  }

  /// Undo for non-financial creations (reminder/task) shown in a snackbar.
  Future<void> undo(SaveResult result) async {
    await _requireUnlocked();
    if (result.collection == Collections.reminders || result.collection == Collections.tasks) {
      await scheduler.cancel(notificationIdFor(result.id));
      await repo.delete(result.collection, result.id);
    }
  }
}
