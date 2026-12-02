import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Monday 2026-11-30, 10:00 in Dhaka.
final _now = DateTime.utc(2026, 11, 30, 4, 0);
DateTime _dhaka(int day, int hour, [int month = 11]) => DhakaTime.at(2026, month, day, hour);

RecordsSnapshot _snapshot() => RecordsSnapshot(
  expenses: [
    Expense(id: 'e1', amountPoisha: 25000, spentAt: _dhaka(30, 9), note: 'lunch'),
    Expense(id: 'e2', amountPoisha: 120000, spentAt: _dhaka(12, 18), note: 'electricity bill'),
    Expense(id: 'e3', amountPoisha: 5000, spentAt: _dhaka(27, 8), note: 'rickshaw'),
  ],
  tasks: [
    TaskItem(id: 't1', title: 'buy groceries', dueAt: _dhaka(30, 20)),
    TaskItem(id: 't2', title: 'finish assignment', dueAt: _dhaka(28, 23)), // overdue
    const TaskItem(id: 't3', title: 'call the bank', highPriority: true),
    const TaskItem(id: 't4', title: 'old thing', done: true),
  ],
  reminders: [
    Reminder(id: 'r1', title: 'class', remindAt: _dhaka(30, 15)),
    Reminder(id: 'r2', title: 'pay rent', remindAt: _dhaka(2, 10, 12)),
  ],
  openLedger: [
    const LedgerEntry(id: 'l1', direction: LedgerDirection.receivable, person: 'Rahim', amountPoisha: 50000),
    const LedgerEntry(id: 'l2', direction: LedgerDirection.payable, person: 'Karim', amountPoisha: 20000),
  ],
);

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('which questions are about the user\'s own records', () {
    test('recognised in English, Banglish and Bangla', () {
      const cases = {
        'how much money did i spend this month?': RecordQueries.spentMonth,
        'how much did i spend today': RecordQueries.spentToday,
        'koto khoroch holo ei soptahe': RecordQueries.spentWeek,
        'এই মাসে কত টাকা খরচ হয়েছে': RecordQueries.spentMonth,
        'আজকে কত খরচ হলো': RecordQueries.spentToday,
        'what was my biggest expense?': RecordQueries.biggestExpense,
        'এই মাসে সবচেয়ে বড় খরচ কোনটা': RecordQueries.biggestExpense,
        'what do i have to do today?': RecordQueries.todayPlan,
        'আমার আজকে কি কি কাজ আছে': RecordQueries.todayPlan,
        'show my tasks': RecordQueries.tasks,
        'show my reminders': RecordQueries.reminders,
        'which one should i do first?': RecordQueries.prioritize,
        'কোনটা আগে করব': RecordQueries.prioritize,
        'kar kache koto taka pabo': RecordQueries.owedToMe,
        'how much do i owe': RecordQueries.iOwe,
      };
      for (final e in cases.entries) {
        expect(recordQuery(e.key), e.value, reason: e.key);
      }
    });

    test('requests to create something are not questions', () {
      for (final t in [
        'lunch e 250 taka khoroch holo',
        'remind me to check my expenses tonight',
        'add a task to finish my assignment',
        'aaj 500 taka khoroch korlam',
        'set a reminder for my tasks',
      ]) {
        expect(recordQuery(t), isNull, reason: t);
      }
    });
  });

  group('answers come from the real records', () {
    String ask(String what, [String lang = 'en', RecordsSnapshot? s]) => answerRecordQuery(what, s ?? _snapshot(), _now, lang);

    test('spending totals', () {
      expect(ask(RecordQueries.spentToday), contains('250'));
      expect(ask(RecordQueries.spentMonth), contains('1,500'));
      expect(ask(RecordQueries.spentMonth), contains('3 entries'));
      expect(ask(RecordQueries.spentWeek), contains('300'), reason: 'lunch + rickshaw, not the bill on the 12th');
      expect(ask(RecordQueries.spentMonth, 'bn'), contains('৳'));
    });

    test('the biggest expense', () {
      final a = ask(RecordQueries.biggestExpense);
      expect(a, contains('1,200'));
      expect(a, contains('electricity bill'));
    });

    test('today\'s plan, tasks and reminders', () {
      final plan = ask(RecordQueries.todayPlan);
      expect(plan, contains('class'));
      expect(plan, contains('buy groceries'));
      expect(plan, contains('finish assignment'), reason: 'overdue tasks count for today');
      expect(ask(RecordQueries.tasks), contains('3 open tasks'));
      expect(ask(RecordQueries.reminders), contains('pay rent'));
    });

    test('what to do first: overdue, then due today, then important', () {
      final ranked = rankTasks(_snapshot().tasks.where((t) => !t.done).toList(), _now).map((t) => t.title).toList();
      expect(ranked, ['finish assignment', 'buy groceries', 'call the bank']);
      final a = ask(RecordQueries.prioritize);
      expect(a, contains('finish assignment'));
      expect(a, contains('overdue'));
      expect(a, contains('only on due dates'), reason: 'says what the advice is based on');
    });

    test('money owed, both ways', () {
      expect(ask(RecordQueries.owedToMe), allOf(contains('Rahim'), contains('500')));
      expect(ask(RecordQueries.iOwe), allOf(contains('Karim'), contains('200')));
    });

    test('empty records are said as such, nothing is invented', () {
      const empty = RecordsSnapshot();
      expect(ask(RecordQueries.spentMonth, 'en', empty), 'You have no expenses recorded this month.');
      expect(ask(RecordQueries.biggestExpense, 'en', empty), 'You have no expenses recorded this month.');
      expect(ask(RecordQueries.todayPlan, 'bn', empty), 'আজকের জন্য বলোতে কিছু লেখা নেই।');
      expect(ask(RecordQueries.prioritize, 'en', empty), contains('no open tasks'));
      expect(ask(RecordQueries.owedToMe, 'en', empty), contains('Nobody owes you'));
    });
  });

  group('the query_records tool', () {
    test('is read-only, low risk, and needs an unlocked phone', () {
      final spec = toolRegistry[Tools.queryRecords]!;
      expect(spec.risk, RiskLevel.low);
      expect(spec.needsUnlock, isTrue, reason: 'personal data never over the lock screen');
      expect(spec.confirm, ConfirmPolicy.none);
      expect(() => toolRegistry.validate(const ToolCall(Tools.queryRecords, {'what': 'delete_all'})), throwsA(isA<ToolValidationError>()));
    });

    test('the executor answers from the reader it was given', () async {
      SharedPreferences.setMockInitialValues({});
      final executor = ToolExecutor(
        bridge: FakeToolBridge(),
        aliases: ContactAliasStore(await SharedPreferences.getInstance()),
        records: () async => _snapshot(),
        unlockCheck: () async => true,
        clock: () => _now,
      );
      final r = await executor.run(const ToolCall(Tools.queryRecords, {'what': RecordQueries.spentMonth}, lang: 'en'), _NoUi());
      expect(r.status, ToolStatus.done);
      expect(r.message, contains('1,500'));
    });

    test('without records access it says it cannot, instead of guessing', () async {
      SharedPreferences.setMockInitialValues({});
      final executor = ToolExecutor(bridge: FakeToolBridge(), aliases: ContactAliasStore(await SharedPreferences.getInstance()), unlockCheck: () async => true, clock: () => _now);
      final r = await executor.run(const ToolCall(Tools.queryRecords, {'what': RecordQueries.spentMonth}, lang: 'en'), _NoUi());
      expect(r.ok, isFalse);
    });

    test('a guest\'s question is answered from the local database only', () async {
      final db = BoloDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DriftRecordsRepository(db, ownerScope: 'device:test', deviceId: 'test', clock: () => _now);
      await repo.saveExpense(Expense(id: 'x1', amountPoisha: 7000, spentAt: _dhaka(30, 9), note: 'tea'));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => _now),
          // The guest repository (no Firestore). Reading must not write anything.
          recordsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(c.dispose);
      final before = await db.select(db.expenses).get();
      final snapshot = await c.read(recordsReaderProvider)();
      expect(snapshot.expenses.map((e) => e.note), ['tea']);
      final after = await db.select(db.expenses).get();
      expect(after.length, before.length);
      expect(after.single.rev, before.single.rev, reason: 'read-only');
    });
  });
}

class _NoUi implements ToolUi {
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async => false;

  // Plan v2 note tools (not used by these tests).
  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<bool> openNotes() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
