import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/conversation/conversation_context.dart';
import '../assistant/conversation/conversational_ai.dart';
import '../assistant/conversation/follow_up.dart';
import '../assistant/conversation/query_follow_up.dart';
import '../assistant/tools/assistant_router.dart';
import '../assistant/tools/router_v15.dart';
import '../assistant/tools/tool_catalog.dart';
import '../assistant/tools/tool_types.dart';
import '../records/models.dart';
import '../voice/speech_service.dart';
import 'command_service.dart';
import 'on_device_parser.dart';
import 'debt_direction.dart';
import 'parsed_command.dart';
import 'transcript_normalizer.dart';

enum CapturePhase { idle, listening, thinking }

enum CaptureMessage {
  none,
  micUnavailable,
  micPermission,
  micBusy,

  /// The emergency stop is on.
  micStopped,
  speechLanguageUnavailable,
  speechNetwork,
  speechServiceError,
  heardNothing,
  notRecognized,
  offlineSaved,
  quotaExceeded,
  serverError,
  tooLong,
  notSignedIn,

  /// "Correct by voice": what was said held no new time, date or amount;
  /// the card is shown again to edit by hand.
  correctionNotUnderstood,

  /// The conversational AI couldn't answer (docs/20 Phase 4, G8): each
  /// failure says what happened, never "didn't understand".
  aiOffline,
  aiQuota,
  aiNotEntitled,
  aiServer,
  aiTimeout,

  /// AI answers need an unlocked phone (D4).
  aiLocked,
}

/// What Bolo says when the AI couldn't answer (G8): one message each.
CaptureMessage aiFailureMessage(AiFailure f) => switch (f) {
      AiFailure.offline => CaptureMessage.aiOffline,
      AiFailure.quota => CaptureMessage.aiQuota,
      AiFailure.notEntitled => CaptureMessage.aiNotEntitled,
      AiFailure.server => CaptureMessage.aiServer,
      AiFailure.timeout => CaptureMessage.aiTimeout,
      AiFailure.locked => CaptureMessage.aiLocked,
    };

/// The message to show for a failed listening attempt.
CaptureMessage messageForSpeechFailure(SpeechFailure? f) => switch (f) {
      SpeechFailure.permissionDenied => CaptureMessage.micPermission,
      SpeechFailure.recognizerUnavailable => CaptureMessage.micUnavailable,
      SpeechFailure.languageUnavailable => CaptureMessage.speechLanguageUnavailable,
      SpeechFailure.network => CaptureMessage.speechNetwork,
      SpeechFailure.micBusy => CaptureMessage.micBusy,
      SpeechFailure.notRecognized => CaptureMessage.notRecognized,
      SpeechFailure.serviceError || SpeechFailure.unknown => CaptureMessage.speechServiceError,
      SpeechFailure.noSpeech || null => CaptureMessage.heardNothing,
    };

/// Bolo asked the user for a missing detail ("কী লিখব?") and waits for it.
class PendingQuestion {
  const PendingQuestion({required this.call, required this.slot, required this.askedAt, this.attempts = 0});
  final ToolCall call;
  final String slot;
  final int attempts;

  /// When Bolo asked; see [questionExpiry].
  final DateTime askedAt;
}

/// How long an unanswered question (tool or record) stays open. After that
/// it is dropped, so it can never take a later, unrelated request as its
/// answer (docs/14 F9). Each question is also asked at most twice.
const questionExpiry = Duration(minutes: 2);

/// Limits on Bolo listening again by itself after it answered (docs/14 F10).
/// Tapping the robot (or the wake word) starts a fresh budget.
class FollowUpBudget {
  /// Automatic re-listens in a row without the user starting again.
  static const maxAutoTurns = 5;

  /// "Didn't understand" answers in a row (e.g. a TV in the background).
  static const maxUnclearInARow = 2;

  int _turns = 0;
  int _unclear = 0;

  void reset() {
    _turns = 0;
    _unclear = 0;
  }

  /// Called after each answer; true when Bolo may listen once more.
  bool next({required bool unclear}) {
    _unclear = unclear ? _unclear + 1 : 0;
    if (_unclear >= maxUnclearInARow) return false;
    _turns++;
    return _turns <= maxAutoTurns;
  }
}

class CaptureState {
  const CaptureState({
    this.phase = CapturePhase.idle,
    this.transcript = '',
    this.level = 0,
    this.micOpen = false,
    this.message = CaptureMessage.none,
    this.proposal,
    this.proposalSerial = 0,
    this.toolCall,
    this.toolSerial = 0,
    this.pending,
    this.followUp = false,
    this.recordQuestion,
    this.questionSerial = 0,
    this.correction,
  });

  final CapturePhase phase;
  final String transcript;
  final double level;

  /// Listening, and the microphone really is on ([SpeechState.micOpen]): only
  /// then may the screen say so.
  final bool micOpen;
  final CaptureMessage message;

  /// A proposal waiting for the user's review on the confirmation card.
  final ParsedCommand? proposal;

  /// Increments with each new proposal so the UI opens the card exactly once.
  final int proposalSerial;

  /// A phone action to run (the UI runs it once per [toolSerial]).
  final ToolCall? toolCall;
  final int toolSerial;

  /// A question Bolo asked; the next thing the user says answers it.
  final PendingQuestion? pending;

  /// Listening for a follow-up after Bolo answered: silence just ends the
  /// conversation (no "I didn't hear anything").
  final bool followUp;

  /// Bolo asked for a missing detail of a record ("When is it due?"); the
  /// next thing the user says answers it. The draft is kept meanwhile.
  final RecordQuestion? recordQuestion;

  /// Increments with each new [recordQuestion] so the UI asks exactly once.
  final int questionSerial;

  /// The user tapped "correct by voice" on a card: the next sentence
  /// changes that draft (docs/14 § 14.4).
  final PendingCorrection? correction;

  CaptureState copyWith({CapturePhase? phase, String? transcript, double? level, bool? micOpen, CaptureMessage? message, ParsedCommand? proposal, int? proposalSerial}) =>
      CaptureState(
        phase: phase ?? this.phase,
        transcript: transcript ?? this.transcript,
        level: level ?? this.level,
        micOpen: micOpen ?? this.micOpen,
        message: message ?? this.message,
        proposal: proposal ?? this.proposal,
        proposalSerial: proposalSerial ?? this.proposalSerial,
        toolCall: toolCall,
        toolSerial: toolSerial,
        pending: pending,
        followUp: followUp,
        recordQuestion: recordQuestion,
        questionSerial: questionSerial,
        correction: correction,
      );
}

/// "thak", "cancel", "বাদ দাও": stop the current conversation.
bool isCancelWord(String text) => RegExp(
      r'^\s*(na|no|nah|thak|thaak|baad dao|bad dao|cancel|stop|never ?mind|forget it|লাগবে না|না|থাক|বাদ দাও|বাদ|বাতিল)[\s.!।]*$',
      caseSensitive: false,
    ).hasMatch(text);

/// Orchestrates: listen -> transcript -> parseCommand -> proposal.
/// It never saves anything; saving happens only from the confirmation card.
class CaptureController extends Notifier<CaptureState> {
  StreamSubscription<SpeechState>? _sub;
  bool _handledFinal = false;

  @override
  CaptureState build() {
    ref.onDispose(() => _sub?.cancel());
    return const CaptureState();
  }

  SpeechService get _speech => ref.read(speechServiceProvider);

  /// The source of the last command: voice conversations continue by voice.
  RecordSource lastSource = RecordSource.text;

  /// The user is talking, not typing. Only then may Bolo open the microphone
  /// for an answer: after a typed request it stays closed (v1.9.6).
  bool get spoken => lastSource == RecordSource.voice;

  final _followUps = FollowUpBudget();

  /// After Bolo answered by voice: may it listen again by itself? Bounded
  /// by [FollowUpBudget] so it can't keep listening indefinitely.
  bool allowFollowUp({required bool unclear}) => _followUps.next(unclear: unclear);

  DateTime get _now => ref.read(clockProvider)();

  /// Bumped when the account changes; work that started before is dropped.
  int _ownerEpoch = 0;

  /// The signed-in account changed, or guest ↔ account (F2). Everything
  /// in flight for the previous owner is forgotten: conversation, last
  /// proposal, open questions, a voice correction, listening, and any
  /// understanding still running. Records are never touched.
  Future<void> accountChanged(String owner) async {
    if (!ref.read(conversationProvider.notifier).ownerChanged(owner)) return;
    _ownerEpoch++;
    if (state.phase == CapturePhase.listening) {
      _handledFinal = true;
      await _speech.cancel();
    }
    resetConversation();
    state = CaptureState(proposalSerial: state.proposalSerial, toolSerial: state.toolSerial, questionSerial: state.questionSerial);
  }

  /// Forgets every open question and the follow-up budget (a locked wake
  /// session starts, or the user walked away). Records are never touched.
  void resetConversation() {
    _followUps.reset();
    state = CaptureState(
      phase: state.phase,
      transcript: '',
      level: state.level,
      proposalSerial: state.proposalSerial,
      toolSerial: state.toolSerial,
      questionSerial: state.questionSerial,
    );
  }

  /// "Start over" / the New chat button (docs/20 Phase 3, G5): forgets the
  /// conversation (turns, the last records question, open questions, a
  /// voice correction and the last proposal). Records, settings, contact
  /// names and the user's name are not touched.
  void startNewConversation() {
    ref.read(conversationProvider.notifier).clear();
    resetConversation();
  }

  /// Starts (or stops) listening. [followUp]: Bolo just answered and listens
  /// for a next instruction; silence then ends the conversation quietly.
  Future<void> toggleListening({bool followUp = false}) async {
    if (_starting) {
      // A second tap before the microphone is on. While the recognizer is
      // still being prepared it is a double tap (one session is enough);
      // once the screen says so, it means "stop".
      if (state.phase == CapturePhase.listening) await cancelListening();
      return;
    }
    _starting = true;
    try {
      await _toggleListening(followUp: followUp);
    } finally {
      _starting = false;
    }
  }

  bool _starting = false;

  Future<void> _toggleListening({required bool followUp}) async {
    if (state.phase == CapturePhase.listening) {
      await _speech.stop();
      return;
    }
    if (state.phase == CapturePhase.thinking) return;
    // The user (or the wake word) started this: a fresh follow-up budget.
    if (!followUp) _followUps.reset();

    final stopped = await ref.read(deviceBridgeProvider).emergencyStopped();
    if (stopped || !await _speech.init()) {
      final message = stopped ? CaptureMessage.micStopped : messageForSpeechFailure(_speech.initFailure ?? SpeechFailure.recognizerUnavailable);
      // An open question can't be answered by voice now: drop it, so it
      // can't swallow the next (typed) request (docs/14 F9). A record draft
      // is shown as a card instead of being lost.
      final draft = state.recordQuestion?.draft ?? state.correction?.draft;
      state = CaptureState(
        transcript: state.transcript,
        message: message,
        proposalSerial: state.proposalSerial,
        toolSerial: state.toolSerial,
        questionSerial: state.questionSerial,
      );
      if (draft != null) {
        _propose(draft, heard: state.transcript, ask: false);
        state = state.copyWith(message: message);
      }
      return;
    }
    // The user left while Bolo was speaking or getting ready: stay quiet.
    if (!ref.read(onScreenProvider)()) return;
    _handledFinal = false;
    _sub ??= _speech.states.listen(_onSpeech);
    state = CaptureState(
      phase: CapturePhase.listening,
      pending: state.pending,
      followUp: followUp,
      proposalSerial: state.proposalSerial,
      toolSerial: state.toolSerial,
      recordQuestion: state.recordQuestion,
      questionSerial: state.questionSerial,
      correction: state.correction,
    );
    await _releaseWakeMic();
    if (state.phase != CapturePhase.listening) return; // cancelled meanwhile
    if (!ref.read(onScreenProvider)()) return cancelListening();
    await _speech.start(localeId: ref.read(speechLocaleProvider));
  }

  /// The hands-free wake word listener holds the microphone. Android gives a
  /// second recorder silence or ERROR_AUDIO, which used to show up as
  /// "I didn't hear anything". Pause it and wait until it has let go.
  Future<void> _releaseWakeMic() async {
    final device = ref.read(deviceBridgeProvider);
    if (!await device.wakeMicInUse()) return;
    await device.wakePause();
    for (var i = 0; i < 20 && await device.wakeMicInUse(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  void _onSpeech(SpeechState s) {
    if (state.phase != CapturePhase.listening) return;
    final correction = state.correction;
    if (correction != null && s.text.trim().isEmpty && (s.error != null || s.failure != null || s.isFinal || !s.listening)) {
      // Nothing said: the card comes back as it was, to edit by hand.
      _handledFinal = true;
      _propose(correction.draft, heard: state.transcript, ask: false);
      return;
    }
    final question = state.recordQuestion;
    if (question != null && s.text.trim().isEmpty && (s.error != null || s.failure != null || s.isFinal || !s.listening)) {
      // No answer to "when?": never lose the draft, show it as it is.
      _handledFinal = true;
      _propose(question.draft, heard: state.transcript, ask: false);
      return;
    }
    if ((s.error != null || s.failure != null) && s.text.isEmpty) {
      _handledFinal = true;
      final quiet = state.followUp && (s.failure == SpeechFailure.noSpeech || s.failure == null);
      state = _idle(message: quiet ? CaptureMessage.none : messageForSpeechFailure(s.failure));
      if (quiet) _conversationEnded();
      return;
    }
    state = state.copyWith(transcript: s.text, level: s.level, micOpen: s.micOpen || s.text.isNotEmpty);
    final ended = s.isFinal || !s.listening;
    if (ended && !_handledFinal) {
      _handledFinal = true;
      if (s.text.trim().isEmpty) {
        final quiet = state.followUp;
        state = _idle(message: quiet ? CaptureMessage.none : CaptureMessage.heardNothing);
        if (quiet) _conversationEnded();
      } else {
        unawaited(submit(s.text, source: RecordSource.voice));
      }
    }
  }

  /// Back to idle. A question nobody answered is dropped (the conversation
  /// timed out), so it can't swallow a later, unrelated command.
  CaptureState _idle({CaptureMessage message = CaptureMessage.none}) => CaptureState(
    transcript: state.transcript,
    message: message,
    proposalSerial: state.proposalSerial,
    toolSerial: state.toolSerial,
    questionSerial: state.questionSerial,
  );

  /// Stops listening without acting on what was heard (the app went to the
  /// background, or the user left). Releases the microphone right away.
  Future<void> cancelListening() async {
    if (state.phase != CapturePhase.listening) return;
    _handledFinal = true;
    final question = state.recordQuestion;
    // A pending voice correction is simply forgotten: the user left.
    state = _idle();
    await _speech.cancel();
    if (question != null) _propose(question.draft, heard: state.transcript, ask: false);
  }

  void _conversationEnded() {
    state = CaptureState(transcript: state.transcript, proposalSerial: state.proposalSerial, toolSerial: state.toolSerial);
    unawaited(ref.read(wakeSessionProvider.notifier).end());
  }

  /// Bolo needs a detail: remember the question; the UI says it and listens.
  void ask(ToolCall call, String slot, {int attempts = 0}) {
    state = CaptureState(
      transcript: state.transcript,
      proposalSerial: state.proposalSerial,
      toolSerial: state.toolSerial,
      pending: PendingQuestion(call: call, slot: slot, attempts: attempts, askedAt: _now),
      questionSerial: state.questionSerial,
    );
  }

  /// Drops a pending question (the user cancelled or walked away).
  void clearPending() {
    if (state.pending == null) return;
    state = CaptureState(transcript: state.transcript, proposalSerial: state.proposalSerial, toolSerial: state.toolSerial);
  }

  void _runTool(ToolCall call, String transcript, {PendingQuestion? pending}) {
    // Remember what a records question was about, so "what about last
    // month?" can follow it (the kind, period and category only).
    if (call.id == Tools.queryRecords && call.args[cancelArg] != true) {
      final what = call.str('what');
      if (what != null) ref.read(conversationProvider.notifier).queried(QueryFrame(what: what, period: call.str('period'), category: call.str('category')));
    }
    state = CaptureState(
      transcript: transcript,
      proposalSerial: state.proposalSerial,
      toolCall: call,
      toolSerial: state.toolSerial + 1,
      pending: pending,
      questionSerial: state.questionSerial,
    );
  }

  /// A record proposal is ready: either ask for its one missing detail
  /// (voice only), or hand it to the UI, which opens the confirmation card.
  void _propose(ParsedCommand p, {required String heard, String? understood, bool ask = true, CaptureMessage message = CaptureMessage.none}) {
    if (ask && lastSource == RecordSource.voice) {
      // Judged on the prepared text: "10 a.m." / "দশটায়" count as a time.
      final slot = missingDetail(p, understood ?? heard);
      if (slot != null) {
        _ask(RecordQuestion(draft: p, slot: slot, lang: replyLanguage(heard), askedAt: _now));
        return;
      }
    }
    ref.read(conversationProvider.notifier).proposed(p);
    state = CaptureState(
      transcript: heard,
      message: message,
      proposal: p,
      proposalSerial: state.proposalSerial + 1,
      toolSerial: state.toolSerial,
      questionSerial: state.questionSerial,
    );
  }

  void _ask(RecordQuestion q) {
    state = CaptureState(
      transcript: state.transcript,
      proposalSerial: state.proposalSerial,
      toolSerial: state.toolSerial,
      recordQuestion: q,
      questionSerial: state.questionSerial + 1,
    );
  }

  void _answerRecordQuestion(RecordQuestion q, String answer, String heard) {
    // "না" to "will he pay it back?" is an answer, not a skip.
    final answersLoan = q.slot == RecordSlot.loan && answerLoan(answer.toLowerCase()) != null;
    if (!answersLoan && (isSkipAnswer(answer) || isCancelWord(answer))) {
      _propose(q.draft, heard: heard, ask: false);
      return;
    }
    // Any words can answer "remind you about what?", so there a clear new
    // request ("battery koto?") wins.
    final instead = q.slot == RecordSlot.what ? _newRequest(answer, heard) : null;
    if (instead != null) {
      _runTool(instead.withArg(droppedArg, true), heard);
      return;
    }
    final filled = fillRecordSlot(q, answer, ref.read(clockProvider)());
    if (filled != null) {
      _propose(filled, heard: heard, ask: false);
      return;
    }
    // Not an answer but a new request ("actually, what's the weather?"):
    // the draft is dropped, never saved, and never comes back (G4).
    final other = _newRequest(answer, heard);
    if (other != null) {
      _runTool(other.withArg(droppedArg, true), heard);
    } else if (q.attempts >= 1) {
      _propose(q.draft, heard: heard, ask: false); // the card lets them type it
    } else {
      _ask(RecordQuestion(draft: q.draft, slot: q.slot, lang: q.lang, askedAt: _now, attempts: q.attempts + 1));
    }
  }

  /// The user tapped "correct by voice" on [draft]'s card (with their edits).
  /// The next sentence may change its time, date or amount; the UI then
  /// says the prompt and starts listening.
  void startCorrection(ParsedCommand draft, {required String lang}) {
    _followUps.reset();
    state = CaptureState(
      transcript: state.transcript,
      proposalSerial: state.proposalSerial,
      toolSerial: state.toolSerial,
      questionSerial: state.questionSerial,
      correction: PendingCorrection(draft: draft, lang: lang, askedAt: _now),
    );
  }

  void _answerCorrection(PendingCorrection c, String answer, String heard) {
    if (isCancelWord(answer)) {
      // "থাক" / "cancel": drop it. Nothing was saved, nothing comes back.
      _runTool(ToolCall(Tools.chat, {'kind': 'ok', cancelArg: true}, lang: c.lang, transcript: heard), heard);
      return;
    }
    final amended = amendProposal(c.draft, answer, _now, explicit: true) ?? amendTitleOrPerson(c.draft, answer, explicit: true);
    if (amended != null) {
      _propose(amended, heard: heard, ask: false);
    } else {
      // Not understood: the same card again, to edit by hand.
      _propose(c.draft, heard: heard, ask: false, message: CaptureMessage.correctionNotUnderstood);
    }
  }

  /// The confirmation card closed, saved or not. Either way the proposal is
  /// forgotten: a saved one must not be saved twice, and a cancelled one
  /// must never come back as a saveable card through a later "actually,
  /// make it 11" (docs/14 F1/F8).
  void proposalClosed({required bool saved}) {
    ref.read(conversationProvider.notifier).proposalDone();
  }

  /// Sends text (spoken or typed) for understanding.
  ///
  /// Order (docs/14 § Pipeline): prepare the transcript (original kept) →
  /// an answer to Bolo's question → a correction of the last proposal →
  /// phone actions and record questions recognised on the phone → records
  /// (on-device parser, or the AI when deployed) → English said to the
  /// Bangla recognizer → the conversational AI (when connected) → a web
  /// search for questions, or an honest "didn't understand".
  Future<void> submit(String text, {required RecordSource source}) async {
    final prepared = prepareTranscript(text, assistantName: ref.read(assistantNameProvider));
    final clean = prepared.original;
    if (clean.isEmpty) return;
    final understood = prepared.text;
    lastSource = source;
    final now = ref.read(clockProvider)();
    if (isNewConversation(understood) || isNewConversation(clean)) {
      startNewConversation();
      ref.read(conversationProvider.notifier).user(clean);
      _runTool(ToolCall(Tools.chat, const {'kind': 'new_conversation'}, lang: replyLanguage(clean), transcript: clean), clean);
      return;
    }
    ref.read(conversationProvider.notifier).user(clean);

    // Questions left open too long are dropped: this text is a new request.
    if ((state.pending != null && now.difference(state.pending!.askedAt) > questionExpiry) ||
        (state.recordQuestion != null && now.difference(state.recordQuestion!.askedAt) > questionExpiry) ||
        (state.correction != null && now.difference(state.correction!.askedAt) > questionExpiry)) {
      state = CaptureState(
        transcript: state.transcript,
        proposalSerial: state.proposalSerial,
        toolSerial: state.toolSerial,
        questionSerial: state.questionSerial,
      );
    }

    final pending = state.pending;
    if (pending != null) {
      if (isCancelWord(clean)) {
        _runTool(pending.call.withArg(cancelArg, true), clean);
        return;
      }
      // A different request while Bolo waits for a detail (G4): handled as
      // new, and Bolo says the old question was dropped. A free-text answer
      // ("কী লিখব?") only counts as new after "actually"/"wait"/"আসলে".
      final switched = _switchCue.firstMatch(understood);
      if (switched != null || !freeTextSlots.contains(pending.slot)) {
        final other = _newRequest(switched == null ? understood : understood.substring(switched.end), clean);
        final filledFirst = switched == null ? fillSlot(pending.call, pending.slot, understood, now) : null;
        // A name slot takes any text, so there a confident request wins.
        final unfilled = filledFirst == null || filledFirst.args[pending.slot] == null || const {'person', 'recipient'}.contains(pending.slot);
        if (other != null && other.id != pending.call.id && unfilled) {
          _runTool(other.withArg(droppedArg, true), clean);
          return;
        }
      }
      final filled = fillSlot(pending.call, pending.slot, understood, now);
      if (filled.args[pending.slot] == null) {
        // Didn't catch the detail: ask once more, then give up.
        if (pending.attempts >= 1) {
          _runTool(pending.call.withArg(cancelArg, true), clean);
        } else {
          _runTool(
            pending.call.withArg(retryArg, true),
            clean,
            pending: PendingQuestion(call: pending.call, slot: pending.slot, attempts: pending.attempts + 1, askedAt: now),
          );
        }
        return;
      }
      _runTool(filled, clean);
      return;
    }

    final question = state.recordQuestion;
    if (question != null) {
      _answerRecordQuestion(question, understood, clean);
      return;
    }

    final correction = state.correction;
    if (correction != null) {
      _answerCorrection(correction, understood, clean);
      return;
    }

    // "actually, make it 11" right after a reminder card.
    final last = ref.read(conversationProvider).correctable(now);
    if (last != null) {
      final amended = amendProposal(last, understood, now) ?? amendTitleOrPerson(last, understood);
      if (amended != null) {
        _propose(amended, heard: clean, ask: false);
        return;
      }
    }

    // "What about last month?" right after a records question (Phase 3).
    final frame = ref.read(conversationProvider).followUpFrame(now);
    if (frame != null) {
      final args = queryFollowUp(understood, frame, now);
      if (args != null) {
        _runTool(ToolCall(Tools.queryRecords, args, lang: replyLanguage(clean), transcript: clean), clean);
        return;
      }
    }

    final local = _route(understood, now, original: clean) ?? (prepared.englishReading == null ? null : _route(prepared.englishReading!, now));
    if (local != null) {
      _runTool(local, clean);
      return;
    }

    state = state.copyWith(phase: CapturePhase.thinking, transcript: clean, level: 0, message: CaptureMessage.none);
    final epoch = _ownerEpoch;
    try {
      final locale = ref.read(localeProvider).languageCode;
      var proposal = await ref.read(commandServiceProvider).parse(understood, source: source, locale: locale);
      // The account changed while this was being understood: drop it (F2).
      if (epoch != _ownerEpoch) return;
      if (proposal.intent == CommandIntent.unknown && prepared.englishReading != null) {
        // English heard by the Bangla recognizer: read it as English.
        final english = await OnDeviceCommandService(clock: ref.read(clockProvider)).parse(prepared.englishReading!, source: source, locale: locale);
        if (english.intent != CommandIntent.unknown) proposal = english;
      }
      if (proposal.intent == CommandIntent.unknown) {
        final (ai, failure) = await _askAi(clean, now);
        if (epoch != _ownerEpoch) return;
        if (ai != null) {
          _runTool(ai, clean);
          return;
        }
        // Not a record: a question goes to the web, chit-chat that slipped
        // through gets "didn't understand" — not an empty record card.
        final fallback = unknownFallback(understood, original: clean);
        if (failure != null) {
          // The AI was asked and couldn't answer: say why (G8). Only a
          // server error or timeout still offers a web search.
          final message = aiFailureMessage(failure);
          final retryOnWeb = (failure == AiFailure.server || failure == AiFailure.timeout) && fallback != null && fallback.id == Tools.webSearch;
          state = CaptureState(transcript: clean, message: message, proposalSerial: state.proposalSerial, toolSerial: state.toolSerial, questionSerial: state.questionSerial);
          if (retryOnWeb) {
            _runTool(fallback, clean);
            state = state.copyWith(message: message);
          }
          return;
        }
        if (fallback != null) {
          _runTool(fallback, clean);
          return;
        }
      }
      _propose(proposal, heard: clean, understood: understood);
    } on ParseException catch (e) {
      var message = switch (e.failure) {
        ParseFailure.offline => CaptureMessage.offlineSaved,
        ParseFailure.quotaExceeded => CaptureMessage.quotaExceeded,
        ParseFailure.notSignedIn => CaptureMessage.notSignedIn,
        ParseFailure.tooLong => CaptureMessage.tooLong,
        ParseFailure.server => CaptureMessage.serverError,
      };
      if (e.failure == ParseFailure.offline) {
        await ref.read(inboxStoreProvider).add(
              text: clean,
              createdAt: ref.read(clockProvider)(),
              fromVoice: source == RecordSource.voice,
            );
      } else if (e.failure == ParseFailure.server || e.failure == ParseFailure.quotaExceeded) {
        // Still let the user add it by hand: open an empty card with the text.
        state = CaptureState(
          transcript: clean,
          message: message,
          proposal: ParsedCommand(intent: CommandIntent.unknown, confidence: 0, title: clean, transcript: clean, source: source),
          proposalSerial: state.proposalSerial + 1,
          questionSerial: state.questionSerial,
        );
        return;
      }
      state = CaptureState(transcript: clean, message: message, proposalSerial: state.proposalSerial, questionSerial: state.questionSerial);
    }
  }

  /// A confident new request in [text] (a phone action or records
  /// question, not small talk or "didn't understand"), or null.
  ToolCall? _newRequest(String text, String original) {
    if (text.trim().isEmpty || isCancelWord(text)) return null;
    final call = _route(text.trim(), _now, original: original);
    if (call == null || call.id == Tools.chat || call.id == Tools.webSearch) return null;
    return call;
  }

  ToolCall? _route(String text, DateTime now, {String? original}) {
    var local = routeCommand(text, now);
    if (local == null) return null;
    // Text to type into another app is the user's own words: "পাঁচ মিনিটে"
    // stays as said, not the "5 মিনিটে" the number reader made of it
    // (found by held-out set 10).
    if (local.id == Tools.screenControl && local.str('action') == 'type' && original != null) {
      final said = typeTextRequest(original);
      if (said != null) local = local.withArg('text', said);
    }
    // "hello", "ok", "thanks" are said in Bangla conversation too: answer
    // short small talk in the app's language, not by the alphabet used.
    // Same for "good morning" (the briefing).
    if ((local.id == Tools.chat || local.id == Tools.briefing) && local.lang == 'en' && text.split(' ').length <= 3) {
      return ToolCall(local.id, local.args, lang: ref.read(localeProvider).languageCode, transcript: local.transcript);
    }
    return local;
  }

  /// The conversational AI, when one is connected (none in distributed
  /// builds). Reached only through [aiBoundaryProvider] (unlocked phone,
  /// fail-closed). Its answer is validated on the phone ([checkAiTurn]).
  /// Returns the call to run, or why the AI couldn't answer (G8); both
  /// null when no AI is available or its answer was rejected.
  Future<(ToolCall?, AiFailure?)> _askAi(String text, DateTime now) async {
    final ai = ref.read(aiBoundaryProvider);
    // A provider being present is not enough: this user must be entitled (F4).
    if (!ai.available || !ref.read(cloudAiEligibleProvider)) return (null, null);
    final lang = replyLanguage(text);
    try {
      final turn = await ai.respond(context: ref.read(conversationProvider).forAi(now, currentText: text), text: text, lang: lang).timeout(const Duration(seconds: 25));
      final checked = checkAiTurn(turn, lang: lang);
      if (checked == null) return (null, null);
      if (checked.proposal != null) {
        final p = checked.proposal!;
        return (ToolCall(p.id, p.args, lang: lang, transcript: text), null);
      }
      return (ToolCall(Tools.assistantReply, {'text': checked.reply, 'kind': checked.kind.name}, lang: lang, transcript: text), null);
    } on AiException catch (e) {
      debugPrint('Bolo AI unavailable: ${e.failure.name}');
      return (null, e.failure);
    } on TimeoutException {
      return (null, AiFailure.timeout);
    } catch (e) {
      // Never the text, only what kind of failure.
      debugPrint('Bolo AI unavailable: ${e.runtimeType}');
      return (null, AiFailure.server);
    }
  }

  void clearMessage() => state = state.copyWith(message: CaptureMessage.none);
}

final captureControllerProvider = NotifierProvider<CaptureController, CaptureState>(CaptureController.new);

/// Control flags the conversation adds to a [ToolCall] (never sent to Android;
/// the runner removes them before validation).
const cancelArg = '_cancel';
const retryArg = '_retry';

/// The user changed their mind while Bolo was asking: the runner says the
/// old question was dropped before answering the new request (G4).
const droppedArg = '_dropped';

/// Slots whose answer is the user's own free text: anything can be an
/// answer, so only "actually…"/"wait…" marks a new request.
const freeTextSlots = {'text', 'about', 'message', 'body', 'query', 'note', 'title', 'subject', 'label', 'topic', 'destination', 'expression', 'word', 'alias'};

final _switchCue = RegExp(r'^\s*(actually|wait|no wait|forget (it|that)|instead|আসলে|থাক,|না থাক,?|বরং|ওয়েট|aslee?|thak,|na thak,?|borong)[\s,]+', caseSensitive: false);

