import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../voice/bolo_character.dart';
import '../assistant/conversation/conversation_context.dart';
import '../command/capture_controller.dart';

/// The current conversation as chat bubbles under Bolo: what the user
/// said (right) and what Bolo answered (left). Replaces the 5-second
/// snackbar, so an answer (a weather report, a Wikipedia summary, today's
/// plan) can be read again.
///
/// Shows only the in-memory conversation (last turns, reset after 5 minutes
/// idle). Over the lock screen ([privacy]) only Bolo's replies that don't
/// come from the user's records are shown, and nothing can be edited.
class ConversationView extends ConsumerWidget {
  const ConversationView({super.key, required this.onEdit, this.privacy = false, this.editable = true, this.maxTurns = 4, this.lastTurnKey});

  /// Put on the newest turn, so Home can bring it into view.
  final GlobalKey? lastTurnKey;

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
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
      child: Column(children: [
        // Start over: forgets the conversation (and any open question),
        // never the records.
        if (!privacy && editable)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: const ValueKey('newChat'),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: () {
                ref.read(captureControllerProvider.notifier).startNewConversation();
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l.newChatDone)));
              },
              icon: const Icon(Icons.add_comment_outlined, size: 18),
              label: Text(l.newChat),
            ),
          ),
        for (var i = 0; i < shown.length; i++)
          _Bubble(
            key: ValueKey('turn$i'),
            contentKey: i == shown.length - 1 ? lastTurnKey : null,
            turn: shown[i],
            label: shown[i].role == TurnRole.user ? l.heard : null,
            aiLabel: l.chatAiLabel,
            // Turns by the same speaker sit close together; Bolo's face shows
            // once per run of its replies.
            continues: i > 0 && shown[i - 1].role == shown[i].role,
            editTooltip: l.editTranscript,
            onEdit: !privacy && editable && i == lastUser ? () => onEdit(shown[i].text) : null,
          ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.turn, required this.label, required this.editTooltip, required this.aiLabel, this.onEdit, this.continues = false, this.contentKey});
  final GlobalKey? contentKey;
  final String aiLabel;
  final ConversationTurn turn;
  final bool continues;
  final String? label;
  final String editTooltip;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.palette;
    final mine = turn.role == TurnRole.user;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: mine ? palette.userBubble : palette.assistantBubble,
        border: mine ? null : Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(Radii.lg),
          topRight: const Radius.circular(Radii.lg),
          bottomLeft: Radius.circular(mine ? Radii.lg : 6),
          bottomRight: Radius.circular(mine ? 6 : Radii.lg),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        // An AI answer says so: it is a reply, never a done action.
        if (turn.fromAi)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xxs),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.auto_awesome_rounded, size: 14, color: scheme.primary),
              const SizedBox(width: 4),
              Text(aiLabel, key: const ValueKey('aiReplyLabel'), style: theme.textTheme.labelSmall?.copyWith(color: scheme.primary)),
            ]),
          ),
        Text(
          turn.text,
          style: theme.textTheme.bodyLarge?.copyWith(color: mine ? palette.onUserBubble : scheme.onSurface),
        ),
      ]),
    );
    return Padding(
      key: contentKey,
      padding: EdgeInsets.only(top: continues ? Space.xxs : Space.sm, bottom: Space.xxs),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            // Bolo's own face (from the app icon), still: no animation per message.
            if (continues) const SizedBox(width: 30) else const BoloCharacter(size: 30, badge: true, animate: false),
            const SizedBox(width: Space.sm),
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
