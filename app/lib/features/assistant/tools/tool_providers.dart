import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../records/models.dart';
import '../memory/contact_aliases.dart';
import '../online/online_answers.dart';
import '../profile/user_profile.dart';
import '../routines/routines.dart';
import '../timers/bolo_timers.dart';
import '../../security/app_lock.dart';
import 'records_period.dart';
import 'records_query.dart';
import 'tool_bridge.dart';
import 'tool_executor.dart';
import '../../notes/notes_repository.dart';
import '../../money/local_finance.dart';
import '../../../core/dhaka_time.dart';
import '../../money/budgets_savings.dart';

final toolBridgeProvider = Provider<ToolBridge>((ref) => ChannelToolBridge());

final contactAliasStoreProvider = Provider<ContactAliasStore>(
  (ref) => ContactAliasStore(ref.watch(sharedPreferencesProvider)),
);

/// Bumped when the memory changes so Settings → Memory rebuilds.
final contactAliasesProvider = NotifierProvider<ContactAliasesNotifier, Map<String, ContactChoice>>(ContactAliasesNotifier.new);

class ContactAliasesNotifier extends Notifier<Map<String, ContactChoice>> {
  @override
  Map<String, ContactChoice> build() => ref.watch(contactAliasStoreProvider).all();

  void refresh() => state = ref.read(contactAliasStoreProvider).all();

  Future<void> forget(String alias) async {
    await ref.read(contactAliasStoreProvider).forget(alias);
    refresh();
  }

  Future<void> clear() async {
    await ref.read(contactAliasStoreProvider).clear();
    refresh();
  }
}

/// The user's routines (v1.5, Plan → Routines); settings on this phone.
final routineStoreProvider = Provider<RoutineStore>((ref) => RoutineStore(ref.watch(sharedPreferencesProvider)));

final boloTimersProvider = Provider<BoloTimers>(
  (ref) => BoloTimers(ref.watch(sharedPreferencesProvider), LocalTimerNotices(), clock: ref.watch(clockProvider)),
);

final toolExecutorProvider = Provider<ToolExecutor>(
  (ref) => ToolExecutor(
    bridge: ref.watch(toolBridgeProvider),
    aliases: ref.watch(contactAliasStoreProvider),
    records: ref.watch(recordsReaderProvider),
    periodRecords: ref.watch(periodReaderProvider),
    profile: ref.watch(userProfileStoreProvider),
    online: HttpOnlineAnswers(),
    // Only text the user reviewed and saved in the note sheet arrives here.
    saveNote: (text) async => await ref.read(notesRepositoryProvider).add(text) != null,
    routines: ref.watch(routineStoreProvider),
    timers: ref.watch(boloTimersProvider),
    unlockCheck: ref.watch(unlockCheckProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Expenses and income in one period, for a question about it (docs/20
/// Phase 2). Same repositories as the screens; read-only, nothing leaves
/// the phone. Income fails soft like in [recordsReaderProvider].
final periodReaderProvider = Provider<PeriodReader>((ref) {
  return (from, to) async {
    const wait = Duration(seconds: 5);
    final expenses = await ref.read(recordsRepositoryProvider).watchExpensesSince(from).first.timeout(wait);
    var incomes = const <Income>[];
    try {
      incomes = await ref.read(localFinanceProvider).watchIncomeSince(from).first.timeout(wait);
    } catch (e) {
      debugPrint('Income unavailable for questions: ${e.runtimeType}');
    }
    return PeriodRecords(
      expenses: [for (final e in expenses) if (e.spentAt.isBefore(to)) e],
      incomes: [for (final i in incomes) if (i.receivedAt.isBefore(to)) i],
    );
  };
});

/// A read-only snapshot of the user's records, for answering questions.
/// Uses the same repository as the screens (the local database for guests),
/// so nothing new is read from or sent to the cloud.
final recordsReaderProvider = Provider<RecordsReader>((ref) {
  return () async {
    final repo = ref.read(recordsRepositoryProvider);
    final now = ref.read(clockProvider)();
    const wait = Duration(seconds: 5);
    // Income is extra (Finance v2): if it can't be read, the other answers
    // still work, and an income question says "none recorded" honestly
    // rather than failing everything. Only the error type is logged.
    Future<List<Income>> income() async {
      try {
        return await ref.read(localFinanceProvider).watchIncomeSince(DhakaTime.startOfMonth(now)).first.timeout(wait);
      } catch (e) {
        debugPrint('Income unavailable for questions: ${e.runtimeType}');
        return const <Income>[];
      }
    }

    // Budgets and goals: extra, like income (fail soft).
    Future<T> soft<T>(Future<T> Function() read, T empty) async {
      try {
        return await read().timeout(wait);
      } catch (e) {
        debugPrint('Budgets/savings unavailable for questions: ${e.runtimeType}');
        return empty;
      }
    }

    final results = await Future.wait([
      repo.watchPendingReminders().first.timeout(wait),
      repo.watchOpenTasks().first.timeout(wait),
      repo.watchExpensesSince(expensesSince(now)).first.timeout(wait),
      repo.watchOpenLedger().first.timeout(wait),
      income(),
      soft(() => ref.read(budgetsSavingsProvider).watchBudgets().first, const <Budget>[]),
      soft(() => ref.read(budgetsSavingsProvider).watchGoals().first, const <SavingsGoal>[]),
    ]);
    return RecordsSnapshot(
      reminders: results[0] as List<Reminder>,
      tasks: results[1] as List<TaskItem>,
      expenses: results[2] as List<Expense>,
      openLedger: results[3] as List<LedgerEntry>,
      incomes: results[4] as List<Income>,
      budgets: results[5] as List<Budget>,
      goals: results[6] as List<SavingsGoal>,
    );
  };
});
