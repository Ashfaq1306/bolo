import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../memory/contact_aliases.dart';
import 'tool_bridge.dart';
import 'tool_executor.dart';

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
    clock: ref.watch(clockProvider),
  ),
);
