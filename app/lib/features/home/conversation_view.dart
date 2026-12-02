import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/conversation/conversation_context.dart';

/// The current conversation as chat bubbles under the robot: what the user
/// said (right) and what Bolo answered (left). Replaces the 5-second
/// snackbar, so an answer (a weather report, a Wikipedia summary, today's
/// plan) can be read again.
///
/// Shows only the in-memory conversation (last turns, reset after 5 minutes
/// idle). Over the lock screen ([privacy]) only Bolo's replies that don't
/// come from the user's records are shown, and nothing can be edited.
class ConversationView extends ConsumerWidget {
  const ConversationView({super.key, required this.onEdit, this.privacy = false, this.editable = true, this.maxTurns = 4});

  /// The pencil on the last thing the user said: correct and resend it.
  final void Function(String text) onEdit;
  final bool privacy;

  /// False while listening or thinking.
  final bool editable;
  final int maxTurns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    var turns = ref.watch(conversationProvider).recent(now);
    if (privacy) turns = turns.where((t) => t.role == TurnRole.assistant && !t.private).toList();
    final shown = turns.length > maxTurns ? turns.sublist(turns.length - maxTurns) : turns;
    if (shown.isEmpty) return const SizedBox.shrink();
    final lastUser = shown.lastIndexWhere((t) => t.role == TurnRole.user);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(children: [
        for (var i = 0; i < shown.length; i++)
          _Bubble(
            key: ValueKey('turn$i'),
            turn: shown[i],
            label: shown[i].role == TurnRole.user ? l.heard : null,
            editTooltip: l.editTranscript,
            onEdit: !privacy && editable && i == lastUser ? () => onEdit(shown[i].text) : null,
          ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.turn, required this.label, required this.editTooltip, this.onEdit});
  final ConversationTurn turn;
  final String? label;
  final String editTooltip;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mine = turn.role == TurnRole.user;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? scheme.primary.withValues(alpha: 0.22) : scheme.surfaceContainerHighest.withValues(alpha: 0.72),
        border: Border.all(color: (mine ? scheme.primary : scheme.secondary).withValues(alpha: 0.35)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(mine ? 18 : 4),
          bottomRight: Radius.circular(mine ? 4 : 18),
        ),
      ),
      child: Text(
        turn.text,
        style: (mine ? theme.textTheme.bodyMedium : theme.textTheme.bodyLarge)?.copyWith(height: 1.35),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            Icon(Icons.smart_toy_rounded, size: 20, color: scheme.secondary),
            const SizedBox(width: 6),
          ],
          if (mine && onEdit != null)
            IconButton(
              key: const ValueKey('editTranscript'),
              tooltip: editTooltip,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_rounded, size: 18),
              onPressed: onEdit,
            ),
          Flexible(child: Semantics(label: label, child: bubble)),
        ],
      ),
    );
  }
}
