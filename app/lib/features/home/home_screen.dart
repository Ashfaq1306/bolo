import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_aurora.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../core/bangla_digits.dart';
import '../../l10n/app_localizations.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_text.dart';
import '../shell/feature_widgets.dart';
import '../assistant/assistant_actions.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/conversation/conversation_context.dart';
import '../assistant/conversation/follow_up.dart';
import '../assistant/profile/user_profile.dart';
import '../explore/feature_search.dart';
import '../security/app_lock.dart';
import '../assistant/working.dart';
import '../assistant/tools/run_tool.dart';
import '../command/capture_controller.dart';
import '../command/confirmation_sheet.dart';
import '../command/on_device_parser.dart' show replyLanguage;
import '../command/parsed_command.dart';
import '../command/spoken_summary.dart';
import '../receipt/scan_flow.dart';
import '../summary/daily_summary.dart';
import '../voice/face_mood.dart';
import '../records/models.dart';
import '../voice/bolo_character.dart';
import '../voice/bolo_orb.dart';
import '../voice/voice_reply.dart';
import 'conversation_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.privacy = false});

  /// Shown over the lock screen after "Bolo!": only Bolo and what it
  /// hears; no totals, reminders or other personal data.
  final bool privacy;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Where the user's finger is (Bolo's eyes follow it).
  final _pointer = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _pointer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  final _scroll = ScrollController();
  final _lastTurn = GlobalKey();

  /// Bolo's size now wanted, and the last one it finished growing or
  /// shrinking to: the page moves only when they agree (see [_revealLastTurn]).
  double _targetSize = 0, _settledSize = 0;

  /// Brings a new reply into view: its end, or its beginning when it is
  /// longer than the screen. Never while Bolo is changing size (it is called
  /// again when that ends) and never while the microphone is on.
  void _revealLastTurn() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final turn = _lastTurn.currentContext;
      if (!mounted || turn == null || !_scroll.hasClients || _settledSize != _targetSize) return;
      if (ref.read(captureControllerProvider).phase == CapturePhase.listening) return;
      final long = (turn.size?.height ?? 0) > _scroll.position.viewportDimension;
      Scrollable.ensureVisible(
        turn,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Motion.medium,
        curve: Motion.curve,
        alignmentPolicy: long ? ScrollPositionAlignmentPolicy.explicit : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  /// Bolo says the proposal out loud (if voice replies are on). It is also
  /// Bolo's turn in the current conversation.
  /// [private]: the text repeats a record's details (kept out of AI context).
  void _speak(String text, {bool private = false}) {
    ref.read(conversationProvider.notifier).assistant(text, private: private);
    if (!ref.read(voiceRepliesProvider)) return;
    ref.read(voiceReplyProvider).speak(text, languageCode: ref.read(localeProvider).languageCode);
  }

  /// Shows a record proposal. Its details (title, amount, person, time) are
  /// neither spoken nor shown until the phone is verifiably unlocked; if the
  /// user doesn't unlock, the proposal is dropped (docs/14 F1/F1b).
  Future<void> _openProposal(ParsedCommand proposal, AppLocalizations l, String lang) async {
    final capture = ref.read(captureControllerProvider.notifier);
    final gate = await announceProposal(() => ensureOwner(ref.read), proposal, l, lang);
    if (!gate.unlocked) {
      capture.proposalClosed(saved: false);
      ref.read(faceMoodProvider.notifier).flash(FaceExpression.clarify);
      _speak(gate.speech); // generic: nothing about the record
      return;
    }
    if (!mounted) return;
    if (proposal.intent == CommandIntent.unknown) {
      ref.read(faceMoodProvider.notifier).flash(FaceExpression.clarify);
    }
    _speak(gate.speech, private: true);
    final result = await showProposalCard(context, ref, proposal, allowVoiceCorrection: true);
    // Closed in every case: a cancelled card is never revived later.
    capture.proposalClosed(saved: result.outcome == CardOutcome.saved);
    if (result.outcome == CardOutcome.correctByVoice && result.draft != null && mounted) {
      await _correctByVoice(result.draft!);
      return;
    }
    ref.read(wakeSessionProvider.notifier).touch(idle: const Duration(seconds: 4));
  }

  /// "Correct by voice" on the card: ask what to change, then listen for
  /// one sentence. The result is a new card (or the same one again).
  Future<void> _correctByVoice(ParsedCommand draft) async {
    final lang = draft.transcript.trim().isEmpty ? ref.read(localeProvider).languageCode : replyLanguage(draft.transcript);
    final capture = ref.read(captureControllerProvider.notifier);
    capture.startCorrection(draft, lang: lang);
    ref.read(wakeSessionProvider.notifier).touch();
    final prompt = FollowUpPhrases(lang).askCorrection;
    ref.read(conversationProvider.notifier).assistant(prompt);
    if (ref.read(voiceRepliesProvider) && await ref.read(voiceReplyProvider).speak(prompt, languageCode: lang) == VoiceOutcome.interrupted) return;
    if (!mounted) return;
    final c = ref.read(captureControllerProvider);
    if (c.correction != null && c.phase == CapturePhase.idle) await capture.toggleListening();
  }

  /// "When does it need to be done by?": say it, then listen for the answer.
  Future<void> _askRecordQuestion(RecordQuestion q) async {
    final say = FollowUpPhrases(q.lang);
    final text = '${q.attempts > 0 ? say.askAgain(q.slot) : ''}${say.ask(q.slot, person: q.draft.person)}';
    ref.read(wakeSessionProvider.notifier).touch();
    ref.read(conversationProvider.notifier).assistant(text);
    if (ref.read(voiceRepliesProvider) && await ref.read(voiceReplyProvider).speak(text, languageCode: q.lang) == VoiceOutcome.interrupted) return;
    if (!mounted) return;
    final c = ref.read(captureControllerProvider);
    if (c.recordQuestion != null && c.phase == CapturePhase.idle && ref.read(captureControllerProvider.notifier).spoken) {
      await ref.read(captureControllerProvider.notifier).toggleListening();
    }
  }

  static const _speechFailures = {
    CaptureMessage.micUnavailable,
    CaptureMessage.heardNothing,
    CaptureMessage.micBusy,
    CaptureMessage.speechLanguageUnavailable,
    CaptureMessage.speechNetwork,
    CaptureMessage.speechServiceError,
    CaptureMessage.notRecognized,
  };

  String _message(AppLocalizations l, CaptureMessage m) => switch (m) {
        CaptureMessage.none => '',
        CaptureMessage.micUnavailable => l.micUnavailable,
        CaptureMessage.heardNothing => l.heardNothing,
        CaptureMessage.micPermission => l.micPermission,
        CaptureMessage.micBusy => l.micBusy,
        CaptureMessage.micStopped => l.micStopped,
        CaptureMessage.speechLanguageUnavailable => l.speechLanguageUnavailable,
        CaptureMessage.speechNetwork => l.speechNetwork,
        CaptureMessage.speechServiceError => l.speechServiceError,
        CaptureMessage.notRecognized => l.notRecognized,
        CaptureMessage.offlineSaved => l.offlineSaved,
        CaptureMessage.quotaExceeded => l.quotaExceeded,
        CaptureMessage.serverError => l.serverError,
        CaptureMessage.tooLong => l.tooLong,
        CaptureMessage.notSignedIn => l.notSignedIn,
        CaptureMessage.correctionNotUnderstood => l.correctionNotUnderstood,
        CaptureMessage.aiOffline => l.chatAiOffline,
        CaptureMessage.aiQuota => l.chatAiQuota,
        CaptureMessage.aiNotEntitled => l.chatAiNotEntitled,
        CaptureMessage.aiServer => l.chatAiServer,
        CaptureMessage.aiTimeout => l.chatAiTimeout,
        CaptureMessage.aiLocked => l.chatAiLocked,
      };

  /// How Bolo looks after a message: asking for more when it didn't catch or
  /// understand something, apologetic for real failures, unchanged after
  /// "saved offline" (that isn't a failure).
  static FaceExpression? _moodFor(CaptureMessage m) => switch (m) {
        CaptureMessage.none || CaptureMessage.offlineSaved => null,
        CaptureMessage.aiLocked => FaceExpression.clarify,
        CaptureMessage.heardNothing || CaptureMessage.notRecognized || CaptureMessage.correctionNotUnderstood || CaptureMessage.tooLong =>
          FaceExpression.clarify,
        _ => FaceExpression.error,
      };

  /// [initial]: what the recognizer heard, so the user can correct it.
  Future<void> _typeCommand(BuildContext context, {String initial = ''}) async {
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _TypeCommandSheet(initial: initial),
    );
    if (text != null && text.trim().isNotEmpty) {
      await ref.read(captureControllerProvider.notifier).submit(text, source: RecordSource.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final capture = ref.watch(captureControllerProvider);
    final now = ref.watch(clockProvider)();
    final mood = ref.watch(faceMoodProvider);
    final name = assistantDisplayName(ref.watch(assistantNameProvider), lang);

    ref.listen(conversationProvider, (prev, next) {
      if (next.turns.isNotEmpty && !identical(prev?.turns.lastOrNull, next.turns.last)) _revealLastTurn();
    });

    // Open the confirmation card once per new proposal, and say it out loud.
    ref.listen(captureControllerProvider, (prev, next) {
      // A phone action recognised on the phone (or an answer to Bolo's question).
      if (next.toolCall != null && next.toolSerial != prev?.toolSerial) {
        runTool(context, ref, next.toolCall!);
        return;
      }
      // Bolo needs one more detail of a record before showing the card.
      if (next.recordQuestion != null && next.questionSerial != prev?.questionSerial) {
        _askRecordQuestion(next.recordQuestion!);
        return;
      }
      if (next.proposal != null && next.proposalSerial != prev?.proposalSerial) {
        final proposal = next.proposal!;
        if (proposal.intent == CommandIntent.querySummary) {
          return; // the summary is right here on this screen
        }
        ref.read(wakeSessionProvider.notifier).touch();
        if (proposal.intent.isAction) {
          // Call / play / open: do it (the call sheet confirms first).
          runAssistantAction(context, ref, proposal);
          return;
        }
        _openProposal(proposal, l, lang);
      } else if (next.message != CaptureMessage.none && next.message != prev?.message) {
        final face = _moodFor(next.message);
        if (face != null) ref.read(faceMoodProvider.notifier).flash(face);
      }
    });

    // Carrying out a request. Not while a question is open over this page:
    // then Bolo waits for the user.
    final working = ref.watch(workingProvider) && (ModalRoute.of(context)?.isCurrent ?? true);
    final micOpen = capture.micOpen || capture.transcript.isNotEmpty;
    final greeting = switch (DhakaTime.greetingKey(now)) {
      'morning' => l.greetingMorning,
      'afternoon' => l.greetingAfternoon,
      'evening' => l.greetingEvening,
      _ => l.greetingNight,
    };
    final recordQuestion = capture.recordQuestion;
    final correction = capture.correction;
    final question = pendingQuestionText(capture) ??
        (recordQuestion == null ? null : FollowUpPhrases(recordQuestion.lang).ask(recordQuestion.slot, person: recordQuestion.draft.person)) ??
        (correction == null ? null : FollowUpPhrases(correction.lang).askCorrection);
    // What Bolo's face shows. A short emotion (success, clarify, error) wins,
    // then speaking, then what the microphone is doing; an open question
    // from Bolo shows as "asking".
    FaceExpression face(bool speaking) =>
        // What Bolo is doing comes before how it feels: a "done!" face must
        // never hide that the microphone is on.
        speaking
            ? FaceExpression.speaking
            : switch (capture.phase) {
                CapturePhase.listening => micOpen ? FaceExpression.listening : FaceExpression.idle,
                CapturePhase.thinking => FaceExpression.thinking,
                CapturePhase.idle when working => FaceExpression.thinking,
                CapturePhase.idle => mood ?? (question != null ? FaceExpression.clarify : FaceExpression.idle),
              };
    final status = switch (capture.phase) {
      CapturePhase.listening when !micOpen => l.micStarting,
      CapturePhase.listening when question != null && capture.transcript.isEmpty => question,
      CapturePhase.idle when working => l.thinking,
      CapturePhase.idle when question != null => question,
      CapturePhase.listening => capture.transcript.isEmpty ? l.listening : capture.transcript,
      CapturePhase.thinking => l.thinking,
      CapturePhase.idle => capture.message != CaptureMessage.none ? _message(l, capture.message) : l.tapToSpeak(name),
    };
    final idle = capture.phase == CapturePhase.idle;
    final listening = capture.phase == CapturePhase.listening;
    // Bolo's place on the screen (docs/32 § 32.9): large on its own, larger
    // while it listens (everything else steps back), and small once there is a
    // conversation to read. Thinking changes nothing: a typed sentence thinks
    // for a moment only, and the page must not jump.
    final talking = ref.watch(conversationProvider).recent(now).isNotEmpty;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final compact = talking && !listening;
    final roomy = MediaQuery.sizeOf(context).height > 700 && MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    final boloSize = listening ? math.min(width * 0.74, 300.0) : compact ? math.min(width * 0.27, 108.0) : math.min(width * 0.58, 240.0);
    _targetSize = boloSize;
    void toggleMic() {
      ref.read(voiceReplyProvider).stop(); // tapping interrupts Bolo's speech
      ref.read(captureControllerProvider.notifier).toggleListening();
    }

    // What Bolo says about itself: its state, or the words it is hearing.
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        if (listening && micOpen)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: MicLivePill(l.micLive, key: const ValueKey('micLive')),
          ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 0 : Space.xxl),
          child: Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                status,
                key: ValueKey(status),
                textAlign: compact ? TextAlign.start : TextAlign.center,
                // The user's own words, as they are heard, are large.
                style: listening && capture.transcript.isNotEmpty ? theme.textTheme.headlineSmall : theme.textTheme.titleMedium,
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.sm),
        // While listening the language can't be changed: say which one it is
        // and how to finish, instead of a greyed-out button.
        if (listening && !micOpen)
          const SizedBox.shrink() // nothing to say yet: it isn't listening
        else if (listening)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xxl),
            child: Text(
              l.listeningHint(speechLanguageName(ref.watch(speechLocaleProvider))),
              key: const ValueKey('listeningHint'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          )
        else
          SpeechLanguageChip(enabled: idle),
      ],
    );

    // Track the finger anywhere on the screen so Bolo can look at it.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _pointer.value = e.position,
      onPointerMove: (e) => _pointer.value = e.position,
      onPointerUp: (_) => _pointer.value = null,
      onPointerCancel: (_) => _pointer.value = null,
      child: Stack(children: [
        Positioned.fill(child: BoloAurora(horizon: listening && micOpen)),
        SafeArea(
          child: Column(children: [
            Expanded(
              child: CustomScrollView(controller: _scroll, slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Space.screen, Space.lg, Space.lg, 0),
                    child: _HomeHeader(
                      greeting: greeting,
                      now: now,
                      // Large text: the headline is left out so Bolo stays in
                      // view. So is it once a conversation has started.
                      headline: !listening && !talking && MediaQuery.textScalerOf(context).scale(1) <= 1.3,
                      privacy: widget.privacy,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(children: [
                    // Listening: the headline is gone, so Bolo keeps its place
                    // instead of jumping to the top.
                    SizedBox(height: listening && roomy ? Space.xxxl * 2 : Space.md),
                    // Alone: Bolo in the middle, words below. In a conversation:
                    // small, words beside it, and the page belongs to the reply.
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: compact ? Space.lg : 0),
                      child: Flex(
                        direction: compact ? Axis.horizontal : Axis.vertical,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder<bool>(
                            valueListenable: ref.watch(voiceReplyProvider).speaking,
                            // Bolo: the icon's face and ribbon on glass; the robot
                            // head stays in the tab bar and chat.
                            builder: (context, speaking, _) => TweenAnimationBuilder<double>(
                              // Bolo grows into place once when the app opens.
                              tween: Tween(begin: boloSize * 0.8, end: boloSize),
                              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Motion.slow,
                              curve: Motion.curve,
                              onEnd: () {
                                _settledSize = boloSize;
                                _revealLastTurn();
                              },
                              builder: (context, size, _) => BoloOrb(
                                key: const ValueKey('boloOrb'),
                                expression: face(speaking),
                                level: capture.level,
                                semanticLabel: l.orbLabel,
                                size: size,
                                onTap: toggleMic,
                              ),
                            ),
                          ),
                          SizedBox(width: compact ? Space.md : 0, height: compact ? 0 : Space.sm),
                          if (compact) Expanded(child: words) else words,
                        ],
                      ),
                    ),
                    // The reply is on screen but could not be heard: say so.
                    ValueListenableBuilder<VoiceProblem?>(
                      valueListenable: ref.watch(voiceReplyProvider).problem,
                      builder: (context, problem, _) => problem == null || listening
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
                              child: InfoBanner(
                                key: const ValueKey('voiceProblem'),
                                icon: Icons.volume_off_rounded,
                                text: problem == VoiceProblem.noVoice ? l.voiceUnavailable : l.voiceFailed,
                              ),
                            ),
                    ),
                    // After a speech error: retry or type.
                    if (!widget.privacy && idle && _speechFailures.contains(capture.message))
                      Padding(
                        padding: const EdgeInsets.only(top: Space.sm),
                        child: Wrap(alignment: WrapAlignment.center, spacing: Space.sm, runSpacing: Space.sm, children: [
                          FilledButton.tonalIcon(
                            key: const ValueKey('retryVoice'),
                            onPressed: () => ref.read(captureControllerProvider.notifier).toggleListening(),
                            icon: const Icon(Icons.mic_rounded),
                            label: Text(l.tryAgain),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _typeCommand(context),
                            icon: const Icon(Icons.keyboard_rounded),
                            label: Text(l.typeInstead),
                          ),
                        ]),
                      ),
                    // The conversation so far: what was heard (with a pencil to
                    // correct it) and Bolo's answers, readable after they're spoken.
                    ConversationView(
                      privacy: widget.privacy,
                      lastTurnKey: _lastTurn,
                      editable: idle && capture.pending == null && capture.recordQuestion == null && capture.correction == null,
                      onEdit: (text) => _typeCommand(context, initial: text),
                    ),
                    if (!widget.privacy && !listening && !talking) const HomeShortcuts(),
                    if (!widget.privacy && idle && !talking) SuggestedPrompts(onPick: (text) => _typeCommand(context, initial: text)),
                  ]),
                ),
                if (!widget.privacy && !listening) ...[
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
                    sliver: SliverToBoxAdapter(child: TodaySummaryView()),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
                      child: Center(
                        child: TextButton.icon(
                          key: const ValueKey('homeExploreLink'),
                          onPressed: () => ref.read(shellTabProvider.notifier).select(ShellTab.explore),
                          icon: const Icon(Icons.explore_rounded),
                          label: Text(l.homeExploreLink),
                        ),
                      ),
                    ),
                  ),
                ] else if (widget.privacy)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(Space.xxl),
                      child: InfoBanner(icon: Icons.lock_rounded, text: l.lockedHint),
                    ),
                  ),
              ]),
            ),
            // Always within thumb reach: type, scan, or talk.
            if (!widget.privacy)
              _Composer(
                hint: l.homeComposerHint(name),
                enabled: idle,
                listening: listening,
                onType: () => _typeCommand(context),
                onScan: () => scanReceiptFlow(context, ref),
                onMic: toggleMic,
              ),
          ]),
        ),
      ]),
    );
  }
}

/// The top of Home: greeting, search and language, then the headline and
/// Bolo's one-line briefing about the user's real day (nothing planned: no
/// line). On the lock screen only the greeting and the language.
class _HomeHeader extends ConsumerWidget {
  const _HomeHeader({required this.greeting, required this.now, required this.headline, required this.privacy});
  final String greeting;
  final DateTime now;
  final bool headline;
  final bool privacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final name = privacy ? null : ref.watch(userProfileProvider).name;
    final hello = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(name == null ? greeting : '$greeting, $name', style: theme.textTheme.titleMedium),
      Text(DhakaTime.formatDate(now, lang), style: theme.textTheme.bodySmall),
    ]);
    // The app (UI) language. Same provider as Settings → App language.
    // (Until v1.2.1 this button silently changed the speech recognizer
    // instead, so the UI never switched.)
    final controls = Row(mainAxisSize: MainAxisSize.min, children: [
      if (!privacy) ...[
        IconButton.outlined(
          key: const ValueKey('homeSearch'),
          tooltip: l.searchHint,
          onPressed: () => FeatureSearchScreen.show(context),
          icon: const Icon(Icons.search_rounded),
        ),
        const SizedBox(width: Space.xs),
      ],
      const AppLanguageToggle(),
    ]);
    // Narrow phone or large text: the controls go below.
    final narrow = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 340;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (narrow) ...[
        hello,
        const SizedBox(height: Space.sm),
        FittedBox(fit: BoxFit.scaleDown, child: controls),
      ] else
        Row(children: [Expanded(child: hello), controls]),
      if (headline) ...[
        const SizedBox(height: Space.lg),
        Text(l.homeHeadline, key: const ValueKey('homeHeadline'), style: theme.textTheme.displaySmall?.copyWith(height: 1.15)),
        if (!privacy)
          if (_briefing(l, lang, ref.watch(dailySummaryProvider)) case final line?)
            Padding(
              padding: const EdgeInsets.only(top: Space.xs + 2),
              // It is about the day, so it opens the day.
              child: Semantics(
                button: true,
                child: InkWell(
                  key: const ValueKey('homeBriefingOpen'),
                  borderRadius: BorderRadius.circular(Radii.md),
                  onTap: () => openFeature(context, ref, featureById(FeatureId.dailyPlanner)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(children: [
                      Expanded(child: Text(line, key: const ValueKey('homeBriefing'), style: theme.textTheme.bodyMedium?.copyWith(color: muted))),
                      Icon(Icons.chevron_right_rounded, size: 20, color: muted),
                    ]),
                  ),
                ),
              ),
            ),
      ],
    ]);
  }

  String? _briefing(AppLocalizations l, String lang, DailySummary s) {
    final count = s.remindersToday.length + s.tasksDueOrOverdue.length;
    if (count == 0) return null;
    final planned = count == 1 ? l.homeBriefingOne : l.homeBriefingMany(localDigits('$count', lang));
    final ahead = s.remindersToday.where((r) => r.remindAt.isAfter(now)).toList()..sort((a, b) => a.remindAt.compareTo(b.remindAt));
    if (ahead.isEmpty) return planned;
    return '$planned ${l.homeBriefingNext(ahead.first.title, DhakaTime.formatTime(ahead.first.remindAt, lang))}';
  }
}

/// Four labelled ways in, right under Bolo. The last one is everything.
class HomeShortcuts extends ConsumerWidget {
  const HomeShortcuts({super.key});

  static const features = [FeatureId.dailyPlanner, FeatureId.notes, FeatureId.budgets];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    final colors = [palette.accent, palette.spark, palette.sky];
    final items = [
      for (final (i, id) in features.indexed)
        _Shortcut(key: ValueKey('shortcut-${id.name}'), icon: featureById(id).icon, label: featureName(l, id), color: colors[i], onTap: () => openFeature(context, ref, featureById(id))),
      _Shortcut(
        key: const ValueKey('shortcut-all'),
        icon: Icons.apps_rounded,
        label: l.homeAllFunctions,
        color: palette.live,
        onTap: () => ref.read(shellTabProvider.notifier).select(ShellTab.explore),
      ),
    ];
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 4;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.lg, Space.md, 0),
      child: Column(children: [
        for (var i = 0; i < items.length; i += columns)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final s in items.sublist(i, i + columns)) Expanded(child: s)]),
      ]),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({super.key, required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.sm),
            child: Column(children: [
              IconBadge(icon, color: color, size: 52),
              const SizedBox(height: Space.sm),
              Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium),
            ]),
          ),
        ),
      );
}

/// The bar at the bottom of Home: a field that opens the type box, the
/// receipt scanner, and the microphone.
class _Composer extends StatelessWidget {
  const _Composer({required this.hint, required this.enabled, required this.listening, required this.onType, required this.onScan, required this.onMic});
  final String hint;
  final bool enabled;
  final bool listening;
  final VoidCallback onType;
  final VoidCallback onScan;
  final VoidCallback onMic;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final field = dark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.md),
      child: Row(children: [
        Expanded(
          child: Material(
            color: field,
            shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const ValueKey('homeTypeField'),
              onTap: enabled ? onType : null,
              child: Semantics(
                button: true,
                label: l.typeInstead,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(Space.lg, Space.sm, Space.xs, Space.sm),
                    child: Row(children: [
                      Icon(Icons.keyboard_rounded, size: 20, color: scheme.onSurfaceVariant),
                      const SizedBox(width: Space.sm + 2),
                      Expanded(
                        child: ExcludeSemantics(
                          child: Text(hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('homeScan'),
                        tooltip: l.scanReceipt,
                        onPressed: enabled ? onScan : null,
                        icon: const Icon(Icons.document_scanner_outlined),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: Space.sm),
        // The main action: Bolo's voice button in the brand gradient, with a
        // soft glow; the "live" colour while the microphone is on.
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: listening ? null : BoloGradients.voice,
            color: listening ? context.palette.live : null,
            boxShadow: [
              BoxShadow(
                color: (listening ? context.palette.live : BoloColors.violet).withValues(alpha: dark ? 0.45 : 0.3),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox.square(
            dimension: 58,
            child: IconButton(
              key: const ValueKey('homeMic'),
              tooltip: listening ? l.micStop : l.micStart,
              color: Colors.white,
              onPressed: onMic,
              icon: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded, size: 28),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Before a record card: unlock (fail closed), then what Bolo may say.
/// Locked or unknown → only the generic "please unlock" sentence, never the
/// record's title, amount, person or time (docs/14 F1).
Future<({bool unlocked, String speech})> announceProposal(Future<bool> Function() ensureOpen, ParsedCommand p, AppLocalizations l, String lang) async {
  if (!await ensureOpen()) return (unlocked: false, speech: l.needUnlock);
  return (unlocked: true, speech: spokenSummary(p, l, lang));
}

/// Bangla ⇄ English for the whole interface. Writes [localeProvider], the
/// one app-wide language state that Settings uses too, so both controls
/// always agree and the choice survives restarts.
class AppLanguageToggle extends ConsumerWidget {
  const AppLanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final code = ref.watch(localeProvider).languageCode;
    return Semantics(
      label: l.language,
      child: Tooltip(
        message: l.language,
        child: SegmentedButton<String>(
          key: const ValueKey('appLanguageToggle'),
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: const [
            // Language names stay in their own script (not translated).
            ButtonSegment(value: 'bn', label: Text('বাংলা')),
            ButtonSegment(value: 'en', label: Text('EN')),
          ],
          selected: {code},
          onSelectionChanged: (s) => ref.read(localeProvider.notifier).set(s.first),
        ),
      ),
    );
  }
}

/// The speaking language's own name (never translated).
String speechLanguageName(String localeId) => localeId == 'en-US' ? 'English' : 'বাংলা';

/// Which language the microphone listens for. Separate from the app
/// language: the English interface with Bangla speech is fine, and the
/// other way round. Labelled with a mic so it isn't mistaken for the UI
/// language again.
class SpeechLanguageChip extends ConsumerWidget {
  const SpeechLanguageChip({super.key, this.enabled = true});
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final id = ref.watch(speechLocaleProvider);
    final name = speechLanguageName(id);
    return ActionChip(
      key: const ValueKey('speechLanguageChip'),
      avatar: const Icon(Icons.mic_rounded, size: 18),
      label: Text(l.speechLanguageChip(name)),
      tooltip: l.speechLanguageChipHint,
      onPressed: enabled ? () => ref.read(speechLocaleProvider.notifier).toggle() : null,
    );
  }
}

/// Bottom sheet for typing a command. It owns its TextEditingController so the
/// controller is disposed only after the sheet's closing animation finishes
/// (disposing it earlier crashes: the TextField is still on screen).
class _TypeCommandSheet extends StatefulWidget {
  const _TypeCommandSheet({this.initial = ''});
  final String initial;
  @override
  State<_TypeCommandSheet> createState() => _TypeCommandSheetState();
}

class _TypeCommandSheetState extends State<_TypeCommandSheet> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 500,
            minLines: 1,
            maxLines: 4,
            // The keyboard's action key sends (instead of adding a new line).
            textInputAction: TextInputAction.send,
            decoration: InputDecoration(hintText: l.inputHint),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: l.send,
          onPressed: () => Navigator.pop(context, _controller.text),
          icon: const Icon(Icons.send_rounded),
        ),
      ]),
    );
  }
}

/// "Try asking" on Home: things Bolo really understands today. Tapping one
/// opens the type box with it filled in; nothing runs until the user sends
/// it, and it then goes through the normal pipeline (and confirmation).
class SuggestedPrompts extends StatelessWidget {
  const SuggestedPrompts({super.key, required this.onPick});
  final ValueChanged<String> onPick;

  /// In the app language. Each one is checked against the real parser and
  /// router in test/assistant_shell_test.dart.
  static List<String> of(AppLocalizations l) =>
      [l.homeSuggestToday, l.homeSuggestSpent, l.homeSuggestExpense, l.homeSuggestRemind];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Column(children: [
        Text(l.homeTryAsking, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: Space.sm),
        SingleChildScrollView(
          key: const ValueKey('suggestedPrompts'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Row(children: [
            for (final p in of(l))
              Padding(
                padding: const EdgeInsets.only(right: Space.sm),
                child: ActionChip(
                  avatar: Icon(Icons.auto_awesome_outlined, size: 16, color: context.palette.accent),
                  label: Text(p),
                  onPressed: () => onPick(p),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

/// Today on Home (computed on-device, docs/03 § F9): what is planned first,
/// then one quiet line about spending that opens Finance. What the user is
/// owed and owes lives in Finance, not on the first screen.
class TodaySummaryView extends ConsumerWidget {
  const TodaySummaryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final s = ref.watch(dailySummaryProvider);
    final theme = Theme.of(context);
    final palette = context.palette;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    Widget time(Reminder r) => Text(DhakaTime.formatTime(r.remindAt, lang),
        style: theme.textTheme.labelLarge?.copyWith(color: palette.spark, fontFeatures: BoloTheme.numberFeatures));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(l.todayTitle, padding: const EdgeInsets.fromLTRB(Space.xs, Space.lg, 0, Space.sm)),
      if (s.remindersToday.isEmpty && s.tasksDueOrOverdue.isEmpty)
        BoloCard(
          child: Row(children: [
            IconBadge(Icons.event_available_rounded, color: palette.accent),
            const SizedBox(width: Space.md),
            Expanded(
              child: Text(
                s.isEmpty ? l.nothingToday(assistantDisplayName(ref.watch(assistantNameProvider), lang)) : l.nothingPlannedToday,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ]),
        )
      else
        BoloCard(
          padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.xs),
          child: Column(children: [
            for (final r in s.remindersToday)
              ListTile(
                leading: IconBadge(Icons.alarm_rounded, color: palette.spark),
                title: Text(r.title),
                // Large text: the time goes below, or it would fill the row.
                subtitle: large ? time(r) : null,
                trailing: large ? null : time(r),
              ),
            if (s.remindersToday.isNotEmpty && s.tasksDueOrOverdue.isNotEmpty) const Divider(height: 1, indent: 64),
            for (final t in s.tasksDueOrOverdue)
              CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                value: false,
                title: Text(t.title),
                subtitle: Text(DhakaTime.formatDate(t.dueAt!, lang)),
                onChanged: (_) => ref.read(recordsRepositoryProvider).setTaskDone(t.id, true),
              ),
          ]),
        ),
      const SizedBox(height: Space.md),
      BoloCard(
        key: const ValueKey('homeSpending'),
        onTap: () => ref.read(shellTabProvider.notifier).select(ShellTab.finance),
        child: Row(children: [
          IconBadge(Icons.account_balance_wallet_outlined, color: palette.sky),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.homeSpentTitle, style: theme.textTheme.titleSmall),
              Text(
                l.homeSpentLine(Money.format(s.spentTodayPoisha, languageCode: lang), Money.format(s.spentMonthPoisha, languageCode: lang)),
                style: muted?.copyWith(fontFeatures: BoloTheme.numberFeatures),
              ),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
        ]),
      ),
    ]);
  }
}
