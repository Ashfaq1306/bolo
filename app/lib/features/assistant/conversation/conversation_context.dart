import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../command/parsed_command.dart';

/// The **current conversation** (docs/14 § Context boundaries).
///
/// What it is, and what it is not:
/// - In memory only. Never written to disk, never logged, never sent
///   anywhere by the app today. It is gone when the app restarts.
/// - Short-lived: after [idleExpiry] without activity it starts fresh, and
///   only the last [maxTurns] turns are kept.
/// - Not long-term memory (that is user-controlled, see
///   `assistant/memory/`), and not records (those are in the database).
/// - The last record *proposal* is remembered for [proposalExpiry] so the
///   user can correct it by voice ("actually, make it 11"); it is forgotten
///   as soon as that proposal is saved, so a correction can never create a
///   second copy of something already saved.
enum TurnRole { user, assistant }

class ConversationTurn {
  const ConversationTurn(this.role, this.text, this.at, {this.private = false, this.fromAi = false});
  final TurnRole role;
  final String text;
  final DateTime at;

  /// Written by the conversational AI (docs/20 Phase 4): shown in its own,
  /// labelled bubble, never with the styling of a verified result.
  final bool fromAi;

  /// Bolo said something taken from the user's records (a spending total, a
  /// card's amount and person). Kept for the screen, never sent to an AI
  /// (docs/14 F15: no records are attached automatically).
  final bool private;
}

/// The last records question (docs/20 Phase 3), so "what about last
/// month?" can follow it. Only the kind, period and category: never an
/// amount, a name or the answer.
class QueryFrame {
  const QueryFrame({required this.what, this.period, this.category});
  final String what;
  final String? period;
  final String? category;
}

class ConversationContext {
  const ConversationContext({this.turns = const [], this.lastProposal, this.lastProposalAt, this.lastActivity, this.lastQuery});

  static const maxTurns = 12;
  static const maxTurnChars = 500;
  static const idleExpiry = Duration(minutes: 5);
  static const proposalExpiry = Duration(minutes: 3);

  final List<ConversationTurn> turns;
  final ParsedCommand? lastProposal;
  final DateTime? lastProposalAt;
  final DateTime? lastActivity;
  final QueryFrame? lastQuery;

  /// The records question a follow-up may refer to; it expires with the
  /// conversation ([idleExpiry]) and is cleared with it.
  QueryFrame? followUpFrame(DateTime now) => isStale(now) ? null : lastQuery;

  bool isStale(DateTime now) => lastActivity != null && now.difference(lastActivity!) > idleExpiry;

  /// The proposal a correction may refer to, if it is still fresh.
  ParsedCommand? correctable(DateTime now) {
    final p = lastProposal, at = lastProposalAt;
    if (p == null || at == null || isStale(now) || now.difference(at) > proposalExpiry) return null;
    return p;
  }

  /// Recent turns, oldest first.
  List<ConversationTurn> recent(DateTime now) => isStale(now) ? const [] : turns;

  /// What an AI may be given as context for [currentText] (F15): recent,
  /// oldest first, without private (record) turns, and without the current
  /// sentence itself, which is sent separately.
  List<ConversationTurn> forAi(DateTime now, {required String currentText}) {
    final list = recent(now).where((t) => !t.private).toList();
    if (list.isNotEmpty && list.last.role == TurnRole.user && list.last.text == currentText.trim()) list.removeLast();
    return list;
  }
}

class ConversationNotifier extends Notifier<ConversationContext> {
  @override
  ConversationContext build() => const ConversationContext();

  DateTime get _now => ref.read(clockProvider)();

  ConversationContext _fresh() => state.isStale(_now) ? const ConversationContext() : state;

  void _add(TurnRole role, String text, {bool private = false, bool fromAi = false}) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final now = _now;
    final base = _fresh();
    final capped = clean.length > ConversationContext.maxTurnChars ? clean.substring(0, ConversationContext.maxTurnChars) : clean;
    final turns = [...base.turns];
    // The same thing twice in a row (a repeated final result, a question
    // said again) is one turn, not two (F15).
    if (turns.isNotEmpty && turns.last.role == role && turns.last.text == capped) turns.removeLast();
    turns.add(ConversationTurn(role, capped, now, private: private, fromAi: fromAi));
    state = ConversationContext(
      turns: turns.length > ConversationContext.maxTurns ? turns.sublist(turns.length - ConversationContext.maxTurns) : turns,
      lastProposal: base.lastProposal,
      lastProposalAt: base.lastProposalAt,
      lastActivity: now,
      lastQuery: base.lastQuery,
    );
  }

  void user(String text) => _add(TurnRole.user, text);

  /// [private]: the text comes from the user's records (see ConversationTurn).
  /// [fromAi]: written by the conversational AI (labelled on screen).
  void assistant(String text, {bool private = false, bool fromAi = false}) => _add(TurnRole.assistant, text, private: private, fromAi: fromAi);

  /// A records question was asked: remember what it was about (not the answer).
  void queried(QueryFrame frame) {
    final base = _fresh();
    state = ConversationContext(turns: base.turns, lastProposal: base.lastProposal, lastProposalAt: base.lastProposalAt, lastActivity: _now, lastQuery: frame);
  }

  String? _owner;

  /// Whose conversation this is: `guest` or `account:<uid>` (F2). When it
  /// changes (sign-in, sign-out, another account) everything is forgotten,
  /// so one account never sees another's turns or proposals. Returns true
  /// when the context was cleared.
  bool ownerChanged(String owner) {
    final changed = _owner != null && _owner != owner;
    _owner = owner;
    if (changed) clear();
    return changed;
  }

  String? get owner => _owner;

  void proposed(ParsedCommand p) {
    final base = _fresh();
    state = ConversationContext(turns: base.turns, lastProposal: p, lastProposalAt: _now, lastActivity: _now, lastQuery: base.lastQuery);
  }

  /// The proposal was saved (or is no longer something to correct).
  void proposalDone() {
    state = ConversationContext(turns: state.turns, lastActivity: state.lastActivity, lastQuery: state.lastQuery);
  }

  void clear() => state = const ConversationContext();
}

final conversationProvider = NotifierProvider<ConversationNotifier, ConversationContext>(ConversationNotifier.new);
