import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets/depth_card.dart';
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
import '../voice/orb_face.dart';
import '../records/models.dart';
import '../voice/voice_orb.dart';
import 'conversation_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.privacy = false});

  /// Shown over the lock screen after "Bolo!": only the robot and what it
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
      ref.read(faceMoodProvider.notifier).flash(FaceExpression.confused);
      _speak(gate.speech); // generic: nothing about the record
      return;
    }
    if (!mounted) return;
    if (proposal.intent == CommandIntent.unknown) {
      ref.read(faceMoodProvider.notifier).flash(FaceExpression.confused);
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
          ref.read(faceMoodProvider.notifier).flash(FaceExpression.happy);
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
        ref.read(faceMoodProvider.notifier).flash(FaceExpression.confused);
      }
    });

    final greeting = switch (DhakaTime.greetingKey(now)) {
      'morning' => l.greetingMorning,
      'afternoon' => l.greetingAfternoon,
      'evening' => l.greetingEvening,
      _ => l.greetingNight,
    };
    final phaseFace = switch (capture.phase) {
      CapturePhase.idle => FaceExpression.idle,
      CapturePhase.listening => FaceExpression.listening,
      CapturePhase.thinking => FaceExpression.thinking,
    };
    final recordQuestion = capture.recordQuestion;
    final correction = capture.correction;
    final question = pendingQuestionText(capture) ??
        (recordQuestion == null ? null : FollowUpPhrases(recordQuestion.lang).ask(recordQuestion.slot, person: recordQuestion.draft.person)) ??
        (correction == null ? null : FollowUpPhrases(correction.lang).askCorrection);
    final status = switch (capture.phase) {
      CapturePhase.listening when question != null && capture.transcript.isEmpty => question,
      CapturePhase.idle when question != null => question,
      CapturePhase.listening => capture.transcript.isEmpty ? l.listening : capture.transcript,
      CapturePhase.thinking => l.thinking,
      CapturePhase.idle => capture.message != CaptureMessage.none ? _message(l, capture.message) : l.tapToSpeak(name),
    };
    // Track the finger anywhere on the screen so Bolo can look at it.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _pointer.value = e.position,
      onPointerMove: (e) => _pointer.value = e.position,
      onPointerUp: (_) => _pointer.value = null,
      onPointerCancel: (_) => _pointer.value = null,
      child: Stack(children: [
      const Positioned.fill(child: _StarField()),
      SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(greeting, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(DhakaTime.formatDate(now, lang), style: Theme.of(context).textTheme.bodyMedium),
                  ]),
                ),
                // The app (UI) language. Same provider as Settings → App
                // language. (Until v1.2.1 this button silently changed the
                // speech recognizer instead, so the UI never switched.)
                const AppLanguageToggle(),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(children: [
              const SizedBox(height: 8),
              ValueListenableBuilder<bool>(
                valueListenable: ref.watch(voiceReplyProvider).speaking,
                builder: (context, speaking, _) => VoiceOrb(
                // Priority: a short emotion (happy/confused) > speaking > state.
                expression: mood ?? (speaking ? FaceExpression.speaking : phaseFace),
                pointer: _pointer,
                level: capture.level,
                semanticLabel: l.orbLabel,
                size: math.min(MediaQuery.sizeOf(context).width * 0.72, 300),
                onTap: () {
                  ref.read(voiceReplyProvider).stop(); // tapping interrupts Bolo's speech
                  ref.read(captureControllerProvider.notifier).toggleListening();
                },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      status,
                      key: ValueKey(status),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
              if (!widget.privacy && capture.phase == CapturePhase.idle) ...[
                // After a speech error: retry or type. After a voice
                // command: what Bolo heard, with a way to correct it.
                if (_speechFailures.contains(capture.message))
                  Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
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
                  ])
              ],
              // The conversation so far: what was heard (with a pencil to
              // correct it) and Bolo's answers, readable after they're spoken.
              ConversationView(
                privacy: widget.privacy,
                editable: capture.phase == CapturePhase.idle && capture.pending == null && capture.recordQuestion == null && capture.correction == null,
                onEdit: (text) => _typeCommand(context, initial: text),
              ),
              const SizedBox(height: 8),
              SpeechLanguageChip(enabled: capture.phase == CapturePhase.idle),
              const SizedBox(height: 4),
              if (!widget.privacy) Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                TextButton.icon(
                  onPressed: capture.phase == CapturePhase.idle ? () => _typeCommand(context) : null,
                  icon: const Icon(Icons.keyboard_rounded),
                  label: Text(l.typeInstead),
                ),
                TextButton.icon(
                  onPressed: capture.phase == CapturePhase.idle ? () => scanReceiptFlow(context, ref) : null,
                  icon: const Icon(Icons.document_scanner_rounded),
                  label: Text(l.scanReceipt),
                ),
              ]),
              if (!widget.privacy && capture.phase == CapturePhase.idle)
                SuggestedPrompts(onPick: (text) => _typeCommand(context, initial: text)),
              const SizedBox(height: 8),
            ]),
          ),
          if (!widget.privacy) ...[
            const SliverPadding(padding: EdgeInsets.fromLTRB(16, 0, 16, 0), sliver: SliverToBoxAdapter(child: TodaySummaryView())),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                padding: const EdgeInsets.all(24),
                child: Text(l.lockedHint, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
        ]),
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
      padding: const EdgeInsets.only(top: 8),
      child: Column(children: [
        Text(l.homeTryAsking, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        SingleChildScrollView(
          key: const ValueKey('suggestedPrompts'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            for (final p in of(l))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(label: Text(p), onPressed: () => onPick(p)),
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

    Widget stat(String label, int poisha, Color color, IconData icon) => Expanded(
          child: DepthCard(
            accent: color,
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Flexible(child: Text(label, style: theme.textTheme.labelLarge, overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(Money.format(poisha, languageCode: lang),
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        stat(l.spentToday, s.spentTodayPoisha, BoloColors.violet, Icons.today_rounded),
        const SizedBox(width: 12),
        stat(l.spentMonth, s.spentMonthPoisha, BoloColors.teal, Icons.calendar_month_rounded),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        stat(l.toReceive, s.toReceivePoisha, BoloColors.receive, Icons.call_received_rounded),
        const SizedBox(width: 12),
        stat(l.toPay, s.toPayPoisha, BoloColors.pay, Icons.call_made_rounded),
      ]),
      const SizedBox(height: 12),
      if (s.remindersToday.isEmpty && s.tasksDueOrOverdue.isEmpty)
        DepthCard(
          child: Text(
            s.isEmpty ? l.nothingToday(assistantDisplayName(ref.watch(assistantNameProvider), lang)) : l.nothingPlannedToday,
            textAlign: TextAlign.center,
          ),
        )
      else ...[
        if (s.remindersToday.isNotEmpty)
          DepthCard(
            accent: BoloColors.amber,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.remindersToday, style: theme.textTheme.titleMedium),
              for (final r in s.remindersToday)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.alarm_rounded),
                  title: Text(r.title),
                  trailing: Text(DhakaTime.formatTime(r.remindAt, lang)),
                ),
            ]),
          ),
        const SizedBox(height: 12),
        if (s.tasksDueOrOverdue.isNotEmpty)
          DepthCard(
            accent: BoloColors.pink,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.dueTasks, style: theme.textTheme.titleMedium),
              for (final t in s.tasksDueOrOverdue)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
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

/// Slowly drifting stars give the home screen depth (parallax layers).
class _StarField extends StatefulWidget {
  const _StarField();
  @override
  State<_StarField> createState() => _StarFieldState();
}

class _StarFieldState extends State<_StarField> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return const SizedBox.shrink();
    return RepaintBoundary(child: CustomPaint(painter: _StarPainter(_c)));
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.t) : super(repaint: t);
  final Animation<double> t;
  static final _stars = List.generate(70, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble(), r.nextDouble()); // x, y, depth
  });

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader = RadialGradient(colors: [BoloColors.violet.withValues(alpha: 0.22), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(size.width / 2, size.height * 0.22), radius: size.width * 0.9));
    canvas.drawRect(Offset.zero & size, glow);
    final p = Paint();
    for (final (x, y, depth) in _stars) {
      // Nearer stars (higher depth) move faster: a parallax effect.
      final dy = (y + t.value * (0.02 + depth * 0.08)) % 1.0;
      p.color = Colors.white.withValues(alpha: 0.15 + depth * 0.45);
      canvas.drawCircle(Offset(x * size.width, dy * size.height), 0.6 + depth * 1.4, p);
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => false;
}
