import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/tools/assistant_router.dart';
import '../assistant/tools/tool_catalog.dart';
import '../assistant/tools/tool_types.dart';
import '../records/models.dart';
import '../voice/speech_service.dart';
import 'command_service.dart';
import 'parsed_command.dart';

enum CapturePhase { idle, listening, thinking }

enum CaptureMessage {
  none,
  micUnavailable,
  micPermission,
  micBusy,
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
}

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
  const PendingQuestion({required this.call, required this.slot, this.attempts = 0});
  final ToolCall call;
  final String slot;
  final int attempts;
}

class CaptureState {
  const CaptureState({
    this.phase = CapturePhase.idle,
    this.transcript = '',
    this.level = 0,
    this.message = CaptureMessage.none,
    this.proposal,
    this.proposalSerial = 0,
    this.toolCall,
    this.toolSerial = 0,
    this.pending,
    this.followUp = false,
  });

  final CapturePhase phase;
  final String transcript;
  final double level;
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

  CaptureState copyWith({CapturePhase? phase, String? transcript, double? level, CaptureMessage? message, ParsedCommand? proposal, int? proposalSerial}) =>
      CaptureState(
        phase: phase ?? this.phase,
        transcript: transcript ?? this.transcript,
        level: level ?? this.level,
        message: message ?? this.message,
        proposal: proposal ?? this.proposal,
        proposalSerial: proposalSerial ?? this.proposalSerial,
        toolCall: toolCall,
        toolSerial: toolSerial,
        pending: pending,
        followUp: followUp,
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

  /// Starts (or stops) listening. [followUp]: Bolo just answered and listens
  /// for a next instruction; silence then ends the conversation quietly.
  Future<void> toggleListening({bool followUp = false}) async {
    if (state.phase == CapturePhase.listening) {
      await _speech.stop();
      return;
    }
    if (state.phase == CapturePhase.thinking) return;

    if (!await _speech.init()) {
      state = state.copyWith(message: messageForSpeechFailure(_speech.initFailure ?? SpeechFailure.recognizerUnavailable));
      return;
    }
    _handledFinal = false;
    _sub ??= _speech.states.listen(_onSpeech);
    state = CaptureState(
      phase: CapturePhase.listening,
      pending: state.pending,
      followUp: followUp,
      proposalSerial: state.proposalSerial,
      toolSerial: state.toolSerial,
    );
    await _releaseWakeMic();
    if (state.phase != CapturePhase.listening) return; // cancelled meanwhile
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
    if ((s.error != null || s.failure != null) && s.text.isEmpty) {
      _handledFinal = true;
      final quiet = state.followUp && (s.failure == SpeechFailure.noSpeech || s.failure == null);
      state = _idle(message: quiet ? CaptureMessage.none : messageForSpeechFailure(s.failure));
      if (quiet) _conversationEnded();
      return;
    }
    state = state.copyWith(transcript: s.text, level: s.level);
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
      );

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
      pending: PendingQuestion(call: call, slot: slot, attempts: attempts),
    );
  }

  /// Drops a pending question (the user cancelled or walked away).
  void clearPending() {
    if (state.pending == null) return;
    state = CaptureState(transcript: state.transcript, proposalSerial: state.proposalSerial, toolSerial: state.toolSerial);
  }

  void _runTool(ToolCall call, String transcript, {PendingQuestion? pending}) {
    state = CaptureState(
      transcript: transcript,
      proposalSerial: state.proposalSerial,
      toolCall: call,
      toolSerial: state.toolSerial + 1,
      pending: pending,
    );
  }

  /// Sends text (spoken or typed) for understanding.
  ///
  /// Routing (BOLO_ARCHITECTURE.md § Brain): an answer to Bolo's question →
  /// phone actions recognised on the phone (instant, offline) → everything
  /// else goes to the AI, with the on-device record parser as the fallback.
  Future<void> submit(String text, {required RecordSource source}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    lastSource = source;
    final pending = state.pending;
    if (pending != null) {
      if (isCancelWord(clean)) {
        _runTool(pending.call.withArg(cancelArg, true), clean);
        return;
      }
      final filled = fillSlot(pending.call, pending.slot, clean, ref.read(clockProvider)());
      if (filled.args[pending.slot] == null) {
        // Didn't catch the detail: ask once more, then give up.
        if (pending.attempts >= 1) {
          _runTool(pending.call.withArg(cancelArg, true), clean);
        } else {
          _runTool(
            pending.call.withArg(retryArg, true),
            clean,
            pending: PendingQuestion(call: pending.call, slot: pending.slot, attempts: pending.attempts + 1),
          );
        }
        return;
      }
      _runTool(filled, clean);
      return;
    }
    var local = routeCommand(clean, ref.read(clockProvider)());
    if (local != null) {
      // "hello", "ok", "thanks" are said in Bangla conversation too: answer
      // short small talk in the app's language, not by the alphabet used.
      if (local.id == Tools.chat && local.lang == 'en' && clean.split(' ').length <= 3) {
        local = ToolCall(local.id, local.args, lang: ref.read(localeProvider).languageCode, transcript: local.transcript);
      }
      _runTool(local, clean);
      return;
    }
    state = state.copyWith(phase: CapturePhase.thinking, transcript: clean, level: 0, message: CaptureMessage.none);
    try {
      final locale = ref.read(localeProvider).languageCode;
      final proposal = await ref.read(commandServiceProvider).parse(clean, source: source, locale: locale);
      if (proposal.intent == CommandIntent.unknown) {
        // Not a record: a question goes to the web, chit-chat that slipped
        // through gets "didn't understand" — not an empty record card.
        final fallback = unknownFallback(clean);
        if (fallback != null) {
          _runTool(fallback, clean);
          return;
        }
      }
      state = CaptureState(transcript: clean, proposal: proposal, proposalSerial: state.proposalSerial + 1);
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
        );
        return;
      }
      state = CaptureState(transcript: clean, message: message, proposalSerial: state.proposalSerial);
    }
  }

  void clearMessage() => state = state.copyWith(message: CaptureMessage.none);
}

final captureControllerProvider = NotifierProvider<CaptureController, CaptureState>(CaptureController.new);

/// Control flags the conversation adds to a [ToolCall] (never sent to Android;
/// the runner removes them before validation).
const cancelArg = '_cancel';
const retryArg = '_retry';

