import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dhaka_time.dart';
import '../../core/labels.dart';
import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/unlock_gate.dart' show DeviceLocked;
import '../assistant/conversation/follow_up.dart';
import '../security/app_lock.dart';
import '../records/models.dart';
import '../reminders/calendar_export.dart';
import '../voice/face_mood.dart';
import '../voice/bolo_character.dart';
import 'command_saver.dart';
import 'parsed_command.dart';
import '../money/local_finance.dart';

/// How a card closed.
enum CardOutcome { saved, closed, correctByVoice }

class CardResult {
  const CardResult(this.outcome, [this.draft]);
  final CardOutcome outcome;

  /// For [CardOutcome.correctByVoice]: the card as the user left it,
  /// including their edits.
  final ParsedCommand? draft;
}

/// The card's "correct by voice" button sends this back.
class _VoiceCorrectionRequest {
  const _VoiceCorrectionRequest(this.draft);
  final ParsedCommand draft;
}

/// Opens the confirmation card and shows the "Saved / Undo" snackbar.
/// Returns true only when the user saved it.
/// [settleEntryId]: for a repayment, the ledger entry already chosen (the
/// Finance tab's "Record a payment").
Future<bool> showConfirmationSheet(BuildContext context, WidgetRef ref, ParsedCommand proposal, {String? settleEntryId}) async =>
    (await showProposalCard(context, ref, proposal, settleEntryId: settleEntryId)).outcome == CardOutcome.saved;

/// [showConfirmationSheet] with the full outcome. [allowVoiceCorrection]
/// adds a "correct by voice" button (cards Bolo proposed; not manual entry).
///
/// The card shows personal data and can save it, so it opens only on an
/// unlocked phone: if the phone is locked Bolo asks Android to unlock, and
/// if that fails (or the state is unknown) no card is shown (docs/14 F1b).
Future<CardResult> showProposalCard(BuildContext context, WidgetRef ref, ParsedCommand proposal, {bool allowVoiceCorrection = false, String? settleEntryId}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = AppLocalizations.of(context);
  if (!await ensureOwner(ref.read)) {
    messenger.showSnackBar(SnackBar(content: Text(l.needUnlock), persist: false));
    return const CardResult(CardOutcome.closed);
  }
  if (!context.mounted) return const CardResult(CardOutcome.closed);
  final result = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ConfirmationSheet(proposal: proposal, allowVoiceCorrection: allowVoiceCorrection, settleEntryId: settleEntryId),
  );
  if (result is _VoiceCorrectionRequest) return CardResult(CardOutcome.correctByVoice, result.draft);
  if (result is! (SaveResult, bool)) return const CardResult(CardOutcome.closed);
  final (saved, financial) = result;
  // Saved (the saver returned a result): Bolo celebrates and says "saved".
  ref.read(faceMoodProvider.notifier).flash(FaceExpression.success);
  if (ref.read(voiceRepliesProvider)) {
    final lang = ref.read(localeProvider).languageCode;
    ref.read(voiceReplyProvider).speak(saved.problem == null ? l.speakSaved : l.speakSavedProblem, languageCode: lang);
  }
  messenger.showSnackBar(SnackBar(
    content: Text(switch (saved.problem) {
      null => l.saved,
      SaveProblem.alarmNotSet => l.savedNoAlarm,
      SaveProblem.historyNotSaved => l.savedNoHistory,
      SaveProblem.calendarNotOpened => l.savedNoCalendar,
    }),
    duration: Duration(seconds: saved.problem == null ? 5 : 10),
    // Newer Flutter keeps snackbars with an action on screen forever unless
    // told otherwise; that hid the + button and never went away.
    persist: false,
    // Undo is offered only for non-financial records (docs/03 § F4).
    action: financial
        ? null
        : SnackBarAction(
            label: l.undo,
            onPressed: () => ref.read(commandSaverProvider).undo(saved).catchError((Object _) {
              // Locked meanwhile: nothing was undone; say so.
              messenger.showSnackBar(SnackBar(content: Text(l.needUnlock), persist: false));
            }),
          ),
  ));
  return const CardResult(CardOutcome.saved);
}

/// Notification permission, then (once) a short explanation before opening
/// Android's "Alarms & reminders" page, so reminders ring on the exact minute.
Future<void> ensureReminderPermissions(BuildContext context, WidgetRef ref) async {
  final scheduler = ref.read(reminderSchedulerProvider);
  await scheduler.requestPermissions();
  if (await scheduler.exactAlarmsAllowed()) return;
  final prefs = ref.read(sharedPreferencesProvider);
  const key = 'settings.exactAlarmExplained';
  if (prefs.getBool(key) ?? false) return;
  await prefs.setBool(key, true);
  if (!context.mounted) return;
  final l = AppLocalizations.of(context);
  final open = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.alarm_on_rounded, size: 36),
      title: Text(l.exactAlarmTitle),
      content: Text(l.exactAlarmBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.updateLater)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.exactAlarmOpen)),
      ],
    ),
  );
  if (open == true) await scheduler.openExactAlarmSettings();
}

class ConfirmationSheet extends ConsumerStatefulWidget {
  const ConfirmationSheet({super.key, required this.proposal, this.allowVoiceCorrection = false, this.settleEntryId});
  final ParsedCommand proposal;

  /// A repayment's entry, when the user already chose it.
  final String? settleEntryId;

  /// Show "correct by voice" (for time, date or amount) on cards Bolo proposed.
  final bool allowVoiceCorrection;

  @override
  ConsumerState<ConfirmationSheet> createState() => _ConfirmationSheetState();
}

class _ConfirmationSheetState extends ConsumerState<ConfirmationSheet> {
  late ParsedCommand _draft = widget.proposal;
  late final _title = TextEditingController(text: widget.proposal.title);
  late final _person = TextEditingController(text: widget.proposal.person);
  late final _amount = TextEditingController(
    text: widget.proposal.amountPoisha == null ? '' : _plainAmount(widget.proposal.amountPoisha!),
  );
  late String? _settleId = widget.settleEntryId;
  bool _saving = false;
  bool _addToCalendar = false;

  /// The last try ended with an error: said on the card, which stays open.
  bool _uncertain = false;

  /// Opens the phone's own contact picker. No contacts permission is needed:
  /// Bolo only receives the one contact the user taps.
  Future<void> _pickContact() async {
    try {
      final contact = await FlutterContacts.native.showPicker();
      final name = contact?.displayName?.trim();
      if (name != null && name.isNotEmpty) {
        setState(() {
          _person.text = name.length > 80 ? name.substring(0, 80) : name;
          _sync();
        });
      }
    } catch (e) {
      debugPrint('Contact picker failed: $e');
    }
  }

  static String _plainAmount(int poisha) =>
      poisha % 100 == 0 ? '${poisha ~/ 100}' : (poisha / 100).toStringAsFixed(2);

  static const _choosable = [
    CommandIntent.createReminder,
    CommandIntent.createTask,
    CommandIntent.addExpense,
    CommandIntent.addIncome,
    CommandIntent.addReceivable,
    CommandIntent.addPayable,
    CommandIntent.settleLedger,
  ];

  @override
  void dispose() {
    _title.dispose();
    _person.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// The chosen ledger entry of a repayment, if any.
  LedgerEntry? _settleEntry() {
    if (_draft.intent != CommandIntent.settleLedger || _settleId == null) return null;
    final entries = ref.read(openLedgerProvider).value ?? const <LedgerEntry>[];
    return entries.where((e) => e.id == _settleId).firstOrNull;
  }

  /// "200 of the 500": recorded as a part-payment (Finance v2). The entry
  /// stays open with the rest; nothing settles the whole entry by mistake.
  bool _partialSettlement() {
    final entry = _settleEntry();
    final repaid = _draft.amountPoisha;
    return entry != null && repaid != null && repaid < entry.amountPoisha;
  }

  /// More than is still owed: never saved.
  bool _overpaid() {
    final entry = _settleEntry();
    final repaid = _draft.amountPoisha;
    return entry != null && repaid != null && repaid > entry.amountPoisha;
  }

  void _sync() {
    final poisha = Money.tryParsePoisha(_amount.text);
    _draft = _draft.copyWith(
      title: _title.text,
      person: _person.text,
      amountPoisha: poisha,
      clearAmount: poisha == null,
    );
  }

  Future<void> _pickDate() async {
    final lang = Localizations.localeOf(context).languageCode;
    final now = DhakaTime.toDhaka(ref.read(clockProvider)());
    final current = DhakaTime.parseIsoDate(_draft.date);
    final picked = await showDatePicker(
      context: context,
      locale: Locale(lang),
      initialDate: current == null ? now : DateTime(current.year, current.month, current.day),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    final iso = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() => _draft = _draft.copyWith(date: iso, ambiguity: Ambiguity.none));
  }

  Future<void> _pickTime() async {
    final hm = DhakaTime.parseHm(_draft.time);
    final picked = await showTimePicker(
      context: context,
      initialTime: hm == null ? const TimeOfDay(hour: 9, minute: 0) : TimeOfDay(hour: hm.hour, minute: hm.minute),
    );
    if (picked == null) return;
    final text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _draft = _draft.copyWith(time: text, ambiguity: Ambiguity.none));
  }

  /// True from the first tap until that save has finished: a second tap
  /// while the amount dialog or the reminder-permission check is still
  /// running must not save the record twice.
  bool _inSave = false;

  /// One id for this card's record, however often Save is tapped.
  String? _recordId;

  Future<void> _save() async {
    if (_inSave) return;
    _inSave = true;
    try {
      await _saveOnce();
    } finally {
      _inSave = false;
    }
  }

  Future<void> _saveOnce() async {
    _sync();
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final saver = ref.read(commandSaverProvider);

    // Extra check for very large amounts: a classic STT error adds zeros.
    final amount = _draft.amountPoisha;
    if (_draft.intent.isFinancial && amount != null && amount > Money.largeAmountPoisha) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.largeAmountTitle),
          content: Text(l.largeAmountBody(Money.format(amount, languageCode: lang))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.confirm)),
          ],
        ),
      );
      if (ok != true) return;
    }

    // Ask for reminder permissions BEFORE saving, so the alarm is scheduled
    // in the right (exact) mode the first time.
    if (_draft.intent == CommandIntent.createReminder || _draft.remindBefore) {
      if (!mounted) return;
      await ensureReminderPermissions(context, ref);
      if (!mounted) return;
    }

    setState(() => _saving = true);
    try {
      // userConfirmed is true ONLY because this runs from a button the user tapped.
      _recordId ??= saver.newRecordId();
      var result = await saver.save(_draft, userConfirmed: true, settleEntryId: _settleId, recordId: _recordId);
      final at = _draft.instant;
      if (_addToCalendar && at != null) {
        try {
          await addToPhoneCalendar(title: _draft.title.trim(), start: at, description: 'বলো · Bolo');
        } catch (e) {
          debugPrint('Calendar not opened: ${e.runtimeType}');
          result = result.withProblem(SaveProblem.calendarNotOpened);
        }
      }
      if (mounted) Navigator.pop(context, (result, _draft.intent.isFinancial));
    } on DraftInvalid {
      setState(() {});
    } on DeviceLocked {
      // The execution layer refused: the phone is locked. Nothing was saved.
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).needUnlock), persist: false),
        );
      }
    } catch (e) {
      // The database or Firestore failed: whether it was written isn't known.
      debugPrint('Save failed: ${e.runtimeType}');
      if (mounted) setState(() => _uncertain = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    _sync();
    final problems = validateDraft(_draft, now).where((p) => p != DraftProblem.notSavable).toList();
    final canSave = _draft.intent.isSavable &&
        problems.isEmpty &&
        (_draft.intent != CommandIntent.settleLedger || _settleId != null) &&
        !_overpaid() &&
        !(_uncertain && _draft.intent == CommandIntent.settleLedger) &&
        !_saving;
    final financial = _draft.intent.isFinancial;
    final ambiguityText = l.ambiguity(_draft.ambiguity);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      // The fields scroll; Cancel and Save stay in view on short screens too.
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
          child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(l.cardNotSaved, key: const ValueKey('cardNotSaved'), style: theme.textTheme.titleMedium)),
            const SizedBox(height: Space.md),
            if (_draft.transcript.isNotEmpty) ...[
              // The user's own words, kept as they were said.
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.format_quote_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text('${l.heard}: “${_draft.transcript}”',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ),
              ]),
              const SizedBox(height: Space.md),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in _choosable)
                  ChoiceChip(
                    avatar: Icon(intentIcon(i), size: 18),
                    label: Text(l.intent(i)),
                    selected: _draft.intent == i,
                    onSelected: (_) => setState(() => _draft = _draft.copyWith(intent: i)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (ambiguityText != null || _draft.clarification != null)
              _Banner(
                icon: Icons.help_rounded,
                color: context.palette.spark,
                text: _draft.clarification ?? ambiguityText!,
                child: _draft.alternatives.isEmpty
                    ? null
                    : Wrap(spacing: 8, children: [
                        for (final alt in [
                          // The AI's main interpretation first, then its alternatives.
                          if (widget.proposal.date != null)
                            DateTimeOption(date: widget.proposal.date!, time: widget.proposal.time),
                          ..._draft.alternatives,
                        ])
                          if (DhakaTime.combine(alt.date, alt.time) case final at?)
                            ChoiceChip(
                              label: Text('${DhakaTime.formatDate(at, lang)} · ${DhakaTime.formatTime(at, lang)}'),
                              selected: _draft.date == alt.date && _draft.time == alt.time,
                              onSelected: (_) => setState(() => _draft = _draft.copyWith(date: alt.date, time: alt.time, clearTime: alt.time == null)),
                            ),
                      ]),
              ),
            ..._fields(l, lang),
            // What needs an answer is above the fields; background notes are below.
            const SizedBox(height: Space.md),
            if (_draft.onDevice)
              _Banner(icon: Icons.phone_android_rounded, color: context.palette.sky, text: l.offlineParserNote),
            if (financial) ...[
              _Banner(icon: Icons.verified_user_rounded, color: context.palette.accent, text: l.financialNote),
            ],
            for (final p in problems)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('• ${l.problem(p)}', style: TextStyle(color: theme.colorScheme.error)),
              ),
            if (_uncertain) _Banner(icon: Icons.error_outline_rounded, color: theme.colorScheme.error, text: _draft.intent == CommandIntent.settleLedger ? l.saveUncertainDebt : l.saveUncertain),
            if (widget.allowVoiceCorrection && supportsVoiceCorrection(_draft.intent)) ...[
              Align(
                child: TextButton.icon(
                  key: const ValueKey('correctByVoice'),
                  onPressed: _saving
                      ? null
                      : () {
                          // Keep the user's edits; nothing is saved.
                          _sync();
                          Navigator.pop(context, _VoiceCorrectionRequest(_draft));
                        },
                  icon: const Icon(Icons.mic_rounded),
                  label: Text(l.correctByVoice),
                ),
              ),
            ],
          ],
        ),
      ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xxl),
          child: Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: canSave ? _save : null,
                  icon: Icon(financial ? Icons.verified_rounded : Icons.check_rounded),
                  label: Text(financial ? l.confirm : l.save),
                ),
              ),
            ]),
        ),
      ]),
    );
  }

  List<Widget> _fields(AppLocalizations l, String lang) {
    final theme = Theme.of(context);
    final at = _draft.instant;
    Widget gap() => const SizedBox(height: 12);

    Widget dateTimeRow({bool withTime = true}) => Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_rounded),
              label: Text(_draft.date == null || at == null ? l.pickDate : DhakaTime.formatDate(at, lang), overflow: TextOverflow.ellipsis),
            ),
          ),
          if (withTime) ...[
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule_rounded),
                label: Text(_draft.time == null || at == null ? l.pickTime : DhakaTime.formatTime(at, lang)),
              ),
            ),
          ],
        ]);

    Widget titleField(String label) => TextField(
          controller: _title,
          decoration: InputDecoration(labelText: label),
          maxLength: 200,
          onChanged: (_) => setState(_sync),
        );

    Widget amountField({String? label}) => TextField(
          key: const ValueKey('amountField'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            labelText: label ?? l.fieldAmount,
            prefixText: '৳ ',
            helperText: _draft.amountPoisha == null ? null : Money.format(_draft.amountPoisha!, languageCode: lang),
          ),
          onChanged: (_) => setState(_sync),
        );

    Widget personField() => TextField(
          controller: _person,
          decoration: InputDecoration(
            labelText: l.fieldPerson,
            prefixIcon: const Icon(Icons.person_rounded),
            suffixIcon: IconButton(
              tooltip: l.pickContact,
              icon: const Icon(Icons.contacts_rounded),
              onPressed: _pickContact,
            ),
          ),
          maxLength: 80,
          onChanged: (_) => setState(_sync),
        );

    Widget calendarToggle() => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.edit_calendar_rounded),
          title: Text(l.addToCalendar),
          value: _addToCalendar && _draft.date != null,
          onChanged: _draft.date == null ? null : (v) => setState(() => _addToCalendar = v),
        );

    switch (_draft.intent) {
      case CommandIntent.createReminder:
        return [
          titleField(l.fieldTitle),
          dateTimeRow(),
          calendarToggle(),
          gap(),
          Wrap(spacing: 8, children: [
            for (final r in ReminderRepeat.values)
              ChoiceChip(
                label: Text(l.repeat(r)),
                selected: _draft.repeat == r,
                onSelected: (_) => setState(() => _draft = _draft.copyWith(repeat: r)),
              ),
          ]),
        ];
      case CommandIntent.createTask:
        return [
          titleField(l.fieldTitle),
          dateTimeRow(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.fieldRemindBefore),
            value: _draft.remindBefore,
            onChanged: _draft.date == null
                ? null
                : (v) => setState(() => _draft = _draft.copyWith(reminderOffsetMinutes: v ? 1440 : 0)),
          ),
          calendarToggle(),
        ];
      case CommandIntent.addExpense:
        return [
          amountField(),
          gap(),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in ExpenseCategory.values)
              ChoiceChip(
                avatar: Icon(categoryIcon(c), size: 18),
                label: Text(l.category(c)),
                selected: _draft.category == c,
                onSelected: (_) => setState(() => _draft = _draft.copyWith(category: c)),
              ),
          ]),
          gap(),
          titleField(l.fieldNote),
          dateTimeRow(withTime: false),
        ];
      case CommandIntent.addIncome:
        return [
          amountField(),
          gap(),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in IncomeCategory.values)
              ChoiceChip(
                avatar: Icon(incomeCategoryIcon(c), size: 18),
                label: Text(l.incomeCategory(c)),
                selected: _draft.incomeCategory == c,
                onSelected: (_) => setState(() => _draft = _draft.copyWith(incomeCategory: c)),
              ),
          ]),
          gap(),
          titleField(l.fieldNote),
          dateTimeRow(withTime: false),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l.financeLocalNote, style: theme.textTheme.bodySmall),
          ),
        ];
      case CommandIntent.addReceivable || CommandIntent.addPayable || CommandIntent.addLedger:
        final receivable = _draft.intent == CommandIntent.addReceivable;
        final unclear = _draft.intent == CommandIntent.addLedger;
        final who = _person.text.trim().isEmpty ? '…' : _person.text.trim();
        return [
          // Unclear direction: nothing is pre-selected; the user must choose.
          if (unclear) ...[
            _Banner(icon: Icons.help_rounded, color: context.palette.spark, text: l.whoOwesPrompt),
            gap(),
          ],
          // Direction is the most damaging thing to get wrong: big, iconic, coloured.
          SegmentedButton<CommandIntent>(
            key: const ValueKey('ledgerDirection'),
            segments: [
              ButtonSegment(value: CommandIntent.addReceivable, icon: const Icon(Icons.call_received_rounded), label: Text(l.intentReceivable)),
              ButtonSegment(value: CommandIntent.addPayable, icon: const Icon(Icons.call_made_rounded), label: Text(l.intentPayable)),
            ],
            selected: unclear ? const <CommandIntent>{} : {_draft.intent},
            emptySelectionAllowed: unclear,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: (receivable ? context.palette.receive : context.palette.pay).withValues(alpha: 0.25),
            ),
            onSelectionChanged: (s) {
              if (s.isEmpty) return;
              setState(() => _draft = _draft.copyWith(intent: s.first));
            },
          ),
          // The same direction as a plain sentence, so a reversal is obvious.
          if (!unclear)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                receivable ? l.ledgerTheyOweYou(who) : l.ledgerYouOweThem(who),
                key: const ValueKey('ledgerSentence'),
                style: theme.textTheme.titleMedium?.copyWith(color: receivable ? context.palette.receive : context.palette.pay, fontWeight: FontWeight.w700),
              ),
            ),
          gap(),
          personField(),
          amountField(),
          gap(),
          titleField(l.fieldNote),
          dateTimeRow(withTime: false),
        ];
      case CommandIntent.settleLedger:
        final entries = (ref.watch(openLedgerProvider).value ?? const <LedgerEntry>[])
            .where((e) => _person.text.trim().isEmpty ||
                e.person.toLowerCase().contains(_person.text.trim().toLowerCase()))
            .toList();
        return [
          personField(),
          // Optional: empty = the whole entry. Shown so a misheard amount can be fixed.
          amountField(label: l.repaymentAmountLabel),
          gap(),
          Text(l.pickEntryToSettle, style: theme.textTheme.titleSmall),
          if (entries.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(l.noOpenEntries)),
          if (_settleEntry() case final entry? when _partialSettlement())
            _Banner(
              key: const ValueKey('partialRepaymentNote'),
              icon: Icons.info_rounded,
              color: context.palette.spark,
              text: l.partialRepaymentNote(
                Money.format(_draft.amountPoisha!, languageCode: lang),
                Money.format(entry.amountPoisha - _draft.amountPoisha!, languageCode: lang),
              ),
            ),
          if (_overpaid())
            _Banner(icon: Icons.error_outline_rounded, color: theme.colorScheme.error, text: l.problemOverpayment),
          RadioGroup<String>(
            groupValue: _settleId,
            onChanged: (v) => setState(() => _settleId = v),
            child: Column(children: [
              for (final e in entries)
                RadioListTile<String>(
                  value: e.id,
                  title: Text('${e.person} · ${Money.format(e.amountPoisha, languageCode: lang)}'),
                  subtitle: Text(e.direction == LedgerDirection.receivable ? l.intentReceivable : l.intentPayable),
                ),
            ]),
          ),
        ];
      case CommandIntent.querySummary || CommandIntent.unknown || CommandIntent.callContact || CommandIntent.playMedia || CommandIntent.openApp:
        return [Text(l.notUnderstood, style: theme.textTheme.bodyMedium)];
    }
  }
}

extension on ParsedCommand {
  bool get remindBefore => (reminderOffsetMinutes ?? 0) > 0;
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.icon, required this.color, required this.text, this.child});
  final IconData icon;
  final Color color;
  final String text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
        margin: const EdgeInsets.only(bottom: Space.md),
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? 0.12 : 0.08),
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: color.withValues(alpha: dark ? 0.35 : 0.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ]),
          if (child != null) ...[const SizedBox(height: Space.sm), child!],
        ]),
      );
  }
}
