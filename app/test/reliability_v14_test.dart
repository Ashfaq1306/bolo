// Regression tests for defects found in the v1.4 reliability audit
// (docs/18-v1.4-reliability-audit.md). Each test failed before its fix.
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/money/budgets_savings.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes/fake_records_repository.dart';

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('bn');
  });

  group('month change while Bolo keeps running', () {
    // Bolo stays alive in the background (hands-free, quick tile). On the 1st,
    // budgets and the Finance tab must count only the new month's spending.
    late BoloDatabase db;
    late DateTime now;
    late ProviderContainer container;

    setUp(() async {
      db = BoloDatabase(NativeDatabase.memory());
      now = DhakaTime.at(2026, 11, 30, 22);
      final repo = DriftRecordsRepository(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => now);
      container = ProviderContainer(overrides: [
        clockProvider.overrideWithValue(() => now),
        recordsRepositoryProvider.overrideWithValue(repo),
        budgetsSavingsProvider.overrideWithValue(
          BudgetsSavings(db, ownerScope: 'device:d1', deviceId: 'd1', unlockCheck: () async => true, clock: () => now),
        ),
      ]);
      await repo.saveExpense(Expense(id: 'nov', amountPoisha: 500000, spentAt: now, category: ExpenseCategory.food));
      await container.read(budgetsSavingsProvider).setBudget(ExpenseCategory.food, 600000, userConfirmed: true);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<BudgetProgress> food() async {
      await container.read(monthExpensesProvider.future);
      await container.read(budgetsProvider.future);
      return container.read(budgetProgressProvider).single;
    }

    test('after midnight on the 1st (app resumed), November spending no longer counts', () async {
      final sub = container.listen(budgetProgressProvider, (_, _) {});
      addTearDown(sub.close);
      expect((await food()).spentPoisha, 500000, reason: 'November: 5,000 of 6,000');

      now = DhakaTime.at(2026, 12, 1, 8);
      container.read(dhakaDayProvider.notifier).refresh(); // what resuming the app does

      final dec = await food();
      expect(dec.spentPoisha, 0);
      expect(dec.state, BudgetState.under);
      expect(container.read(dailySummaryProvider).spentMonthPoisha, 0);
    });

    test('refresh on the same day changes nothing', () async {
      final before = container.read(dhakaDayProvider);
      now = DhakaTime.at(2026, 11, 30, 23, 59);
      container.read(dhakaDayProvider.notifier).refresh();
      expect(container.read(dhakaDayProvider), before);
    });
  });

  group('deleting a savings goal', () {
    // The dialog says "Delete this goal and its history?": its money must not
    // keep showing in the monthly report after the goal is gone.
    late BoloDatabase db;
    late BudgetsSavings store;
    final now = DhakaTime.at(2026, 12, 4, 10);

    setUp(() {
      db = BoloDatabase(NativeDatabase.memory());
      store = BudgetsSavings(db, ownerScope: 'device:d1', deviceId: 'd1', unlockCheck: () async => true, clock: () => now);
    });
    tearDown(() => db.close());

    test('its deposits leave the monthly report; other goals stay', () async {
      final laptop = await store.addGoal(name: 'Laptop', targetPoisha: 8000000);
      final trip = await store.addGoal(name: 'Trip', targetPoisha: 2000000);
      await store.deposit(laptop, 500000, userConfirmed: true);
      await store.deposit(trip, 100000, userConfirmed: true);

      await store.deleteGoal(laptop);

      final month = await store.watchDepositsSince(DhakaTime.startOfMonth(now)).first;
      expect(month.map((d) => d.goalId), [trip]);
      expect(await store.watchDepositsFor(laptop).first, isEmpty);
      final goals = await store.watchGoals().first;
      expect(goals.map((g) => g.name), ['Trip']);
    });

    test('deposits are tombstoned, never removed from the file', () async {
      final laptop = await store.addGoal(name: 'Laptop', targetPoisha: 8000000);
      await store.deposit(laptop, 500000, userConfirmed: true);
      await store.deleteGoal(laptop);
      final rows = await db.select(db.savingsDeposits).get();
      expect(rows, hasLength(1));
      expect(rows.single.deletedAt, isNotNull);
    });

    test('a goal deleted by an earlier version (deposits not tombstoned) is also left out', () async {
      final laptop = await store.addGoal(name: 'Laptop', targetPoisha: 8000000);
      await store.deposit(laptop, 500000, userConfirmed: true);
      // v1.4.0 only tombstoned the goal row.
      await (db.update(db.savingsGoals)..where((t) => t.id.equals(laptop)))
          .write(SavingsGoalsCompanion(deletedAt: Value(now.millisecondsSinceEpoch)));
      expect(await store.watchDepositsSince(DhakaTime.startOfMonth(now)).first, isEmpty);
    });

    test('a locked phone deletes nothing', () async {
      final laptop = await store.addGoal(name: 'Laptop', targetPoisha: 8000000);
      await store.deposit(laptop, 500000, userConfirmed: true);
      final locked = BudgetsSavings(db, ownerScope: 'device:d1', deviceId: 'd1', unlockCheck: () async => false, clock: () => now);
      await expectLater(locked.deleteGoal(laptop), throwsA(anything));
      expect((await store.watchGoals().first).single.savedPoisha, 500000);
    });
  });

  group('confirmation card', () {
    // Asking for reminder permissions takes a moment even when they are
    // already granted; a second tap in that moment must not save twice.
    testWidgets('a double tap on Save makes one reminder', (tester) async {
      final now = DhakaTime.at(2026, 12, 4, 10);
      final repo = FakeRecordsRepository();
      final scheduler = _SlowPermissions();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          commandSaverProvider.overrideWithValue(CommandSaver(repo: repo, scheduler: scheduler, now: () => now, unlockCheck: () async => true)),
          openLedgerProvider.overrideWith((ref) => Stream.value(const <LedgerEntry>[])),
        ],
        child: MaterialApp(
          theme: BoloTheme.dark(),
          locale: const Locale('bn'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(
            body: ConfirmationSheet(
              proposal: ParsedCommand(intent: CommandIntent.createReminder, title: 'call Rahim', date: '2026-12-04', time: '18:00'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final save = find.text('সেভ করুন');
      await tester.tap(save);
      await tester.pump(const Duration(milliseconds: 30));
      await tester.tap(save, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(repo.reminders, hasLength(1));
    });
  });
}

class _SlowPermissions extends NoopReminderScheduler {
  @override
  Future<bool> requestPermissions() => Future.delayed(const Duration(milliseconds: 150), () => true);
}
