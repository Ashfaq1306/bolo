import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money.dart';
import '../../../core/providers.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../command/capture_controller.dart';
import '../../records/models.dart';
import '../../voice/speech_service.dart';
import '../../voice/face_mood.dart';
import '../../voice/bolo_character.dart';
import '../assistant_actions.dart';
import '../assistant_settings.dart';
import '../conversation/conversation_context.dart';
import '../../voice/voice_reply.dart';
import '../working.dart';
import '../conversation/conversational_ai.dart';
import '../memory/contact_aliases.dart';
import '../../security/app_lock.dart';
import 'email_draft.dart';
import 'phone_tools.dart';
import 'tool_catalog.dart';
import 'tool_executor.dart';
import 'tool_phrases.dart';
import 'tool_providers.dart';
import 'tool_types.dart';
import '../../notes/note_review_sheet.dart';
import '../../notes/notes_screen.dart';
import '../../money/budgets_screen.dart';
import '../../money/savings_screen.dart';
import '../../phone/money_sms_screen.dart';
import '../../phone/phone_access_screen.dart';
import '../../phone/find_phone_screen.dart';
import '../../backup/backup_screen.dart';
import '../../money/spending_insights_screen.dart';
import '../routines/routines_screen.dart';
import 'assistant_router.dart';

/// Runs one step of a phone action conversation (BOLO_ARCHITECTURE.md § Flow):
/// validate → ask for a missing detail (and listen) → unlock if needed →
/// execute (with confirmation where the tool requires it) → say the real
/// result → listen for a follow-up when the user is talking by voice.
Future<void> runTool(BuildContext context, WidgetRef ref, ToolCall proposed) async {
  final capture = ref.read(captureControllerProvider.notifier);
  final session = ref.read(wakeSessionProvider.notifier);
  final mood = ref.read(faceMoodProvider.notifier);
  final lang = proposed.lang;
  final say = ToolPhrases(lang);
  // Answers about the user's records stay out of any future AI context (F15).
  // So do calls, SMS, notifications, calendar, location and screen text (v1.4):
  // never shown over the lock screen, never AI context.
  // Routines may include the briefing, and several actions may include a records question (v1.5).
  final fromRecords = proposed.id == Tools.queryRecords ||
      proposed.id == Tools.briefing ||
      proposed.id == Tools.routine ||
      proposed.id == Tools.sequence ||
      privatePhoneTools.contains(proposed.id);

  // The reply becomes Bolo's turn in the conversation, which the home
  // screen shows as a chat bubble (it used to be a 5-second snackbar that
  // was gone before it could be read). [inLang]: a Wikipedia answer only
  // found in English is spoken in English.
  final fromAi = proposed.id == Tools.assistantReply;
  // False: the user (or a newer reply) stopped it, and what comes next is
  // theirs: this older request must not open or close the microphone.
  Future<bool> speak(String text, {String? inLang}) async {
    ref.read(conversationProvider.notifier).assistant(text, private: fromRecords, fromAi: fromAi);
    final voice = inLang ?? lang;
    // A long AI answer is shown in full and spoken in short (docs/20 G7).
    final spoken = fromAi ? spokenPart(text) : text;
    // The screen shows "৳1,450.50"; the voice says "1,450 taka 50 poisha".
    if (!ref.read(voiceRepliesProvider)) return true;
    final outcome = await ref.read(voiceReplyProvider).speak(Money.speakable(spoken, languageCode: voice), languageCode: voice);
    return outcome != VoiceOutcome.interrupted;
  }

  session.touch();
  if (proposed.args[cancelArg] == true) {
    capture.clearPending();
    mood.flash(FaceExpression.idle);
    await speak(say.cancelled);
    await session.end();
    return;
  }
  final retry = proposed.args[retryArg] == true;
  // The user changed their mind while Bolo was asking (G4): say so first.
  if (proposed.args[droppedArg] == true) {
    ref.read(conversationProvider.notifier).assistant(say.questionDropped);
  }
  final args = {...proposed.args}
    ..remove(cancelArg)
    ..remove(retryArg)
    ..remove(droppedArg);

  ToolCall call;
  try {
    call = toolRegistry.validate(ToolCall(proposed.id, args, lang: lang, transcript: proposed.transcript));
  } on ToolValidationError {
    mood.flash(FaceExpression.clarify);
    await speak(toolRegistry[proposed.id]?.risk == RiskLevel.sensitive ? say.sensitive : say.notUnderstood);
    await session.end();
    return;
  }

  final executor = ref.read(toolExecutorProvider);
  call = await executor.autofill(call);
  final missing = toolRegistry.missingArg(call);
  if (missing != null) {
    capture.ask(call, missing, attempts: retry ? 1 : 0);
    if (!await speak('${retry ? say.askAgain : ''}${say.ask(call.id, missing)}')) return;
    // Answer by voice right away. After a typed request the question waits on
    // the screen for a typed answer.
    if (capture.spoken && context.mounted && ref.read(captureControllerProvider).pending != null) {
      await capture.toggleListening();
    }
    return;
  }

  final spec = toolRegistry[call.id]!;
  // Several actions at once: unlock first if any of them needs it.
  final stepsNeedUnlock = call.id == Tools.sequence &&
      (sequenceSteps(call.transcript, ref.read(clockProvider)())?.any((s) => toolRegistry[s.id]?.needsUnlock == true) ?? false);
  if (spec.needsUnlock || stepsNeedUnlock) {
    // Ask the user to unlock if needed (fails closed). The executor checks
    // again before acting.
    if (!await ensureOwner(ref.read)) {
      mood.flash(FaceExpression.clarify);
      await speak(say.needUnlock);
      return;
    }
  }
  if (!context.mounted) return;

  final result = await ref.read(workingProvider.notifier).during(() => executor.run(call, FlutterToolUi(context, ref, spoken: capture.spoken)));
  mood.flash(switch (result.status) {
    ToolStatus.done || ToolStatus.handedOff => FaceExpression.success,
    ToolStatus.cancelled => FaceExpression.idle,
    _ => FaceExpression.error,
  });
  if (!await speak(result.message, inLang: result.lang)) return;

  // Keep talking by voice while Bolo is still on screen.
  // (Not after handing off to WhatsApp, Maps…: Bolo is no longer on screen.)
  final stayed = switch (result.status) {
    ToolStatus.done || ToolStatus.unsupported || ToolStatus.failed => true,
    _ => false,
  };
  // "bye", "ok", "thanks": the user is done talking.
  final goodbye = call.id == Tools.chat && const {'bye', 'ok', 'thanks'}.contains(call.str('kind'));
  // Bounded (docs/14 F10): at most FollowUpBudget.maxAutoTurns re-listens in
  // a row, and none after two "didn't understand" answers in a row.
  final unclear = call.id == Tools.chat && call.str('kind') == 'unclear';
  if (context.mounted &&
      stayed &&
      !goodbye &&
      capture.spoken &&
      ref.read(voiceRepliesProvider) &&
      capture.allowFollowUp(unclear: unclear)) {
    await capture.toggleListening(followUp: true);
  } else {
    await session.end();
  }
}

/// Text shown under Bolo while Bolo waits for an answer.
String? pendingQuestionText(CaptureState s) {
  final p = s.pending;
  return p == null ? null : ToolPhrases(p.call.lang).ask(p.call.id, p.slot);
}

class FlutterToolUi implements ToolUi {
  FlutterToolUi(this.context, this.ref, {this.spoken = false});
  final BuildContext context;
  final WidgetRef ref;

  /// The request was spoken, so its questions may be answered by voice too.
  final bool spoken;

  @override
  Future<bool> confirm(String question, {required String lang}) async {
    if (!context.mounted) return false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => VoiceConfirmSheet(question: question, lang: lang, listen: spoken),
    );
    return ok ?? false;
  }

  @override
  Future<CallResult> placeCall(String person) async {
    if (!context.mounted) return CallResult.cancelled;
    final r = await showModalBottomSheet<CallResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => CallSheet(person: person, listen: spoken),
    );
    return r ?? CallResult.cancelled;
  }

  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async {
    final aliases = ref.read(contactAliasStoreProvider);
    final p = person.trim();
    // 1. What the user taught Bolo ("Mom" = this contact).
    if (!choose) {
      final known = aliases.find(p);
      if (known != null && (kind == ContactKind.phone ? known.phone != null : known.email != null)) return known;
    }
    // 2. A number or address said directly.
    if (kind == ContactKind.phone && RegExp(r'^\+?[\d\s-]{6,}$').hasMatch(p)) return ContactChoice(name: p, phone: p);
    if (kind == ContactKind.email && RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(p)) return ContactChoice(name: p, email: p);
    // 3. The phone's contacts.
    final found = await _search(p, kind);
    if (!choose && found != null && found.length == 1) return found.single;
    if (!context.mounted) return null;
    final picked = await showModalBottomSheet<(ContactChoice, bool)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => ContactPickerSheet(person: p, kind: kind, candidates: found, rememberByDefault: choose),
    );
    if (picked == null) return null;
    final (choice, remember) = picked;
    if (remember && p.isNotEmpty) {
      await aliases.remember(p, choice);
      ref.read(contactAliasesProvider.notifier).refresh();
    }
    return choice;
  }

  /// Null when Bolo may not read contacts.
  Future<List<ContactChoice>?> _search(String person, ContactKind kind) async {
    if (person.isEmpty) return const [];
    final status = await FlutterContacts.permissions.request(PermissionType.read);
    if (status != PermissionStatus.granted && status != PermissionStatus.limited) return null;
    final out = <ContactChoice>[];
    final seen = <String>{};
    for (final term in searchTermsFor(person)) {
      final contacts = await FlutterContacts.getAll(
        properties: {kind == ContactKind.phone ? ContactProperty.phone : ContactProperty.email},
        filter: ContactFilter.name(term),
        limit: 15,
      );
      for (final c in contacts) {
        final name = c.displayName ?? term;
        if (kind == ContactKind.phone) {
          for (final ph in c.phones) {
            final key = ph.number.replaceAll(RegExp(r'[^\d+]'), '');
            if (key.isNotEmpty && seen.add(key)) out.add(ContactChoice(name: name, phone: ph.number));
          }
        } else {
          for (final e in c.emails) {
            if (e.address.isNotEmpty && seen.add(e.address)) out.add(ContactChoice(name: name, email: e.address));
          }
        }
      }
      if (out.isNotEmpty) break;
    }
    return out;
  }

  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async {
    if (!context.mounted) return null;
    return showModalBottomSheet<EmailDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => EmailDraftSheet(draft: draft),
    );
  }

  @override
  Future<String?> reviewNote(String text, {required String lang}) async {
    if (!context.mounted) return null;
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => NoteReviewSheet(text: text),
    );
  }

  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async {
    if (!context.mounted) return false;
    final Widget? screen = switch (page) {
      'budgets' => BudgetsScreen(
          initialCategory: switch (args['category']) {
            final String c when c != 'all' => ExpenseCategory.fromWire(c),
            _ => null,
          },
          initialAmountTaka: args['amount'] as int?,
          openEditor: args['category'] != null || args['amount'] != null,
        ),
      'savings' => const SavingsScreen(),
      'phone_access' => const PhoneAccessScreen(),
      'money_sms' => const MoneySmsScreen(),
      // v1.5
      'find_phone' => const FindPhoneScreen(),
      'backup' => BackupScreen(action: args['action'] as String?),
      'routines' => const RoutinesScreen(),
      'insights' => const SpendingInsightsScreen(),
      _ => null,
    };
    if (screen == null) return false;
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)));
    return true;
  }

  @override
  Future<bool> openNotes() async {
    if (!context.mounted) return false;
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotesScreen())));
    return true;
  }
}

/// What a spoken answer means: yes, no, or null when it is neither. Whole
/// words only: "হাসান" isn't "হা".
@visibleForTesting
bool? yesNo(String said) {
  final text = said.toLowerCase();
  const end = r'(?![ঀ-৿])', start = r'(?<![ঀ-৿])';
  if (RegExp(r'(^|[^a-z])(na|no|nah|nope|thak|cancel|stop|dont|don.t|wait)([^a-z]|$)|না|থাক|বাদ|' '$start(নো|দাঁড়াও)$end').hasMatch(text)) return false;
  if (RegExp(r'(^|[^a-z])(ha|haa|hya|hyan|han|yes|yeah|yep|ok|okay|sure|koro|pathao|send|dao|thik ache|thikache)([^a-z]|$)|'
          '$start(হ্যাঁ|হ্যা|হা|হাঁ|জি|জ্বি|করো|পাঠাও|পাঠিয়ে|দাও|ঠিক আছে|ইয়েস|ওকে|সেন্ড)$end')
      .hasMatch(text)) {
    return true;
  }
  return null;
}

/// Listens up to 7 s for "yes"/"no" in Bangla, Banglish or English.
/// True/false, or null when nothing clear was heard.
Future<bool?> listenYesNo(WidgetRef ref) async {
  final device = ref.read(deviceBridgeProvider);
  // Never ask for the microphone just to hear "yes": someone who typed can tap.
  if (!await device.hasPermission('microphone')) return null;
  final speech = ref.read(speechServiceProvider);
  if (!await speech.init()) return null;
  if (await device.wakeMicInUse()) await device.wakePause();
  if (!await mayOpenMic(ref.read)) return null;
  final done = Completer<bool?>();
  void finish(bool? v) {
    if (!done.isCompleted) done.complete(v);
  }

  // "Yes" may be the first word of "ok… no, wait": it counts when nothing
  // follows for a moment. "No" counts at once.
  Timer? settled;
  final sub = speech.states.listen((s) {
    final answer = yesNo(s.text);
    settled?.cancel();
    if (answer == false) {
      finish(false);
    } else if (answer == true) {
      if (s.isFinal) {
        finish(true);
      } else {
        settled = Timer(const Duration(milliseconds: 600), () => finish(true));
      }
    } else if (!s.listening && s.isFinal) {
      finish(null);
    }
  });
  final timer = Timer(const Duration(seconds: 7), () => finish(null));
  await speech.start(localeId: ref.read(speechLocaleProvider));
  final r = await done.future;
  timer.cancel();
  settled?.cancel();
  await sub.cancel();
  await speech.cancel();
  return r;
}

/// A question without the phone number on its last line, for reading aloud.
@visibleForTesting
String withoutNumberLine(String question) => question.replaceFirst(RegExp(r'\n[+\d০-৯][\d০-৯\s()-]*$'), '');

/// "…পাঠাব। ঠিক আছে?" with Yes/No buttons; accepts a spoken answer too when
/// [listen] is set.
class VoiceConfirmSheet extends ConsumerStatefulWidget {
  const VoiceConfirmSheet({super.key, required this.question, required this.lang, this.listen = false});
  final String question;
  final String lang;

  /// Open the microphone for the answer: only after a spoken request.
  final bool listen;
  @override
  ConsumerState<VoiceConfirmSheet> createState() => _VoiceConfirmSheetState();
}

class _VoiceConfirmSheetState extends ConsumerState<VoiceConfirmSheet> {
  bool _listening = false;
  bool _closed = false;

  // Read once: `ref` may not be used in dispose() (Riverpod 3 throws there,
  // which made closing this sheet raise an error).
  late final SpeechService _speech = ref.read(speechServiceProvider);

  @override
  void initState() {
    super.initState();
    _speech; // resolve while mounted
    _askByVoice();
  }

  @override
  void dispose() {
    _closed = true;
    _speech.cancel();
    super.dispose();
  }

  Future<void> _askByVoice() async {
    if (!ref.read(voiceRepliesProvider)) return;
    await ref.read(voiceReplyProvider).speak(withoutNumberLine(widget.question), languageCode: widget.lang);
    if (_closed || !widget.listen) return;
    setState(() => _listening = true);
    final answer = await listenYesNo(ref);
    if (_closed || !mounted) return;
    setState(() => _listening = false);
    if (answer != null) _close(answer);
  }

  void _close(bool value) {
    if (_closed) return;
    _closed = true;
    ref.read(voiceReplyProvider).stop();
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Scrolls: long questions (the web-search consent) with large fonts on
    // small phones must not overflow.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.question, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (_listening)
          Row(children: [
            Icon(Icons.mic_rounded, color: context.palette.live, size: 18),
            const SizedBox(width: 6),
            Text(l.sayYesOrNo, style: Theme.of(context).textTheme.bodyMedium),
          ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => _close(false), child: Text(l.no))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton(onPressed: () => _close(true), child: Text(l.yes))),
        ]),
      ]),
    );
  }
}

/// "Which contact?": candidates, the phone's contact picker, or typing it in.
/// Returns the choice and whether to remember it for this word.
class ContactPickerSheet extends StatefulWidget {
  const ContactPickerSheet({
    super.key,
    required this.person,
    required this.kind,
    required this.candidates,
    this.rememberByDefault = false,
  });
  final String person;
  final ContactKind kind;

  /// Null = no permission to read contacts.
  final List<ContactChoice>? candidates;
  final bool rememberByDefault;

  @override
  State<ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<ContactPickerSheet> {
  late bool _remember = widget.rememberByDefault;
  final _typed = TextEditingController();
  List<ContactChoice>? _picked;

  bool get _phone => widget.kind == ContactKind.phone;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _done(ContactChoice c) => Navigator.pop(context, (c, _remember && !_isLiteral(widget.person)));

  /// "rahim" -> "Rahim" for a name the user typed a number for.
  String get _name {
    final p = widget.person;
    return RegExp(r'^[a-z]').hasMatch(p) ? p[0].toUpperCase() + p.substring(1) : p;
  }

  bool _isLiteral(String s) => RegExp(r'^\+?[\d\s-]{6,}$|@').hasMatch(s);

  Future<void> _fromPhone() async {
    final c = await FlutterContacts.native.showPicker(properties: {_phone ? ContactProperty.phone : ContactProperty.email});
    if (c == null || !mounted) return;
    final name = c.displayName ?? widget.person;
    final list = _phone
        ? [for (final p in c.phones) ContactChoice(name: name, phone: p.number)]
        : [for (final e in c.emails) ContactChoice(name: name, email: e.address)];
    if (list.length == 1) return _done(list.single);
    setState(() => _picked = list);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = _picked ?? widget.candidates ?? const <ContactChoice>[];
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.contactWhich, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          if (widget.candidates == null && _picked == null)
            Text(l.contactsPermissionNeeded)
          else if (list.isEmpty)
            Text(l.contactNoMatch(widget.person)),
          for (final c in list.take(8))
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
                title: Text(c.name),
                subtitle: Text(c.phone ?? c.email ?? ''),
                onTap: () => _done(c),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: _fromPhone, icon: const Icon(Icons.contacts_rounded), label: Text(l.pickContact)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _typed,
                keyboardType: _phone ? TextInputType.phone : TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: _phone ? l.callTypeNumber : l.typeEmail,
                  prefixIcon: Icon(_phone ? Icons.dialpad_rounded : Icons.alternate_email_rounded),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: () {
                final v = _typed.text.trim();
                if (_phone && RegExp(r'^\+?[\d\s-]{3,}$').hasMatch(v)) _done(ContactChoice(name: _name, phone: v));
                if (!_phone && v.contains('@')) _done(ContactChoice(name: _name, email: v));
              },
              icon: const Icon(Icons.check_rounded),
            ),
          ]),
          if (!_phone) ...[
            const SizedBox(height: 4),
            TextButton(onPressed: () => _done(ContactChoice(name: _name)), child: Text(l.skipEmailAddress)),
          ],
          if (widget.person.isNotEmpty && !_isLiteral(widget.person))
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _remember,
              onChanged: (v) => setState(() => _remember = v ?? false),
              title: Text(l.rememberChoice(widget.person)),
            ),
        ]),
      ),
    );
  }
}

/// The email draft, editable, before it opens in the email app.
class EmailDraftSheet extends StatefulWidget {
  const EmailDraftSheet({super.key, required this.draft});
  final EmailDraft draft;
  @override
  State<EmailDraftSheet> createState() => _EmailDraftSheetState();
}

class _EmailDraftSheetState extends State<EmailDraftSheet> {
  late final _to = TextEditingController(text: widget.draft.to);
  late final _subject = TextEditingController(text: widget.draft.subject);
  late final _body = TextEditingController(text: widget.draft.body);

  @override
  void dispose() {
    _to.dispose();
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.emailDraftTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(l.emailDraftNote, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          TextField(controller: _to, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: l.emailTo)),
          const SizedBox(height: 8),
          TextField(controller: _subject, decoration: InputDecoration(labelText: l.emailSubject)),
          const SizedBox(height: 8),
          TextField(controller: _body, minLines: 5, maxLines: 12, decoration: InputDecoration(labelText: l.emailBody)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(
                  context,
                  EmailDraft(to: _to.text.trim(), subject: _subject.text.trim(), body: _body.text),
                ),
                icon: const Icon(Icons.outgoing_mail),
                label: Text(l.openInEmailApp),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
