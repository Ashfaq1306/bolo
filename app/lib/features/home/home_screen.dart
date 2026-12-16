import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/bolo_card.dart';
import '../../core/widgets/bolo_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../shell/feature_registry.dart';
import '../shell/feature_widgets.dart';
import '../assistant/assistant_actions.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/conversation/conversation_context.dart';
import '../assistant/conversation/follow_up.dart';
import '../assistant/device_bridge.dart';
import '../assistant/unlock_gate.dart';
import '../assistant/tools/run_tool.dart';
import '../command/capture_controller.dart';
import '../command/confirmation_sheet.dart';
import '../command/on_device_parser.dart' show replyLanguage;
import '../command/parsed_command.dart';
import '../command/spoken_summary.dart';
import '../receipt/scan_flow.dart';
import '../voice/face_mood.dart';
import '../records/models.dart';
import '../voice/bolo_character.dart';
import '../voice/bolo_orb.dart';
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
    super.dispose();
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
    final gate = await announceProposal(ref.read(deviceBridgeProvider), proposal, l, lang);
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
    if (ref.read(voiceRepliesProvider)) await ref.read(voiceReplyProvider).speak(prompt, languageCode: lang);
    if (!mounted) return;
    final c = ref.read(captureControllerProvider);
    if (c.correction != null && c.phase == CapturePhase.idle) await capture.toggleListening();
  }

  /// "When does it need to be done by?": say it, then listen for the answer.
  Future<void> _askRecordQuestion(RecordQuestion q) async {
    final say = FollowUpPhrases(q.lang);
    final text = '${q.attempts > 0 ? say.askAgain : ''}${say.ask(q.slot, person: q.draft.person)}';
    ref.read(wakeSessionProvider.notifier).touch();
    ref.read(conversationProvider.notifier).assistant(text);
    if (ref.read(voiceRepliesProvider)) await ref.read(voiceReplyProvider).speak(text, languageCode: q.lang);
    if (!mounted) return;
    final c = ref.read(captureControllerProvider);
    if (c.recordQuestion != null && c.phase == CapturePhase.idle) {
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
        mood ??
        (speaking
            ? FaceExpression.speaking
            : switch (capture.phase) {
                CapturePhase.listening => FaceExpression.listening,
                CapturePhase.thinking => FaceExpression.thinking,
                CapturePhase.idle => question != null ? FaceExpression.clarify : FaceExpression.idle,
              });
    final status = switch (capture.phase) {
      CapturePhase.listening when question != null && capture.transcript.isEmpty => question,
      CapturePhase.idle when question != null => question,
      CapturePhase.listening => capture.transcript.isEmpty ? l.listening : capture.transcript,
      CapturePhase.thinking => l.thinking,
      CapturePhase.idle => capture.message != CaptureMessage.none ? _message(l, capture.message) : l.tapToSpeak(name),
    };
    final idle = capture.phase == CapturePhase.idle;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    void toggleMic() {
      ref.read(voiceReplyProvider).stop(); // tapping interrupts Bolo's speech
      ref.read(captureControllerProvider.notifier).toggleListening();
    }

    // Track the finger anywhere on the screen so Bolo can look at it.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _pointer.value = e.position,
      onPointerMove: (e) => _pointer.value = e.position,
      onPointerUp: (_) => _pointer.value = null,
      onPointerCancel: (_) => _pointer.value = null,
      child: Stack(children: [
        const Positioned.fill(child: _NightSky()),
        SafeArea(
          child: Column(children: [
            Expanded(
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(Space.screen, Space.lg, Space.lg, 0),
                    child: Builder(builder: (context) {
                      final heading = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('$greeting · ${DhakaTime.formatDate(now, lang)}',
                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        // Large text: the headline is left out so Bolo stays in view.
                        if (MediaQuery.textScalerOf(context).scale(1) <= 1.3) ...[
                          const SizedBox(height: Space.xxs),
                          Text(l.homeHeadline,
                              key: const ValueKey('homeHeadline'),
                              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.15)),
                        ],
                      ]);
                      // The app (UI) language. Same provider as Settings → App
                      // language. (Until v1.2.1 this button silently changed the
                      // speech recognizer instead, so the UI never switched.)
                      // Narrow phone with large text: the toggle goes below.
                      final narrow = width / MediaQuery.textScalerOf(context).scale(1) < 300;
                      return narrow
                          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              heading,
                              const SizedBox(height: Space.sm),
                              const AppLanguageToggle(),
                            ])
                          : Row(children: [Expanded(child: heading), const AppLanguageToggle()]);
                    }),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(children: [
                    const SizedBox(height: Space.md),
                    ValueListenableBuilder<bool>(
                      valueListenable: ref.watch(voiceReplyProvider).speaking,
                      // v1.9: Bolo's voice is the glass orb; the robot stays
                      // its face in the tab bar and chat.
                      builder: (context, speaking, _) => BoloOrb(
                        key: const ValueKey('boloOrb'),
                        expression: face(speaking),
                        level: capture.level,
                        semanticLabel: l.orbLabel,
                        size: math.min(width * 0.62, 260),
                        onTap: toggleMic,
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xxl),
                      child: Semantics(
                        liveRegion: true,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Text(
                            status,
                            key: ValueKey(status),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                    SpeechLanguageChip(enabled: idle),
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
                      editable: idle && capture.pending == null && capture.recordQuestion == null && capture.correction == null,
                      onEdit: (text) => _typeCommand(context, initial: text),
                    ),
                    if (!widget.privacy && idle) SuggestedPrompts(onPick: (text) => _typeCommand(context, initial: text)),
                  ]),
                ),
                if (!widget.privacy) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, 0),
                    sliver: SliverToBoxAdapter(
                      child: Text(l.yourActivity, key: const ValueKey('yourActivity'), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ),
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
                ] else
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
                listening: capture.phase == CapturePhase.listening,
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
Future<({bool unlocked, String speech})> announceProposal(DeviceBridge device, ParsedCommand p, AppLocalizations l, String lang) async {
  if (!await ensureUnlocked(device)) return (unlocked: false, speech: l.needUnlock);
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
    final name = id == 'en-US' ? 'English' : 'বাংলা';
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

/// The Today summary cards (computed on-device, docs/03 § F9).
class TodaySummaryView extends ConsumerWidget {
  const TodaySummaryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final s = ref.watch(dailySummaryProvider);
    final theme = Theme.of(context);

    final palette = context.palette;

    Widget stat(String label, int poisha, Color color, IconData icon) =>
        Expanded(child: StatTile(label: label, value: Money.format(poisha, languageCode: lang), icon: icon, color: color));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(l.todayTitle, icon: Icons.wb_sunny_outlined, color: palette.spark, padding: const EdgeInsets.fromLTRB(0, Space.lg, 0, Space.md)),
      Row(children: [
        stat(l.spentToday, s.spentTodayPoisha, palette.sky, Icons.today_rounded),
        const SizedBox(width: Space.md),
        stat(l.spentMonth, s.spentMonthPoisha, palette.accent, Icons.calendar_month_rounded),
      ]),
      const SizedBox(height: Space.md),
      Row(children: [
        stat(l.toReceive, s.toReceivePoisha, palette.receive, Icons.call_received_rounded),
        const SizedBox(width: Space.md),
        stat(l.toPay, s.toPayPoisha, palette.pay, Icons.call_made_rounded),
      ]),
      const SizedBox(height: Space.md),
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
      else ...[
        if (s.remindersToday.isNotEmpty)
          BoloCard(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionHeader(l.remindersToday, icon: Icons.alarm_rounded, color: palette.spark, padding: const EdgeInsets.only(bottom: Space.xs)),
              for (final r in s.remindersToday)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.title),
                  trailing: Text(DhakaTime.formatTime(r.remindAt, lang),
                      style: theme.textTheme.labelLarge?.copyWith(color: palette.spark, fontFeatures: BoloTheme.numberFeatures)),
                ),
            ]),
          ),
        if (s.remindersToday.isNotEmpty && s.tasksDueOrOverdue.isNotEmpty) const SizedBox(height: Space.md),
        if (s.tasksDueOrOverdue.isNotEmpty)
          BoloCard(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionHeader(l.dueTasks, icon: Icons.task_alt_rounded, color: palette.accent, padding: const EdgeInsets.only(bottom: Space.xs)),
              for (final t in s.tasksDueOrOverdue)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: false,
                  title: Text(t.title),
                  subtitle: Text(DhakaTime.formatDate(t.dueAt!, lang)),
                  onChanged: (_) => ref.read(recordsRepositoryProvider).setTaskDone(t.id, true),
                ),
            ]),
          ),
      ],
    ]);
  }
}

/// Bolo's aura behind Home (v1.8): a soft violet light where Bolo sits, a
/// faint magenta lift at the lower left (the icon's ribbon) and, in the dark
/// theme only, a few fine stars. Painted once (no animation), so it costs
/// nothing while the screen is idle.
class _NightSky extends StatelessWidget {
  const _NightSky();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final stars = palette.stars.a == 0 ? null : palette.stars;
    return IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _SkyPainter(palette.heroGlow, stars))));
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.glow, this.stars);
  final Color glow;
  final Color? stars;
  static final _points = List.generate(18, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble() * 0.45, r.nextDouble()); // x, y (upper part), brightness
  });

  @override
  void paint(Canvas canvas, Size size) {
    final dark = stars != null;
    // Violet aura behind Bolo.
    final aura = Rect.fromCircle(center: Offset(size.width / 2, size.height * 0.22), radius: size.width * 0.8);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = RadialGradient(colors: [glow.withValues(alpha: dark ? 0.24 : 0.3), glow.withValues(alpha: 0)]).createShader(aura),
    );
    // The ribbon's magenta, low and faint.
    final lift = Rect.fromCircle(center: Offset(size.width * 0.05, size.height * 0.62), radius: size.width * 0.7);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(colors: [
          BoloColors.magenta.withValues(alpha: dark ? 0.07 : 0.06),
          BoloColors.magenta.withValues(alpha: 0),
        ]).createShader(lift),
    );
    final c = stars;
    if (c == null) return;
    final p = Paint();
    for (final (x, y, b) in _points) {
      p.color = c.withValues(alpha: 0.08 + b * 0.26);
      canvas.drawCircle(Offset(x * size.width, y * size.height), 0.5 + b * 0.8, p);
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.glow != glow || old.stars != stars;
}
