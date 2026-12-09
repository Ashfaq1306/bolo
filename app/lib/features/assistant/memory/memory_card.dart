import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/bolo_widgets.dart';
import '../../../core/bangla_digits.dart';
import '../../../core/widgets/bolo_card.dart';
import '../../../l10n/app_localizations.dart';
import '../tools/tool_providers.dart';

/// Settings → Memory: what the user taught Bolo ("মা" = this contact).
/// Everything here is on this phone only and can be deleted at any time.
class MemoryCard extends ConsumerWidget {
  const MemoryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final memory = ref.watch(contactAliasesProvider);
    final notifier = ref.read(contactAliasesProvider.notifier);
    return BoloCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardTitle(
          Icons.psychology_rounded,
          l.memoryTitle,
          color: context.palette.accent,
          trailing: memory.isNotEmpty ? TextButton(onPressed: notifier.clear, child: Text(l.memoryClear)) : null,
        ),
        const SizedBox(height: Space.sm),
        Text(memory.isEmpty ? l.memoryEmpty : l.memoryHint, style: theme.textTheme.bodySmall),
        for (final e in memory.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_pin_rounded),
            title: Text('"${e.key}" → ${e.value.name}'),
            subtitle: Text(localDigits(e.value.phone ?? e.value.email ?? '', lang)),
            trailing: IconButton(
              tooltip: l.memoryForget,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => notifier.forget(e.key),
            ),
          ),
      ]),
    );
  }
}
