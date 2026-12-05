// Finance v2 (docs/16 § 16.11): income, part-payments of debts, monthly
// reports. Money is integer poisha, always confirmed, computed on the phone.
import 'dart:io';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/unlock_gate.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/money/local_finance.dart';
import 'package:bolo_app/features/money/money_screen.dart';
import 'package:bolo_app/features/money/monthly_report.dart';
import 'package:bolo_app/features/money/monthly_report_screen.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/shell/feature_pages.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

final _now = DhakaTime.at(2026, 12, 2, 10);
final _en = lookupAppLocalizations(const Locale('en'));

BoloDatabase _v2Database({void Function(dynamic raw)? seed}) => BoloDatabase(NativeDatabase.memory(setup: (raw) {
      final sql = File('test/fixtures/schema_v2.sql')
          .readAsLinesSync()
          .where((l) => !l.startsWith('--'))
          .join('\n')
          .split(';\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      for (final statement in sql) {
        raw.execute(statement.endsWith(';') ? statement : '$statement;');
      }
      seed?.call(raw);
      raw.execute('PRAGMA user_version = 2;');
    }));

Future<List<String>> _schema(BoloDatabase db, String like) async => (await db
        .customSelect("SELECT sql FROM sqlite_master WHERE name LIKE '$like' AND sql IS NOT NULL ORDER BY name")
        .get())
    .map((r) => r.read<String>('sql'))
    .toList();

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('schema 3 migration', () {
    test('upgrades a real v2 database: notes and debts kept, income and payments added', () async {
      final db = _v2Database(seed: (raw) {
        raw.execute("INSERT INTO notes (id, owner_scope, created_at, updated_at, last_device_id, body) VALUES ('n1', 'device:d1', 1, 1, 'd1', 'keep me');");
        raw.execute(
          "INSERT INTO ledger_entries (id, owner_scope, created_at, updated_at, last_device_id, direction, person, amount_minor, status, note, source) "
          "VALUES ('l1', 'device:d1', 1, 1, 'd1', 'receivable', 'Karim', 50000, 'open', '', 'voice');",
        );
      });
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, db.schemaVersion, reason: 'upgraded to the latest version');
      expect((await db.select(db.notes).get()).single.body, 'keep me');
      expect((await db.select(db.ledgerEntries).get()).single.amountMinor, 50000);
      expect(await db.select(db.incomes).get(), isEmpty);
      expect(await db.select(db.ledgerPayments).get(), isEmpty);
    });

    test('an upgraded database has exactly the new tables of a fresh install, and nothing else changed', () async {
      final upgraded = _v2Database();
      final fresh = BoloDatabase(NativeDatabase.memory());
      addTearDown(upgraded.close);
      addTearDown(fresh.close);
      await upgraded.select(upgraded.incomes).get();
      await fresh.select(fresh.incomes).get();
      for (final t in ['incomes%', 'ledger_payments%', 'notes%', 'reminders', 'tasks', 'expenses', 'ledger_entries', 'inbox_items']) {
        expect(await _schema(upgraded, t), await _schema(fresh, t), reason: t);
      }
      expect(await _schema(upgraded, 'incomes%'), hasLength(2));
      expect(await _schema(upgraded, 'ledger_payments%'), hasLength(2));
    });
  });

  group('local finance store', () {
    test('income by owner, newest first, tombstone deletes; payments by entry', () async {
      final db = BoloDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final mine = LocalFinance(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => _now);
      final other = LocalFinance(db, ownerScope: 'account:u1', deviceId: 'd1', clock: () => _now);
      final a = await mine.addIncome(Income(id: '', amountPoisha: 3000000, receivedAt: DhakaTime.at(2026, 12, 1, 9), category: IncomeCategory.salary));
      await mine.addIncome(Income(id: '', amountPoisha: 500000, receivedAt: DhakaTime.at(2026, 12, 2, 9)));
      await mine.addIncome(Income(id: '', amountPoisha: 100, receivedAt: DhakaTime.at(2026, 11, 30, 9)));
      await other.addIncome(Income(id: '', amountPoisha: 999, receivedAt: _now));

      final dec = await mine.watchIncomeSince(DhakaTime.startOfMonth(_now)).first;
      expect(dec.map((i) => i.amountPoisha), [500000, 3000000]);
      expect(dec.last.category, IncomeCategory.salary);
      await mine.deleteIncome(a);
      expect((await mine.watchIncomeSince(DhakaTime.startOfMonth(_now)).first).map((i) => i.amountPoisha), [500000]);
      await other.deleteIncome((await mine.watchIncomeSince(DhakaTime.startOfMonth(_now)).first).single.id);
      expect(await mine.watchIncomeSince(DhakaTime.startOfMonth(_now)).first, hasLength(1), reason: "another owner can't delete it");

      await mine.addPayment(ledgerId: 'l1', direction: LedgerDirection.receivable, amountPoisha: 10000, settled: false);
      expect((await mine.watchPaymentsFor('l1').first).single.amountPoisha, 10000);
      expect(await other.watchPaymentsFor('l1').first, isEmpty);
    });
  });

  group('saver: income and repayments', () {
    late BoloDatabase db;
    late DriftRecordsRepository repo;
    late LocalFinance finance;
    CommandSaver saver({bool unlocked = true}) => CommandSaver(
          repo: repo,
          scheduler: NoopReminderScheduler(),
          now: () => _now,
          unlockCheck: () async => unlocked,
          finance: finance,
        );

    setUp(() async {
      db = BoloDatabase(NativeDatabase.memory());
      repo = DriftRecordsRepository(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => _now);
      finance = LocalFinance(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => _now);
      await repo.saveLedgerEntry(const LedgerEntry(id: 'l1', direction: LedgerDirection.receivable, person: 'Karim', amountPoisha: 50000));
    });
    tearDown(() => db.close());

    test('income needs Confirm, then is saved with its category', () async {
      const draft = ParsedCommand(intent: CommandIntent.addIncome, amountPoisha: 3500000, incomeCategory: IncomeCategory.salary, title: 'December salary');
      expect(CommandIntent.addIncome.isFinancial, isTrue);
      expect(() => saver().save(draft, userConfirmed: false), throwsA(isA<FinancialConfirmationRequired>()));
      await saver().save(draft, userConfirmed: true);
      final saved = (await finance.watchIncomeSince(DhakaTime.startOfMonth(_now)).first).single;
      expect(saved.amountPoisha, 3500000);
      expect(saved.category, IncomeCategory.salary);
      expect(saved.note, 'December salary');
    });

    test('a locked phone saves no income', () async {
      const draft = ParsedCommand(intent: CommandIntent.addIncome, amountPoisha: 100000);
      await expectLater(saver(unlocked: false).save(draft, userConfirmed: true), throwsA(isA<DeviceLocked>()));
      expect(await finance.watchIncomeSince(DhakaTime.startOfMonth(_now)).first, isEmpty);
    });

    test('a part-payment lowers what is owed and is kept in the history', () async {
      await saver().save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Karim', amountPoisha: 20000),
          userConfirmed: true, settleEntryId: 'l1');
      final entry = (await repo.watchOpenLedger().first).single;
      expect(entry.amountPoisha, 30000);
      final history = await finance.watchPaymentsFor('l1').first;
      expect(history.single.amountPoisha, 20000);
      expect(history.single.settled, isFalse);
      expect(history.single.direction, LedgerDirection.receivable);

      // The rest, with no amount said: the whole remainder, and the entry closes.
      await saver().save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Karim'), userConfirmed: true, settleEntryId: 'l1');
      expect(await repo.watchOpenLedger().first, isEmpty);
      final all = await finance.watchPaymentsFor('l1').first;
      expect(all.map((p) => p.amountPoisha), [20000, 30000]);
      expect(all.last.settled, isTrue);
    });

    test('paying exactly what is owed settles; more than that is refused', () async {
      await expectLater(
        saver().save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Karim', amountPoisha: 60000), userConfirmed: true, settleEntryId: 'l1'),
        throwsA(isA<DraftInvalid>()),
      );
      expect((await repo.watchOpenLedger().first).single.amountPoisha, 50000, reason: 'nothing changed');
      await saver().save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Karim', amountPoisha: 50000), userConfirmed: true, settleEntryId: 'l1');
      expect(await repo.watchOpenLedger().first, isEmpty);
    });

    test('a repayment never guesses the entry', () async {
      await expectLater(
        saver().save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Karim', amountPoisha: 100), userConfirmed: true),
        throwsA(isA<DraftInvalid>()),
      );
      await expectLater(
        saver().save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Karim'), userConfirmed: true, settleEntryId: 'nope'),
        throwsA(isA<DraftInvalid>()),
      );
    });
  });

  group('understanding income', () {
    test('amount, source and day from what was said', () {
      final p = parseOnDevice('kal beton pelam 30000 taka', _now);
      expect(p['intent'], 'add_income');
      expect(p['amount'], 30000);
      expect(p['incomeCategory'], 'salary');
      expect(p['date'], '2026-12-01', reason: 'money already received: "kal" is yesterday');
      final cmd = ParsedCommand.fromServer(parseOnDevice('ফ্রিল্যান্সিং থেকে ৮০০০ টাকা আয় হলো', _now), transcript: '', source: RecordSource.voice);
      expect(cmd.intent, CommandIntent.addIncome);
      expect(cmd.amountPoisha, 800000);
      expect(cmd.incomeCategory, IncomeCategory.freelance);
    });

    test('paying a salary, income tax, debts and repayments keep their meaning', () {
      expect(parseOnDevice('bua ke 2500 taka beton dilam', _now)['intent'], 'add_expense');
      expect(parseOnDevice('আয়কর বাবদ ৫০০০ টাকা দিলাম', _now)['intent'], 'add_expense');
      expect(parseOnDevice('karim 500 taka ferot dilo', _now)['intent'], 'settle_ledger');
      expect(parseOnDevice('Karim owes me 500 taka', _now)['intent'], 'add_receivable');
    });

    test('"how much did I earn this month" is answered from local income only', () {
      final call = routeCommand('How much did I earn this month?', _now)!;
      expect(call.id, Tools.queryRecords);
      expect(call.str('what'), RecordQueries.incomeMonth);
      final s = RecordsSnapshot(incomes: [
        Income(id: 'a', amountPoisha: 3000000, receivedAt: DhakaTime.at(2026, 12, 1, 9)),
        Income(id: 'b', amountPoisha: 500000, receivedAt: DhakaTime.at(2026, 11, 20, 9)),
      ]);
      expect(answerRecordQuery(RecordQueries.incomeMonth, s, _now, 'en'), contains('30,000'));
      expect(answerRecordQuery(RecordQueries.incomeMonth, s, _now, 'en'), contains('1 entry'));
      expect(answerRecordQuery(RecordQueries.incomeMonth, const RecordsSnapshot(), _now, 'bn'), 'এ মাসে কোনো আয় লেখা নেই।');
    });
  });

  group('monthly report', () {
    test('sums only that Dhaka month; net, categories, biggest, repayments by direction', () {
      final r = MonthReport.compute(
        start: MonthReport.monthStart(_now),
        expenses: [
          Expense(id: 'e1', amountPoisha: 20000, spentAt: DhakaTime.at(2026, 12, 1, 0, 30), category: ExpenseCategory.food),
          Expense(id: 'e2', amountPoisha: 90000, spentAt: DhakaTime.at(2026, 12, 2, 9), category: ExpenseCategory.bills, note: 'electricity'),
          Expense(id: 'e3', amountPoisha: 5000, spentAt: DhakaTime.at(2026, 12, 2, 12), category: ExpenseCategory.food),
          Expense(id: 'old', amountPoisha: 777, spentAt: DhakaTime.at(2026, 11, 30, 23, 59), category: ExpenseCategory.food),
        ],
        incomes: [Income(id: 'i1', amountPoisha: 100000, receivedAt: DhakaTime.at(2026, 12, 1, 9), category: IncomeCategory.salary)],
        payments: [
          LedgerPayment(id: 'p1', ledgerId: 'l1', direction: LedgerDirection.receivable, amountPoisha: 10000, paidAt: DhakaTime.at(2026, 12, 1, 9)),
          LedgerPayment(id: 'p2', ledgerId: 'l2', direction: LedgerDirection.payable, amountPoisha: 4000, paidAt: DhakaTime.at(2026, 12, 1, 9)),
        ],
      );
      expect(r.spentTotal, 115000, reason: '30 Nov 23:59 Dhaka is not December');
      expect(r.incomeTotal, 100000);
      expect(r.net, -15000);
      expect(r.spentByCategory.map((e) => e.key), [ExpenseCategory.bills, ExpenseCategory.food]);
      expect(r.spentByCategory.last.value, 25000);
      expect(r.biggestExpense!.id, 'e2');
      expect(r.repaidToYou, 10000);
      expect(r.youRepaid, 4000);
    });

    test('month starts across a year boundary; an empty month is empty', () {
      expect(DhakaTime.isoDate(MonthReport.monthStart(DhakaTime.at(2027, 1, 15, 12), offset: 1)), '2026-12-01');
      expect(DhakaTime.isoDate(MonthReport.monthStart(_now, offset: 11)), '2026-01-01');
      expect(MonthReport.compute(start: MonthReport.monthStart(_now), expenses: const [], incomes: const [], payments: const []).isEmpty, isTrue);
    });
  });

  group('registry', () {
    test('income, repayments, monthly reports and (v1.5) insights are available', () {
      for (final id in [FeatureId.income, FeatureId.repayments, FeatureId.monthlyReports]) {
        expect(featureById(id).status, FeatureStatus.available, reason: id.name);
      }
      expect(featureById(FeatureId.financeInsights).status, FeatureStatus.available);
      expect(featurePage(FeatureId.financeInsights), isNotNull);
      expect(featurePage(FeatureId.monthlyReports), isNotNull);
      expect(toolsIn(FeatureGroup.finance).map((f) => f.id), contains(FeatureId.monthlyReports));
    });
  });

  group('screens', () {
    late FakeRecordsRepository repo;
    final open = <BoloDatabase>[];
    late BoloDatabase db;

    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      for (final d in open) {
        await tester.runAsync(d.close);
      }
      open.clear();
    }

    Future<LocalFinance> pump(WidgetTester tester, Widget home, {String lang = 'en', Size size = const Size(400, 900), double scale = 1}) async {
      if (open.isNotEmpty) await finish(tester);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'settings.locale': lang, 'settings.voiceReplies': false});
      final prefs = await SharedPreferences.getInstance();
      db = BoloDatabase(NativeDatabase.memory());
      open.add(db);
      final finance = LocalFinance(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => _now);
      final scheduler = NoopReminderScheduler();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => _now),
          deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
          recordsRepositoryProvider.overrideWithValue(repo),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          localFinanceProvider.overrideWithValue(finance),
          commandSaverProvider.overrideWithValue(
            CommandSaver(repo: repo, scheduler: scheduler, now: () => _now, unlockCheck: () async => true, finance: finance),
          ),
        ],
        child: MaterialApp(
          theme: BoloTheme.dark(),
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: c!),
          home: home,
        ),
      ));
      await tester.pumpAndSettle();
      return finance;
    }

    setUp(() => repo = FakeRecordsRepository());

    testWidgets('income card: empty month says so; Add income opens the money card', (tester) async {
      await pump(tester, const MoneyScreen());
      expect(find.text(_en.incomeEmpty), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('addIncome')));
      await tester.pumpAndSettle();
      expect(find.byType(ConfirmationSheet), findsOneWidget);
      expect(find.text(_en.incSalary), findsOneWidget);
      await finish(tester);
    });

    testWidgets('income via the card: Confirm saves it, and the Finance tab shows it', (tester) async {
      final finance = await pump(tester, const Scaffold(body: ConfirmationSheet(proposal: ParsedCommand(intent: CommandIntent.addIncome))));
      final confirm = find.widgetWithText(FilledButton, _en.confirm);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull, reason: 'no amount yet');
      await tester.enterText(find.byKey(const ValueKey('amountField')), '45000');
      await tester.tap(find.text(_en.incSalary));
      await tester.pumpAndSettle();
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      final saved = await tester.runAsync(() => finance.watchIncomeSince(DhakaTime.startOfMonth(_now)).first);
      expect(saved!.single.amountPoisha, 4500000);
      expect(saved.single.category, IncomeCategory.salary);
      await finish(tester);
    });

    testWidgets('Record a payment opens the card with the entry chosen; a part-payment is recorded', (tester) async {
      repo.ledger['l1'] = const LedgerEntry(id: 'l1', direction: LedgerDirection.receivable, person: 'Karim', amountPoisha: 50000);
      final finance = await pump(tester, const MoneyScreen());
      await tester.ensureVisible(find.byKey(const ValueKey('pay-l1')));
      await tester.tap(find.byKey(const ValueKey('pay-l1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('amountField')), '200');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('partialRepaymentNote')), findsOneWidget);
      final confirm = find.widgetWithText(FilledButton, _en.confirm);
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(repo.ledger['l1']!.amountPoisha, 30000);
      final history = await tester.runAsync(() => finance.watchPaymentsFor('l1').first);
      expect(history!.single.amountPoisha, 20000);
      await finish(tester);
    });

    testWidgets('monthly report: real totals, and an empty month says so', (tester) async {
      repo.expenses['e1'] = Expense(id: 'e1', amountPoisha: 25000, spentAt: DhakaTime.at(2026, 12, 1, 9), category: ExpenseCategory.food);
      final finance = await pump(tester, const MonthlyReportScreen());
      await tester.runAsync(() => finance.addIncome(Income(id: '', amountPoisha: 100000, receivedAt: DhakaTime.at(2026, 12, 1, 9), category: IncomeCategory.gift)));
      await tester.pumpAndSettle();
      expect(find.text(_en.reportNet), findsOneWidget);
      expect(find.text('৳750'), findsOneWidget, reason: '1,000 income − 250 spent');
      expect(find.text(_en.incGift), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reportMonth')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('November 2026').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reportEmpty')), findsOneWidget);
      await finish(tester);
    });

    for (final lang in ['bn', 'en']) {
      testWidgets('small phone, 2× text, $lang: Finance tab, income card, repayment card and report fit', (tester) async {
        repo.ledger['l1'] = const LedgerEntry(id: 'l1', direction: LedgerDirection.payable, person: 'আব্দুর রহমান চৌধুরী', amountPoisha: 12345600);
        repo.expenses['e1'] = Expense(id: 'e1', amountPoisha: 25000, spentAt: DhakaTime.at(2026, 12, 1, 9), category: ExpenseCategory.mobileRecharge);
        for (final screen in <Widget>[
          const MoneyScreen(),
          const MonthlyReportScreen(),
          const Scaffold(body: ConfirmationSheet(proposal: ParsedCommand(intent: CommandIntent.addIncome, amountPoisha: 4500000))),
          const Scaffold(
            body: ConfirmationSheet(
              proposal: ParsedCommand(intent: CommandIntent.settleLedger, person: 'আব্দুর রহমান চৌধুরী', amountPoisha: 20000),
              settleEntryId: 'l1',
            ),
          ),
        ]) {
          await pump(tester, screen, lang: lang, size: const Size(320, 568), scale: 2);
          expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
        }
        await finish(tester);
      });
    }
  });
}
