import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/bolo_database.dart';
import '../../data/device_identity.dart';

/// A plain note (Plan → Notes, docs/16 § 16.10).
class Note {
  const Note({required this.id, required this.body, required this.createdAt, required this.updatedAt, this.pinned = false});
  final String id;
  final String body;
  final bool pinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The first non-empty line, shown as the note's title.
  String get title => body.split('\n').map((l) => l.trim()).firstWhere((l) => l.isNotEmpty, orElse: () => '');

  /// The rest, for a one- or two-line preview.
  String get preview {
    final lines = body.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    return lines.length < 2 ? '' : lines.skip(1).join(' ');
  }
}

/// Notes in the local database, for one owner. Notes are kept **on this
/// phone** for every user (guests and registered accounts alike); there is
/// no Firestore copy until registered sync (Phase 2) adds one. Deletes are
/// tombstones, so "Undo" can bring a note back and future sync can see them.
class NotesRepository {
  NotesRepository(this._db, {required this.ownerScope, required this.deviceId, DateTime Function() clock = DateTime.now})
      : _now = clock;

  final BoloDatabase _db;
  final String ownerScope;
  final String deviceId;
  final DateTime Function() _now;

  /// Longest note accepted (a guard against pasting a whole book).
  static const maxLength = 10000;

  int get _nowMs => _now().toUtc().millisecondsSinceEpoch;

  /// Pinned first, then the most recently changed.
  Stream<List<Note>> watch() {
    final q = _db.select(_db.notes)
      ..where((t) => t.ownerScope.equals(ownerScope) & t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.pinned), (t) => OrderingTerm.desc(t.updatedAt)]);
    return q.watch().map((rows) => rows.map(_fromRow).toList());
  }

  /// Creates a note and returns its id, or null when [body] is blank.
  Future<String?> add(String body) async {
    final text = _clean(body);
    if (text.isEmpty) return null;
    final id = newRecordId();
    final now = _nowMs;
    await _db.into(_db.notes).insert(NotesCompanion.insert(
          id: id,
          ownerScope: ownerScope,
          createdAt: now,
          updatedAt: now,
          lastDeviceId: deviceId,
          body: text,
        ));
    return id;
  }

  /// Replaces the text. A blank text is refused (delete instead).
  Future<bool> update(String id, String body) async {
    final text = _clean(body);
    if (text.isEmpty) return false;
    return await _patch(id, NotesCompanion(body: Value(text))) == 1;
  }

  Future<void> setPinned(String id, bool pinned) => _patch(id, NotesCompanion(pinned: Value(pinned)));

  Future<void> delete(String id) => _patch(id, NotesCompanion(deletedAt: Value(_nowMs)));

  /// Undo for [delete].
  Future<void> restore(String id) => _patch(id, const NotesCompanion(deletedAt: Value(null)), includeDeleted: true);

  String _clean(String body) {
    final t = body.trim();
    return t.length > maxLength ? t.substring(0, maxLength) : t;
  }

  /// Changes one of this owner's notes and stamps it (rev + 1, time, device).
  Future<int> _patch(String id, NotesCompanion fields, {bool includeDeleted = false}) {
    final stamp = _nowMs;
    return _db.transaction(() async {
      final current = await (_db.select(_db.notes)
            ..where((t) => t.id.equals(id) & t.ownerScope.equals(ownerScope) & (includeDeleted ? const Constant(true) : t.deletedAt.isNull())))
          .getSingleOrNull();
      if (current == null) return 0;
      return (_db.update(_db.notes)..where((t) => t.id.equals(id) & t.ownerScope.equals(ownerScope))).write(fields.copyWith(
        rev: Value(current.rev + 1),
        updatedAt: Value(stamp),
        lastDeviceId: Value(deviceId),
      ));
    });
  }

  static Note _fromRow(NoteRow r) => Note(
        id: r.id,
        body: r.body,
        pinned: r.pinned,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r.createdAt, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(r.updatedAt, isUtc: true),
      );
}

/// The notes of whoever uses the app now: the guest workspace on this
/// phone, or the registered account (still only on this phone).
final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  final identity = ref.watch(deviceIdentityProvider);
  final uid = ref.watch(registeredUidProvider);
  return NotesRepository(
    ref.watch(databaseProvider),
    ownerScope: uid == null ? identity.guestScope : DeviceIdentity.accountScope(uid),
    deviceId: identity.deviceId,
    clock: ref.watch(clockProvider),
  );
});

final notesProvider = StreamProvider<List<Note>>((ref) => ref.watch(notesRepositoryProvider).watch());
