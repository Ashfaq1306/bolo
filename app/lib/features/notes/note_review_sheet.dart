import 'package:flutter/material.dart';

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
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.notesNew, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(l.notesLocalOnly, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('noteReviewText'),
          controller: _text,
          minLines: 2,
          maxLines: 8,
          maxLength: NotesRepository.maxLength,
          decoration: InputDecoration(hintText: l.notesHint),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _text,
          builder: (context, value, _) => Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))),
            const SizedBox(width: 12),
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
