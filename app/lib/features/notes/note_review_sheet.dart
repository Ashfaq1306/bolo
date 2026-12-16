import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import 'notes_repository.dart';

/// "Take a note: …" by voice: the text Bolo heard, editable. Saved only when
/// the user taps Save (Bolo only proposes, CLAUDE.md). Returns the text, or
/// null when cancelled.
class NoteReviewSheet extends StatefulWidget {
  const NoteReviewSheet({super.key, required this.text});
  final String text;

  @override
  State<NoteReviewSheet> createState() => _NoteReviewSheetState();
}

class _NoteReviewSheetState extends State<NoteReviewSheet> {
  late final TextEditingController _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.screen + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.notesNew, style: theme.textTheme.titleLarge),
        const SizedBox(height: Space.xs),
        Text(l.notesLocalOnly, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: Space.md),
        TextField(
          key: const ValueKey('noteReviewText'),
          controller: _text,
          minLines: 2,
          maxLines: 8,
          maxLength: NotesRepository.maxLength,
          decoration: InputDecoration(hintText: l.notesHint),
        ),
        const SizedBox(height: Space.sm),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _text,
          builder: (context, value, _) => Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))),
            const SizedBox(width: Space.md),
            Expanded(
              child: FilledButton(
                key: const ValueKey('noteReviewSave'),
                onPressed: value.text.trim().isEmpty ? null : () => Navigator.pop(context, _text.text.trim()),
                child: Text(l.save),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
