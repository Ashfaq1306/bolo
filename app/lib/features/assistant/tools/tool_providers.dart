import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../records/models.dart';
import '../memory/contact_aliases.dart';
import '../online/online_answers.dart';
import '../profile/user_profile.dart';
import '../unlock_gate.dart';
import 'records_query.dart';
import 'tool_bridge.dart';
import 'tool_executor.dart';
import '../../notes/notes_repository.dart';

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

final toolExecutorProvider = Provider<ToolExecutor>(
  (ref) => ToolExecutor(
    bridge: ref.watch(toolBridgeProvider),
    aliases: ref.watch(contactAliasStoreProvider),
    records: ref.watch(recordsReaderProvider),
    profile: ref.watch(userProfileStoreProvider),
    online: HttpOnlineAnswers(),
    // Only text the user reviewed and saved in the note sheet arrives here.
    saveNote: (text) async => await ref.read(notesRepositoryProvider).add(text) != null,
    unlockCheck: ref.watch(unlockCheckProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// A read-only snapshot of the user's records, for answering questions.
/// Uses the same repository as the screens (the local database for guests),
/// so nothing new is read from or sent to the cloud.
final recordsReaderProvider = Provider<RecordsReader>((ref) {
  return () async {
    final repo = ref.read(recordsRepositoryProvider);
    final now = ref.read(clockProvider)();
    const wait = Duration(seconds: 5);
    final results = await Future.wait([
      repo.watchPendingReminders().first.timeout(wait),
      repo.watchOpenTasks().first.timeout(wait),
      repo.watchExpensesSince(expensesSince(now)).first.timeout(wait),
      repo.watchOpenLedger().first.timeout(wait),
    ]);
    return RecordsSnapshot(
      reminders: results[0] as List<Reminder>,
      tasks: results[1] as List<TaskItem>,
      expenses: results[2] as List<Expense>,
      openLedger: results[3] as List<LedgerEntry>,
    );
  };
});
