import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/bolo_widgets.dart';
import '../../core/dhaka_time.dart';
import '../../core/widgets/bolo_card.dart';
import '../../l10n/app_localizations.dart';
import 'notes_repository.dart';

/// Plan → Notes. Typed notes, kept only on this phone (docs/16 § 16.10).
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final all = ref.watch(notesProvider).value ?? const <Note>[];
    final q = _query.trim().toLowerCase();
    final notes = q.isEmpty ? all : all.where((n) => n.body.toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.featureNotesName)),
      floatingActionButton: FloatingActionButton(
        heroTag: 'notesAdd',
        tooltip: l.notesNew,
        onPressed: () => _open(context, null),
        child: const Icon(Icons.add_rounded),
      ),
      body: ListView(key: const ValueKey('notesList'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
        Text(l.notesLocalOnly, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        if (all.isNotEmpty) ...[
          TextField(
            key: const ValueKey('notesSearch'),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: l.notesSearch),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
        ],
        if (all.isEmpty)
          BoloCard(key: const ValueKey('notesEmpty'), child: EmptyState(icon: Icons.sticky_note_2_outlined, title: l.notesEmpty))
        else if (notes.isEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Text(l.notesNoMatch)),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BoloCard(
              key: ValueKey('note-${n.id}'),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              onTap: () => _open(context, n),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: n.pinned ? Icon(Icons.push_pin_rounded, color: theme.colorScheme.primary, semanticLabel: l.notesPinned) : null,
                title: Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [if (n.preview.isNotEmpty) n.preview, DhakaTime.formatDate(n.updatedAt, lang)].join('\n'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: PopupMenuButton<String>(
                  key: ValueKey('noteMenu-${n.id}'),
                  onSelected: (v) => v == 'pin' ? _togglePin(n) : _delete(context, n),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'pin', child: Text(n.pinned ? l.notesUnpin : l.notesPin)),
                    PopupMenuItem(value: 'delete', child: Text(l.delete)),
                  ],
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Future<void> _open(BuildContext context, Note? note) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: note)));

  Future<void> _togglePin(Note n) => ref.read(notesRepositoryProvider).setPinned(n.id, !n.pinned);

  /// Asks first, then offers Undo (the note is a tombstone until then).
  Future<void> _delete(BuildContext context, Note n) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(notesRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.notesDeleteConfirm),
        content: Text(n.title, maxLines: 3, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(key: const ValueKey('noteDeleteConfirm'), onPressed: () => Navigator.pop(c, true), child: Text(l.delete)),
        ],
      ),
    );
    if (ok != true) return;
    await repo.delete(n.id);
    messenger.showSnackBar(SnackBar(
      content: Text(l.notesDeleted),
      action: SnackBarAction(label: l.undo, onPressed: () => repo.restore(n.id)),
    ));
  }
}

/// Writing or changing one note. Saved only when the user taps Save; going
/// back with changes asks before throwing them away.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.note});
  final Note? note;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _text = TextEditingController(text: widget.note?.body ?? '');
  bool _saving = false;

  bool get _changed => _text.text.trim() != (widget.note?.body ?? '').trim();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final repo = ref.read(notesRepositoryProvider);
    final note = widget.note;
    if (note == null) {
      await repo.add(_text.text);
    } else {
      await repo.update(note.id, _text.text);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<bool> _confirmDiscard() async {
    final l = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.notesDiscardTitle),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.notesKeepEditing)),
          FilledButton(key: const ValueKey('noteDiscard'), onPressed: () => Navigator.pop(c, true), child: Text(l.notesDiscard)),
        ],
      ),
    );
    return discard == true;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _text,
      builder: (context, value, _) {
        final canSave = value.text.trim().isNotEmpty && _changed && !_saving;
        return PopScope(
          canPop: !_changed || _saving,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final navigator = Navigator.of(context);
            // Navigator.pop is unconditional (PopScope only guards back).
            if (await _confirmDiscard() && mounted) navigator.pop();
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.note == null ? l.notesNew : l.notesEdit),
              actions: [
                TextButton(key: const ValueKey('noteSave'), onPressed: canSave ? _save : null, child: Text(l.save)),
              ],
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: TextField(
                  key: const ValueKey('noteText'),
                  controller: _text,
                  autofocus: widget.note == null,
                  maxLines: null,
                  expands: true,
                  maxLength: NotesRepository.maxLength,
                  keyboardType: TextInputType.multiline,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(hintText: l.notesHint),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
