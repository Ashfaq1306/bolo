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

/// Result of a save: lets the UI offer "Undo" for non-financial records.
class SaveResult {
  const SaveResult(this.collection, this.id);
  final String collection;
  final String id;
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

  Future<void> _requireUnlocked() async {
    var unlocked = false;
    try {
      unlocked = await unlockCheck();
    } catch (_) {
      unlocked = false;
    }
    if (!unlocked) throw const DeviceLocked();
  }

  Future<SaveResult> save(
    ParsedCommand draft, {
    required bool userConfirmed,
    String? settleEntryId,
  }) async {
    if (draft.intent.isFinancial && !userConfirmed) {
      throw FinancialConfirmationRequired();
    }
    final problems = validateDraft(draft, now());
    if (problems.isNotEmpty) throw DraftInvalid(problems);
    await _requireUnlocked();

    switch (draft.intent) {
      case CommandIntent.createReminder:
        final id = repo.newId(Collections.reminders);
        final reminder = Reminder(
          id: id,
          title: draft.title.trim(),
          remindAt: draft.instant!,
          repeat: draft.repeat,
          source: draft.source,
        );
        await repo.saveReminder(reminder);
        await scheduler.scheduleReminder(reminder);
        return SaveResult(Collections.reminders, id);

      case CommandIntent.createTask:
        final id = repo.newId(Collections.tasks);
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
        if (remindAt != null) await scheduler.scheduleTask(task);
        return SaveResult(Collections.tasks, id);

      case CommandIntent.addExpense:
        final id = repo.newId(Collections.expenses);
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
          id: '',
          amountPoisha: draft.amountPoisha!,
          receivedAt: receivedAt,
          category: draft.incomeCategory,
          note: draft.title.trim(),
          source: draft.source,
        ));
        return SaveResult(Collections.incomes, id);

      case CommandIntent.addReceivable || CommandIntent.addPayable:
        final id = repo.newId(Collections.ledger);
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
          await finance?.addPayment(ledgerId: entry.id, direction: entry.direction, amountPoisha: entry.amountPoisha, settled: true);
        } else {
          // A part-payment: the entry stays open with what is still owed.
          await repo.setLedgerAmount(entry.id, entry.amountPoisha - paid);
          await finance?.addPayment(ledgerId: entry.id, direction: entry.direction, amountPoisha: paid, settled: false);
        }
        return SaveResult(Collections.ledger, settleEntryId);

      case CommandIntent.addLedger:
        // Never saved with an unknown direction (validateDraft already
        // refuses it; this is the execution-layer guard).
        throw DraftInvalid([DraftProblem.missingDirection]);

      case CommandIntent.querySummary || CommandIntent.unknown || CommandIntent.callContact || CommandIntent.playMedia || CommandIntent.openApp:
        throw DraftInvalid([DraftProblem.notSavable]);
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
