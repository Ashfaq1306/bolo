// Budgets and savings goals (docs/16 § 16.12): limits and goals the user
// sets, progress from their own records, money written only after Confirm.
import 'dart:io';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/assistant/unlock_gate.dart';
import 'package:bolo_app/features/money/budgets_savings.dart';
import 'package:bolo_app/features/money/budgets_screen.dart';
import 'package:bolo_app/features/money/local_finance.dart';
import 'package:bolo_app/features/money/money_screen.dart';
import 'package:bolo_app/features/money/monthly_report.dart';
import 'package:bolo_app/features/money/savings_screen.dart';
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

BoloDatabase _v3Database({void Function(dynamic raw)? seed}) => BoloDatabase(NativeDatabase.memory(setup: (raw) {
      final sql = File('test/fixtures/schema_v3.sql')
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
      raw.execute('PRAGMA user_version = 3;');
    }));

Future<List<String>> _schema(BoloDatabase db, String like) async => (await db
        .customSelect("SELECT sql FROM sqlite_master WHERE name LIKE '$like' AND sql IS NOT NULL ORDER BY name")
        .get())
    .map((r) => r.read<String>('sql'))
    .toList();

BudgetsSavings _store(BoloDatabase db, {String scope = 'device:d1', bool unlocked = true}) =>
    BudgetsSavings(db, ownerScope: scope, deviceId: 'd1', unlockCheck: () async => unlocked, clock: () => _now);

Expense _e(String id, int poisha, ExpenseCategory c) => Expense(id: id, amountPoisha: poisha, spentAt: _now, category: c);

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('schema 4 migration', () {
    test('upgrades a real v3 database: income kept, budgets and savings tables added', () async {
      final db = _v3Database(seed: (raw) {
        raw.execute(
          "INSERT INTO incomes (id, owner_scope, created_at, updated_at, last_device_id, amount_minor, category, note, received_at, source) "
          "VALUES ('i1', 'device:d1', 1, 1, 'd1', 3000000, 'salary', '', 1, 'voice');",
        );
      });
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, db.schemaVersion);
      expect((await db.select(db.incomes).get()).single.amountMinor, 3000000);
      expect(await db.select(db.budgets).get(), isEmpty);
      expect(await db.select(db.savingsGoals).get(), isEmpty);
      expect(await db.select(db.savingsDeposits).get(), isEmpty);
    });

    test('an upgraded database matches a fresh install, and nothing else changed', () async {
      final upgraded = _v3Database();
      final fresh = BoloDatabase(NativeDatabase.memory());
      addTearDown(upgraded.close);
      addTearDown(fresh.close);
      await upgraded.select(upgraded.budgets).get();
      await fresh.select(fresh.budgets).get();
      for (final t in ['budgets%', 'savings_goals%', 'savings_deposits%', 'incomes%', 'ledger_payments%', 'notes%', 'expenses', 'ledger_entries']) {
        expect(await _schema(upgraded, t), await _schema(fresh, t), reason: t);
      }
    });
  });

  group('budgets', () {
    late BoloDatabase db;
    setUp(() => db = BoloDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('only after Confirm, on an unlocked phone, one per category', () async {
      final s = _store(db);
      expect(() => s.setBudget(ExpenseCategory.food, 600000, userConfirmed: false), throwsA(isA<SavingsConfirmationRequired>()));
      await expectLater(_store(db, unlocked: false).setBudget(ExpenseCategory.food, 600000, userConfirmed: true), throwsA(isA<DeviceLocked>()));
      await expectLater(s.setBudget(ExpenseCategory.food, 0, userConfirmed: true), throwsA(isA<SavingsAmountInvalid>()));
      expect(await s.watchBudgets().first, isEmpty, reason: 'nothing written so far');

      await s.setBudget(ExpenseCategory.food, 600000, userConfirmed: true);
      await s.setBudget(ExpenseCategory.food, 500000, userConfirmed: true);
      await s.setBudget(null, 2000000, userConfirmed: true);
      final budgets = await s.watchBudgets().first;
      expect(budgets.map((b) => b.category), [null, ExpenseCategory.food], reason: 'overall first; food once');
      expect(budgets.last.limitPoisha, 500000, reason: 'the second Save changed the limit');

      expect(await _store(db, scope: 'account:u1').watchBudgets().first, isEmpty, reason: 'another owner sees nothing');
      await s.deleteBudget(budgets.last.id);
      expect((await s.watchBudgets().first).single.category, isNull);
    });

    test('progress: under, near from 80%, over; the overall budget counts all spending', () {
      final food = const Budget(id: 'f', category: ExpenseCategory.food, limitPoisha: 100000);
      final all = const Budget(id: 'a', category: null, limitPoisha: 150000);
      List<BudgetProgress> p(List<Expense> e) => BudgetProgress.forMonth([food, all], e);
      expect(p([_e('1', 79000, ExpenseCategory.food)]).first.state, BudgetState.under);
      expect(p([_e('1', 80000, ExpenseCategory.food)]).first.state, BudgetState.near);
      final over = p([_e('1', 90000, ExpenseCategory.food), _e('2', 20000, ExpenseCategory.food), _e('3', 50000, ExpenseCategory.bills)]);
      expect(over.first.state, BudgetState.over);
      expect(over.first.remainingPoisha, -10000);
      expect(over.last.spentPoisha, 160000);
      expect(over.last.state, BudgetState.over);
    });
  });

  group('savings goals', () {
    late BoloDatabase db;
    setUp(() => db = BoloDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('deposits need Confirm; withdrawals never exceed what is saved; the list updates live', () async {
      final s = _store(db);
      final updates = <List<SavingsGoal>>[];
      final sub = s.watchGoals().listen(updates.add);
      addTearDown(sub.cancel);
      final laptop = await s.addGoal(name: ' Laptop ', targetPoisha: 6000000);
      expect(() => s.deposit(laptop, 100000, userConfirmed: false), throwsA(isA<SavingsConfirmationRequired>()));
      await s.deposit(laptop, 2000000, userConfirmed: true);
      await s.deposit(laptop, -500000, userConfirmed: true);
      await expectLater(s.deposit(laptop, -1600000, userConfirmed: true), throwsA(isA<SavingsAmountInvalid>()));
      await expectLater(_store(db, unlocked: false).deposit(laptop, 100, userConfirmed: true), throwsA(isA<DeviceLocked>()));
      await pumpEventQueue();
      final g = updates.last.single;
      expect(g.name, 'Laptop');
      expect(g.savedPoisha, 1500000);
      expect(g.leftPoisha, 4500000);
      expect(g.reached, isFalse);
      expect((await s.watchDepositsFor(laptop).first).map((d) => d.amountPoisha), containsAll([2000000, -500000]));

      final phone = await s.addGoal(name: 'Phone', targetPoisha: 100000);
      await s.deposit(phone, 100000, userConfirmed: true);
      await pumpEventQueue();
      expect(updates.last.map((g) => g.name), ['Laptop', 'Phone'], reason: 'not yet reached first');
      expect(updates.last.last.reached, isTrue);

      await s.deleteGoal(phone);
      await pumpEventQueue();
      expect(updates.last.map((g) => g.name), ['Laptop']);
      expect(await _store(db, scope: 'account:u1').watchGoals().first, isEmpty);
    });

    test('the monthly report counts money put into savings that month', () {
      final r = MonthReport.compute(
        start: MonthReport.monthStart(_now),
        expenses: const [],
        incomes: const [],
        payments: const [],
        deposits: [
          SavingsDeposit(id: 'a', goalId: 'g', amountPoisha: 300000, at: DhakaTime.at(2026, 12, 1, 9)),
          SavingsDeposit(id: 'b', goalId: 'g', amountPoisha: -100000, at: DhakaTime.at(2026, 12, 2, 9)),
          SavingsDeposit(id: 'c', goalId: 'g', amountPoisha: 999, at: DhakaTime.at(2026, 11, 30, 9)),
        ],
      );
      expect(r.savedPoisha, 200000);
      expect(r.isEmpty, isFalse);
    });
  });

  group('by voice', () {
    test('router: open Budgets pre-filled; savings; expenses and reminders untouched', () {
      final b = routeCommand('Set a food budget of 6000 taka', _now)!;
      expect(b.id, Tools.showBudgets);
      expect(b.args, {'category': 'food', 'amount': 6000});
      expect(routeCommand('আমার বাজেট দেখাও', _now)!.args, isEmpty);
      expect(routeCommand('I want to save for a laptop', _now)!.id, Tools.showSavings);
      expect(routeCommand('How much have I saved?', _now)!.str('what'), RecordQueries.savingsStatus);
      expect(routeCommand('Am I over budget?', _now)!.str('what'), RecordQueries.budgetStatus);
      expect(routeCommand('budget hotel e 2500 taka khoroch holo', _now), isNull, reason: 'an expense');
      expect(routeCommand('Remind me to check my budget at 5', _now), isNull, reason: 'a reminder');
      expect(aiProposableTools, isNot(contains(Tools.showBudgets)));
      expect(toolRegistry[Tools.showBudgets]!.needsUnlock, isTrue);
    });

    test('answers from the real budgets and goals, tightest budget first', () {
      final s = RecordsSnapshot(
        budgets: const [
          Budget(id: 'f', category: ExpenseCategory.food, limitPoisha: 100000),
          Budget(id: 't', category: ExpenseCategory.transport, limitPoisha: 100000),
        ],
        expenses: [_e('1', 120000, ExpenseCategory.food), _e('2', 10000, ExpenseCategory.transport)],
        goals: const [SavingsGoal(id: 'g', name: 'Laptop', targetPoisha: 6000000, savedPoisha: 1500000)],
      );
      final en = answerRecordQuery(RecordQueries.budgetStatus, s, _now, 'en');
      expect(en, startsWith('Food: over by ৳200'));
      expect(en, contains('Transport: ৳900 left of ৳1,000'));
      expect(answerRecordQuery(RecordQueries.budgetStatus, const RecordsSnapshot(), _now, 'en'), contains("haven't set a budget"));
      expect(answerRecordQuery(RecordQueries.savingsStatus, s, _now, 'en'), 'You have saved ৳15,000 in total. Laptop: ৳15,000 of ৳60,000.');
      expect(answerRecordQuery(RecordQueries.savingsStatus, const RecordsSnapshot(), _now, 'bn'), 'এখনো কোনো সঞ্চয়ের লক্ষ্য নেই।');
    });

    test('executor: opens Budgets with the said category and amount; locked = nothing shown', () async {
      SharedPreferences.setMockInitialValues({});
      final aliases = ContactAliasStore(await SharedPreferences.getInstance());
      ToolExecutor ex({bool unlocked = true}) =>
          ToolExecutor(bridge: FakeToolBridge(), aliases: aliases, unlockCheck: () async => unlocked, clock: () => _now);
      final ui = _PageUi();
      final r = await ex().run(const ToolCall(Tools.showBudgets, {'category': 'food', 'amount': 6000}, lang: 'en'), ui);
      expect(r.status, ToolStatus.done);
      expect(ui.opened.single.$1, 'budgets');
      expect(ui.opened.single.$2, {'category': 'food', 'amount': 6000});
      final locked = await ex(unlocked: false).run(const ToolCall(Tools.showSavings, {}, lang: 'en'), ui);
      expect(locked.status, ToolStatus.needsUser);
      expect(ui.opened, hasLength(1));
    });
  });

  test('registry: budgets and savings goals are available screens on Finance', () {
    for (final id in [FeatureId.budgets, FeatureId.savingsGoals]) {
      expect(featureById(id).status, FeatureStatus.available);
      expect(featurePage(id), isNotNull);
    }
    expect(toolsIn(FeatureGroup.finance).map((f) => f.id), [FeatureId.budgets, FeatureId.savingsGoals, FeatureId.monthlyReports, FeatureId.financeInsights, FeatureId.moneySms]);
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

    Future<BudgetsSavings> pump(WidgetTester tester, Widget home,
        {String lang = 'en', Size size = const Size(400, 900), double scale = 1, Future<void> Function(BudgetsSavings store)? seed}) async {
      if (open.isNotEmpty) await finish(tester);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'settings.locale': lang, 'settings.voiceReplies': false});
      final prefs = await SharedPreferences.getInstance();
      db = BoloDatabase(NativeDatabase.memory());
      open.add(db);
      final store = _store(db);
      // Data first, outside the fake clock, before any screen listens.
      if (seed != null) await tester.runAsync(() => seed(store));
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => _now),
          deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
          recordsRepositoryProvider.overrideWithValue(repo),
          reminderSchedulerProvider.overrideWithValue(NoopReminderScheduler()),
          budgetsSavingsProvider.overrideWithValue(store),
          localFinanceProvider.overrideWithValue(LocalFinance(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => _now)),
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
      return store;
    }

    setUp(() => repo = FakeRecordsRepository());

    testWidgets('budgets: empty says so; Save in the editor sets one; progress in words', (tester) async {
      repo.expenses['e1'] = _e('e1', 90000, ExpenseCategory.food);
      await pump(tester, const BudgetsScreen());
      expect(find.byKey(const ValueKey('budgetsEmpty')), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('budgetCategory')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_en.catFood).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('budgetAmount')), '1000');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('budgetSave')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('budget-food')), findsOneWidget);
      expect(find.text(_en.budgetSpentOf('৳900', '৳1,000')), findsOneWidget);
      expect(find.text('${_en.budgetNear} · ${_en.budgetLeft('৳100')}'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('budgets by voice: the editor opens pre-filled and saves nothing until Save', (tester) async {
      final store = await pump(tester, const BudgetsScreen(initialCategory: ExpenseCategory.food, initialAmountTaka: 6000, openEditor: true));
      expect(find.byKey(const ValueKey('budgetSave')), findsOneWidget);
      expect(find.text('6000'), findsOneWidget);
      expect(await tester.runAsync(() => store.watchBudgets().first), isEmpty, reason: 'not saved yet');
      await tester.tap(find.byKey(const ValueKey('budgetSave')));
      await tester.pumpAndSettle();
      final saved = await tester.runAsync(() => store.watchBudgets().first);
      expect(saved!.single.category, ExpenseCategory.food);
      expect(saved.single.limitPoisha, 600000);
      await finish(tester);
    });

    testWidgets('Finance tab warns about a budget that is over', (tester) async {
      repo.expenses['e1'] = _e('e1', 150000, ExpenseCategory.food);
      final store = await pump(tester, const MoneyScreen());
      await tester.runAsync(() => store.setBudget(ExpenseCategory.food, 100000, userConfirmed: true));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('budgetWarning-food')), findsOneWidget);
      expect(find.textContaining(_en.budgetOver('৳500')), findsOneWidget);
      await finish(tester);
    });

    testWidgets('savings: new goal, put money in with Confirm; taking out too much is disabled', (tester) async {
      final store = await pump(tester, const SavingsScreen());
      expect(find.byKey(const ValueKey('savingsEmpty')), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('goalName')), 'Laptop');
      await tester.enterText(find.byKey(const ValueKey('goalTarget')), '60000');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('goalSave')));
      await tester.pumpAndSettle();
      expect(find.text('Laptop'), findsOneWidget);

      await tester.tap(find.text('Laptop'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('goalIn')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('goalAmount')), '5000');
      await tester.pump();
      expect(find.text(_en.savingsConfirmIn('৳5,000', 'Laptop')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('goalConfirm')));
      await tester.pumpAndSettle();
      final goals = await tester.runAsync(() => store.watchGoals().first);
      expect(goals!.single.savedPoisha, 500000);

      await tester.tap(find.byKey(const ValueKey('goalOut')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('goalAmount')), '6000');
      await tester.pump();
      expect(find.text(_en.savingsTooMuch), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('goalConfirm'))).onPressed, isNull);
      await finish(tester);
    });

    for (final lang in ['bn', 'en']) {
      testWidgets('small phone, 2× text, $lang: budgets, editor, savings and Finance warnings fit', (tester) async {
        repo.expenses['e1'] = _e('e1', 150000, ExpenseCategory.mobileRecharge);
        for (final screen in <Widget>[
          const BudgetsScreen(initialCategory: ExpenseCategory.mobileRecharge, initialAmountTaka: 123456, openEditor: true),
          const SavingsScreen(),
          const MoneyScreen(),
        ]) {
          await pump(tester, screen, lang: lang, size: const Size(320, 568), scale: 2, seed: (store) async {
            await store.setBudget(ExpenseCategory.mobileRecharge, 100000, userConfirmed: true);
            await store.setBudget(null, 155000, userConfirmed: true);
            final g = await store.addGoal(name: 'আব্দুর রহমানের বিয়ের উপহার', targetPoisha: 9999999900);
            await store.deposit(g, 123456700, userConfirmed: true);
          });
          expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
        }
        await finish(tester);
      });
    }
  });
}

class _PageUi implements ToolUi {
  final opened = <(String, Map<String, Object?>)>[];

  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async {
    opened.add((page, {for (final e in args.entries) if (e.value != null) e.key: e.value}));
    return true;
  }

  @override
  Future<bool> openNotes() async => false;
  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<bool> confirm(String question, {required String lang}) async => false;
  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async => null;
  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async => null;
  @override
  Future<CallResult> placeCall(String person) async => CallResult.cancelled;
}
