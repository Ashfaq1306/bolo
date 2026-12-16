// docs/20 § 20.12 Phase 2: records questions answered for the period asked.
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/records_period.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/money/local_finance.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Wednesday 2026-12-16, 10:00 in Dhaka.
final _now = DhakaTime.at(2026, 12, 16, 10);
DateTime _d(int y, int m, int d, [int h = 12, int min = 0]) => DhakaTime.at(y, m, d, h, min);

final _expenses = [
  Expense(id: 'a', amountPoisha: 10000, spentAt: _d(2026, 12, 16, 9), category: ExpenseCategory.food, note: 'lunch'),
  Expense(id: 'b', amountPoisha: 20000, spentAt: _d(2026, 12, 15, 23, 59), category: ExpenseCategory.transport, note: 'cng'),
  Expense(id: 'c', amountPoisha: 30000, spentAt: _d(2026, 12, 1, 0, 0), category: ExpenseCategory.food), // exactly midnight, 1 Dec
  Expense(id: 'd', amountPoisha: 45000, spentAt: _d(2026, 11, 30, 23, 59), category: ExpenseCategory.bills, note: 'internet'),
  Expense(id: 'e', amountPoisha: 5000, spentAt: _d(2026, 11, 2, 8), category: ExpenseCategory.food),
  Expense(id: 'f', amountPoisha: 70000, spentAt: _d(2026, 10, 10), category: ExpenseCategory.shopping, note: 'shoes'),
  Expense(id: 'g', amountPoisha: 99900, spentAt: _d(2025, 12, 31, 23, 59)), // across the year boundary
  Expense(id: 'h', amountPoisha: 11100, spentAt: _d(2026, 1, 1, 0, 0)),
  Expense(id: 'i', amountPoisha: 8000, spentAt: _d(2026, 12, 6, 18), category: ExpenseCategory.food), // last week (Sat 5 – Fri 11)
  Expense(id: 'j', amountPoisha: 4000, spentAt: _d(2026, 12, 12, 0, 0)), // this week starts Sat 12 Dec
];
final _incomes = [
  Income(id: 'x', amountPoisha: 3000000, receivedAt: _d(2026, 11, 1, 10)),
  Income(id: 'y', amountPoisha: 500000, receivedAt: _d(2026, 12, 3)),
];

Future<PeriodRecords> _reader(DateTime from, DateTime to) async => PeriodRecords(
      expenses: [for (final e in _expenses) if (!e.spentAt.isBefore(from) && e.spentAt.isBefore(to)) e],
      incomes: [for (final i in _incomes) if (!i.receivedAt.isBefore(from) && i.receivedAt.isBefore(to)) i],
    );

int _sum(bool Function(Expense) keep) => _expenses.where(keep).fold(0, (a, e) => a + e.amountPoisha);

Future<ToolExecutor> _executor({PeriodReader? period = _reader}) async {
  SharedPreferences.setMockInitialValues({});
  return ToolExecutor(
    bridge: FakeToolBridge(),
    aliases: ContactAliasStore(await SharedPreferences.getInstance()),
    records: () async => RecordsSnapshot(expenses: _expenses.where((e) => !e.spentAt.isBefore(expensesSince(_now))).toList()),
    periodRecords: period,
    unlockCheck: () async => true,
    clock: () => _now,
  );
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('the period a question names', () {
    test('in English, Bangla and Banglish', () {
      const cases = {
        'how much did i spend last month': RecordPeriods.lastMonth,
        'গত মাসে কত খরচ হয়েছে': RecordPeriods.lastMonth,
        'gotomashe koto khoroch holo': RecordPeriods.lastMonth,
        'goto mashe koto khoroch': RecordPeriods.lastMonth,
        'how much did i spend yesterday': RecordPeriods.yesterday,
        'গতকাল কত খরচ হলো': RecordPeriods.yesterday,
        'kal koto khoroch holo': RecordPeriods.yesterday,
        'spending last week': RecordPeriods.lastWeek,
        'গত সপ্তাহে কত খরচ': RecordPeriods.lastWeek,
        'how much did i spend in october': 'month:2026-10',
        'অক্টোবরে কত খরচ হয়েছে': 'month:2026-10',
        'october e koto khoroch': 'month:2026-10',
        'how much did i spend in march': 'month:2026-03',
        'how much did i spend in december': RecordPeriods.thisMonth,
        'how much did i spend in november': RecordPeriods.lastMonth,
        'how much did i spend in may': 'month:2026-05',
        'how much did i spend this month': RecordPeriods.thisMonth,
      };
      for (final e in cases.entries) {
        expect(recordPeriod(e.key, _now), e.value, reason: e.key);
      }
    });

    test('"may" as a verb and everyday words are not months', () {
      for (final s in ['may i know my expenses', 'how much did i spend', 'jan koto khoroch', 'mar khaisi koto khoroch']) {
        expect(recordPeriod(s, _now), isNull, reason: s);
      }
    });

    test('"how much did I spend last month / yesterday" never asks for this month', () {
      for (final s in [
        'how much did i spend last month', 'how much did I spend yesterday', 'গত মাসে কত খরচ হয়েছে', 'gotomashe koto khoroch holo',
        'গতকাল কত টাকা খরচ হলো', 'gotokal koto khoroch korlam', 'what did i spend last week', 'biggest expense last month',
        'last month er income koto',
      ]) {
        final call = routeCommand(s, _now);
        expect(call?.id, Tools.queryRecords, reason: s);
        expect(call!.args['period'], isNotNull, reason: '$s → ${call.args}');
        expect(call.args['period'], isNot(RecordPeriods.thisMonth), reason: s);
      }
    });

    test('questions without a period keep their old meaning', () {
      expect(routeCommand('how much did i spend this month', _now)!.args, {'what': RecordQueries.spentMonth});
      expect(routeCommand('how much did i spend today', _now)!.args, {'what': RecordQueries.spentToday});
      expect(routeCommand('koto khoroch holo ei soptahe', _now)!.args['what'], RecordQueries.spentWeek);
      expect(routeCommand('what was my biggest expense?', _now)!.args, {'what': RecordQueries.biggestExpense});
    });

    test('a category is kept for spending: "how much did I spend on food last month"', () {
      final c = routeCommand('how much did i spend on food last month', _now)!;
      expect(c.args, {'what': RecordQueries.spentMonth, 'period': RecordPeriods.lastMonth, 'category': 'food'});
    });
  });

  group('ranges in Dhaka time', () {
    test('month and year boundaries, records exactly at midnight', () {
      final last = periodRange(RecordPeriods.lastMonth, _now)!;
      expect(last.contains(_d(2026, 11, 1, 0, 0)), isTrue);
      expect(last.contains(_d(2026, 11, 30, 23, 59)), isTrue);
      expect(last.contains(_d(2026, 12, 1, 0, 0)), isFalse, reason: 'midnight 1 Dec is December');
      final jan = periodRange('month:2026-01', _now)!;
      expect(jan.contains(_d(2026, 1, 1, 0, 0)), isTrue);
      expect(jan.contains(_d(2025, 12, 31, 23, 59)), isFalse);
      final y = periodRange(RecordPeriods.yesterday, _now)!;
      expect(y.contains(_d(2026, 12, 15, 0, 0)), isTrue);
      expect(y.contains(_d(2026, 12, 16, 0, 0)), isFalse);
    });

    test('weeks start on Saturday', () {
      final w = periodRange(RecordPeriods.thisWeek, _now)!;
      expect(DhakaTime.isoDate(w.from), '2026-12-12');
      final lw = periodRange(RecordPeriods.lastWeek, _now)!;
      expect(DhakaTime.isoDate(lw.from), '2026-12-05');
      expect(DhakaTime.isoDate(lw.to), '2026-12-12');
    });

    test('January asks for last December in the right year', () {
      final jan = DhakaTime.at(2027, 1, 5, 10);
      expect(recordPeriod('how much did i spend last month', jan), RecordPeriods.lastMonth);
      expect(DhakaTime.isoDate(periodRange(RecordPeriods.lastMonth, jan)!.from), '2026-12-01');
      expect(recordPeriod('how much did i spend in december', jan), RecordPeriods.lastMonth);
      expect(recordPeriod('how much did i spend in october', jan), 'month:2026-10');
    });

    test('more than 12 months back, or the future, has no range', () {
      expect(periodRange('month:2025-11', _now), isNull);
      expect(periodRange('month:2025-12', _now), isNotNull, reason: '12 months back is allowed');
      expect(periodRange('month:2027-01', _now), isNull);
      expect(periodRange('last_year', _now), isNull);
    });
  });

  group('answers', () {
    Future<String> ask(Map<String, Object> args, [String lang = 'en']) async {
      final r = await (await _executor()).run(ToolCall(Tools.queryRecords, args, lang: lang), _NoUi());
      return r.message;
    }

    test('the total equals a direct sum for each period, and names the period', () async {
      final cases = <String, (int, String)>{
        RecordPeriods.lastMonth: (_sum((e) => e.spentAt.month == 11 && e.spentAt.year == 2026), 'In November'),
        RecordPeriods.yesterday: (_sum((e) => DhakaTime.isoDate(e.spentAt) == '2026-12-15'), 'Yesterday'),
        RecordPeriods.lastWeek: (_sum((e) => const {'2026-12-05', '2026-12-06', '2026-12-07', '2026-12-08', '2026-12-09', '2026-12-10', '2026-12-11'}.contains(DhakaTime.isoDate(e.spentAt))), 'Last week'),
        'month:2026-10': (70000, 'In October'),
        'month:2026-01': (11100, 'In January'),
        'month:2025-12': (99900, 'In December 2025'),
      };
      for (final c in cases.entries) {
        final text = await ask({'what': RecordQueries.spentMonth, 'period': c.key});
        expect(text, startsWith(c.value.$2), reason: c.key);
        final total = c.value.$1 ~/ 100;
        expect(text, contains('$total'), reason: '${c.key}: $text');
      }
    });

    test('Bangla answers name the month', () async {
      final text = await ask({'what': RecordQueries.spentMonth, 'period': RecordPeriods.lastMonth}, 'bn');
      expect(text, startsWith('নভেম্বর'));
      expect(text, contains('৫০০'));
    });

    test('a category is summed alone', () async {
      final text = await ask({'what': RecordQueries.spentMonth, 'period': RecordPeriods.lastMonth, 'category': 'food'});
      expect(text, 'In November you recorded ৳50 on food (1 entry).');
    });

    test('an empty period says so, never another period', () async {
      final text = await ask({'what': RecordQueries.spentMonth, 'period': 'month:2026-07'});
      expect(text, 'No expenses recorded in July.');
    });

    test('biggest expense and income for a period', () async {
      expect(await ask({'what': RecordQueries.biggestExpense, 'period': RecordPeriods.lastMonth}), contains('৳450'));
      expect(await ask({'what': RecordQueries.incomeMonth, 'period': RecordPeriods.lastMonth}), 'In November you recorded ৳30,000 in income (1 entry).');
    });

    test('a period older than 12 months is declined', () async {
      final r = await (await _executor()).run(const ToolCall(Tools.queryRecords, {'what': RecordQueries.spentMonth, 'period': 'month:2025-11'}, lang: 'en'), _NoUi());
      expect(r.ok, isFalse);
      expect(r.message, 'I can only look back 12 months.');
    });

    test('without a period reader, an old period is declined instead of guessed', () async {
      final r = await (await _executor(period: null)).run(const ToolCall(Tools.queryRecords, {'what': RecordQueries.spentMonth, 'period': 'month:2026-10'}, lang: 'en'), _NoUi());
      expect(r.ok, isFalse);
      final recent = await (await _executor(period: null)).run(const ToolCall(Tools.queryRecords, {'what': RecordQueries.spentMonth, 'period': RecordPeriods.lastMonth}, lang: 'en'), _NoUi());
      expect(recent.message, startsWith('In November'), reason: 'the snapshot covers last month');
    });

    test('the registry rejects malformed periods and categories', () {
      for (final bad in [
        {'what': RecordQueries.spentMonth, 'period': 'last_year'},
        {'what': RecordQueries.spentMonth, 'period': 'month:2026-13'},
        {'what': RecordQueries.spentMonth, 'category': 'rent'},
      ]) {
        expect(() => toolRegistry.validate(ToolCall(Tools.queryRecords, bad)), throwsA(isA<ToolValidationError>()), reason: '$bad');
      }
    });

    test('the category list matches ExpenseCategory', () {
      expect(expenseCategoryWires, {for (final c in ExpenseCategory.values) c.wire});
    });
  });

  test('read from the guest database: totals match the rows, nothing is written', () async {
    final db = BoloDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DriftRecordsRepository(db, ownerScope: 'device:test', deviceId: 'test', clock: () => _now);
    final finance = LocalFinance(db, ownerScope: 'device:test', deviceId: 'test', clock: () => _now);
    for (final e in _expenses) {
      await repo.saveExpense(e);
    }
    await finance.addIncome(_incomes.first);
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      clockProvider.overrideWithValue(() => _now),
      recordsRepositoryProvider.overrideWithValue(repo),
      localFinanceProvider.overrideWithValue(finance),
    ]);
    addTearDown(c.dispose);
    final before = await db.select(db.expenses).get();
    for (final p in [RecordPeriods.lastMonth, RecordPeriods.yesterday, 'month:2026-01', 'month:2025-12']) {
      final range = periodRange(p, _now)!;
      final read = await c.read(periodReaderProvider)(range.from, range.to);
      final rows = before.where((r) => !DateTime.fromMillisecondsSinceEpoch(r.spentAt).isBefore(range.from) && DateTime.fromMillisecondsSinceEpoch(r.spentAt).isBefore(range.to));
      expect(read.expenses.fold(0, (a, e) => a + e.amountPoisha), rows.fold(0, (a, r) => a + r.amountMinor), reason: p);
    }
    final income = await c.read(periodReaderProvider)(periodRange(RecordPeriods.lastMonth, _now)!.from, periodRange(RecordPeriods.lastMonth, _now)!.to);
    expect(income.incomes.single.amountPoisha, 3000000);
    final after = await db.select(db.expenses).get();
    expect(after.map((r) => r.rev), before.map((r) => r.rev), reason: 'read-only');
  });
}

class _NoUi implements ToolUi {
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
