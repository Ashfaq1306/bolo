// Debt direction, repayments, negation and the "who owes whom?" safety rules
// (docs/14 § 14.14). Examples here are regression cases, separate from the
// frozen held-out set 4.
import 'package:bolo_app/core/bangla_digits.dart';
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/money.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/conversation/follow_up.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/debt_direction.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/command/spoken_summary.dart';
import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes/fake_records_repository.dart';

final _now = DateTime.utc(2026, 11, 30, 4, 0);
Map<String, dynamic> _p(String s) => parseOnDevice(prepareTranscript(s).text, _now);

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('both directions, never reversed', () {
    test('the three sentences held-out set 3 got wrong', () {
      // "owe" inside "b-orr-OWE-d" used to make this "I owe Karim".
      expect(_p('Karim borrowed 1000 taka from me')['intent'], 'add_receivable');
      // "পাব" (I get) inside "পাবে" (he gets) used to reverse this.
      expect(_p('করিম আমার কাছে দুই হাজার টাকা পাবে')['intent'], 'add_payable');
      // Third-person "pabe" used to fall through to an expense.
      expect(_p('rahim amar kache 300 taka pabe')['intent'], 'add_payable');
    });

    test('mirror pairs give opposite directions', () {
      const pairs = [
        ('Imran borrowed 300 from me', 'I borrowed 300 from Imran'),
        ('I lent Mitu 200 taka', 'Mitu lent me 200 taka'),
        ('Mitu owes me 150 taka', 'I owe Mitu 150 taka'),
        ('ami imran er kache 400 taka pabo', 'imran amar kache 400 taka pabe'),
        ('imran ke 400 taka dhar dilam', 'imran er kach theke 400 taka dhar nilam'),
        ('মিতু আমার কাছ থেকে ৩০০ টাকা ধার নিল', 'আমি মিতুর কাছ থেকে ৩০০ টাকা ধার নিলাম'),
        ('আমি মিতুর কাছে ১০০ টাকা পাই', 'মিতু আমার কাছে ১০০ টাকা পায়'),
      ];
      for (final (theyOwe, iOwe) in pairs) {
        expect(_p(theyOwe)['intent'], 'add_receivable', reason: theyOwe);
        expect(_p(iOwe)['intent'], 'add_payable', reason: iOwe);
      }
    });

    test('amount and person are read independently of direction', () {
      final r = _p('Imran borrowed 1.5k from me');
      expect(r['amount'], 1500);
      expect((r['person'] as String).toLowerCase(), 'imran');
      final b = _p('মিতু আমার কাছ থেকে দেড় হাজার টাকা ধার নিল');
      expect(b['amount'], 1500);
      expect(b['person'], 'মিতু');
    });
  });

  group('repayments and negations', () {
    test('a repayment is a settlement; a partial one carries the repaid amount', () {
      expect(_p('Imran paid me back')['intent'], 'settle_ledger');
      final partial = _p('Imran returned 100 of the 400 taka');
      expect(partial['intent'], 'settle_ledger');
      expect(partial['amount'], 100);
      expect(_p('imran 400 er moddhe 150 taka ferot dilo')['amount'], 150);
    });

    test('a negated debt or repayment is never recorded or settled', () {
      for (final t in ['I have not repaid Imran', 'ami ekhono imran er dhar shodh kori nai', 'মিতু এখনো টাকা ফেরত দেয়নি', 'I never lent Mitu anything']) {
        expect(_p(t)['intent'], 'unknown', reason: t);
        expect(classifyDebt(toAsciiDigits(prepareTranscript(t).text).toLowerCase(), hasAmount: false), DebtKind.negated, reason: t);
        final reply = unknownFallback(t);
        expect(reply?.id, Tools.chat, reason: t);
        expect(reply?.args['kind'], 'debt_negated');
      }
    });

    test('"will pay back" is a promise, not a settlement', () {
      expect(_p('imran amake 300 taka ferot dibe')['intent'], 'add_receivable');
    });

    test('tasks with "dite hobe" are not debts', () {
      expect(_p('kalke assignment jama dite hobe')['intent'], 'create_task');
    });

    test('questions are not debts', () {
      expect(_p('imran amar kache koto taka pabe')['intent'], isNot('add_payable'));
    });
  });

  group('unclear direction: ask, never guess', () {
    test('a debt with no direction becomes add_ledger', () {
      for (final t in ['imran 600 taka dhar', 'loan with Mitu 900 taka', 'মিতুর সাথে ৪০০ টাকার হিসাব']) {
        expect(_p(t)['intent'], 'add_ledger', reason: t);
      }
    });

    test('add_ledger is financial and can never be saved as it is', () async {
      const d = ParsedCommand(intent: CommandIntent.addLedger, amountPoisha: 60000, person: 'Imran');
      expect(d.intent.isFinancial, isTrue);
      expect(validateDraft(d, _now), contains(DraftProblem.missingDirection));
      final repo = FakeRecordsRepository();
      final saver = CommandSaver(repo: repo, scheduler: NoopReminderScheduler(), now: () => _now, unlockCheck: () async => true);
      await expectLater(saver.save(d, userConfirmed: true), throwsA(isA<DraftInvalid>()));
      expect(repo.ledger, isEmpty);
    });

    test('direction and amount are validated independently', () {
      expect(
        validateDraft(const ParsedCommand(intent: CommandIntent.addLedger, person: 'Imran'), _now),
        containsAll([DraftProblem.missingDirection, DraftProblem.missingAmount]),
      );
      expect(validateDraft(const ParsedCommand(intent: CommandIntent.addReceivable, person: 'Imran'), _now), contains(DraftProblem.missingAmount));
    });

    test('by voice, Bolo asks who owes whom and the answer sets the direction', () {
      const draft = ParsedCommand(intent: CommandIntent.addLedger, amountPoisha: 60000, person: 'Imran');
      expect(missingDetail(draft, 'imran 600 taka dhar'), RecordSlot.direction);
      final q = RecordQuestion(draft: draft, slot: RecordSlot.direction, lang: 'en', askedAt: _now);
      expect(fillRecordSlot(q, 'he owes me', _now)?.intent, CommandIntent.addReceivable);
      expect(fillRecordSlot(q, 'I owe him', _now)?.intent, CommandIntent.addPayable);
      expect(fillRecordSlot(q, 'আমি দেব', _now)?.intent, CommandIntent.addPayable);
      expect(fillRecordSlot(q, 'ami pabo', _now)?.intent, CommandIntent.addReceivable);
      expect(fillRecordSlot(q, 'hmm', _now), isNull, reason: 'still unclear: asked again, never guessed');
      expect(fillRecordSlot(q, 'he owes me', _now)?.amountPoisha, 60000, reason: 'amount untouched');
      expect(const FollowUpPhrases('en').ask(RecordSlot.direction, person: 'Imran'), 'Does Imran owe you, or do you owe Imran?');
    });
  });

  group('the card', () {
    Future<FakeRecordsRepository> pump(WidgetTester tester, ParsedCommand p, {List<LedgerEntry> open = const []}) async {
      final repo = FakeRecordsRepository();
      // The saver reads the chosen entry from the repository (Finance v2).
      for (final e in open) {
        repo.ledger[e.id] = e;
      }
      final scheduler = NoopReminderScheduler();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => _now),
            deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
            reminderSchedulerProvider.overrideWithValue(scheduler),
            commandSaverProvider.overrideWithValue(CommandSaver(repo: repo, scheduler: scheduler, now: () => _now, unlockCheck: () async => true)),
            openLedgerProvider.overrideWith((ref) => Stream.value(open)),
          ],
          child: MaterialApp(
            theme: BoloTheme.dark(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Scaffold(body: ConfirmationSheet(proposal: p)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    final en = lookupAppLocalizations(const Locale('en'));

    testWidgets('unclear: nothing pre-selected, Confirm disabled until the user chooses', (tester) async {
      final repo = await pump(tester, const ParsedCommand(intent: CommandIntent.addLedger, amountPoisha: 60000, person: 'Imran'));
      expect(find.text(en.whoOwesPrompt), findsOneWidget);
      final seg = tester.widget<SegmentedButton<CommandIntent>>(find.byKey(const ValueKey('ledgerDirection')));
      expect(seg.selected, isEmpty);
      final confirm = find.widgetWithText(FilledButton, en.confirm);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

      await tester.tap(find.descendant(of: find.byKey(const ValueKey('ledgerDirection')), matching: find.text(en.intentReceivable)));
      await tester.pumpAndSettle();
      expect(find.text(en.ledgerTheyOweYou('Imran')), findsOneWidget, reason: 'the direction in words');
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(repo.ledger.values.single.direction, LedgerDirection.receivable);
      expect(repo.ledger.values.single.amountPoisha, 60000);
    });

    testWidgets('a clear direction is spelled out in words', (tester) async {
      await pump(tester, const ParsedCommand(intent: CommandIntent.addPayable, amountPoisha: 30000, person: 'Mitu'));
      expect(find.text(en.ledgerYouOweThem('Mitu')), findsOneWidget);
    });

    // Until Finance v2 a part-payment was blocked here. Now it is recorded as
    // a part-payment: what is still owed goes down, and the whole entry is
    // never settled by mistake (docs/16 § 16.11).
    testWidgets('a partial repayment lowers what is owed and never settles the whole entry', (tester) async {
      final repo = await pump(
        tester,
        const ParsedCommand(intent: CommandIntent.settleLedger, amountPoisha: 10000, person: 'Imran'),
        open: [const LedgerEntry(id: 'l1', direction: LedgerDirection.receivable, person: 'Imran', amountPoisha: 40000)],
      );
      await tester.tap(find.byType(RadioListTile<String>));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('partialRepaymentNote')), findsOneWidget);
      final confirm = find.widgetWithText(FilledButton, en.confirm);
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(repo.ledger['l1']!.amountPoisha, 30000, reason: '৳400 owed, ৳100 repaid: ৳300 still owed');
      expect(repo.ledger['l1']!.settled, isFalse, reason: 'never settled by a part-payment');
    });

    testWidgets('a repayment larger than what is owed cannot be confirmed', (tester) async {
      final repo = await pump(
        tester,
        const ParsedCommand(intent: CommandIntent.settleLedger, amountPoisha: 50000, person: 'Imran'),
        open: [const LedgerEntry(id: 'l1', direction: LedgerDirection.receivable, person: 'Imran', amountPoisha: 40000)],
      );
      await tester.tap(find.byType(RadioListTile<String>));
      await tester.pumpAndSettle();
      expect(find.text(en.problemOverpayment), findsOneWidget);
      final confirm = find.widgetWithText(FilledButton, en.confirm);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(repo.ledger['l1']!.amountPoisha, 40000, reason: 'nothing written');
    });
  });

  group('money said aloud', () {
    test('taka and poisha are never confused; stored poisha is unchanged', () {
      expect(Money.spoken(150000, languageCode: 'en'), '1,500 taka');
      expect(Money.spoken(1250, languageCode: 'en'), '12 taka 50 poisha');
      expect(Money.spoken(150000, languageCode: 'bn'), '১,৫০০ টাকা');
      expect(Money.spoken(1205, languageCode: 'bn'), '১২ টাকা ৫ পয়সা');
      expect(Money.speakable('Total ৳1,450.50 today', languageCode: 'en'), 'Total 1,450 taka 50 poisha today');
      expect(Money.speakable('মোট ৳১,৫০০ খরচ', languageCode: 'bn'), 'মোট ১,৫০০ টাকা খরচ');
    });

    test('card summaries say the unit once, never a decimal', () {
      final l = lookupAppLocalizations(const Locale('en'));
      final s = spokenSummary(const ParsedCommand(intent: CommandIntent.addExpense, amountPoisha: 1250), l, 'en');
      expect(s, contains('12 taka 50 poisha'));
      expect(s, isNot(contains('12.50')));
      expect(s, isNot(contains('taka taka')));
      expect(spokenSummary(const ParsedCommand(intent: CommandIntent.addLedger, amountPoisha: 60000, person: 'Imran'), l, 'en'), contains('who owes whom'));
    });
  });
}
