// v1.9.2: days, times, meaning and honest saving.
import 'dart:convert';
import 'dart:io';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/assistant/conversation/follow_up.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_phrases.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/date_words.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:bolo_app/features/money/local_finance.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/records/records_repository.dart';
import 'package:bolo_app/features/reminders/notification_privacy.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

final _now = DhakaTime.at(2026, 12, 30, 14, 15);

class _RefusingScheduler extends NoopReminderScheduler {
  _RefusingScheduler({this.throws = false});
  final bool throws;
  @override
  Future<bool> scheduleReminder(Reminder r) async => throws ? throw StateError('no alarms') : false;
}

class _BrokenHistory implements LocalFinance {
  @override
  Future<String> addPayment({required String ledgerId, required LedgerDirection direction, required int amountPoisha, required bool settled}) => throw StateError('disk full');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<ProviderContainer> _container() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    clockProvider.overrideWithValue(() => _now),
  ]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('bn');
  });

  group('practice set', () {
    final cases = (jsonDecode(File('test/fixtures/understanding_dev.json').readAsStringSync())['cases'] as List).cast<Map<String, dynamic>>();
    for (final c in cases) {
      test(c['text'] as String, () {
        final text = prepareTranscript(c['text'] as String).text;
        final call = routeCommand(text, _now);
        if (c['tool'] != null) {
          expect(call?.id, c['tool']);
          expect(call?.args.values, contains(c['arg']));
          return;
        }
        expect(call, isNull);
        final p = parseOnDevice(text, _now);
        for (final k in ['intent', 'date', 'time', 'title', 'amount', 'person', 'repeat', 'ambiguity']) {
          if (c.containsKey(k)) expect(p[k], c[k], reason: k);
        }
        if (c['note'] == true) expect(p['clarification'], isNotNull, reason: 'the card must say what was assumed');
      });
    }
  });

  test('English number words are money after "spent", and stay words elsewhere', () {
    for (final (said, amount) in [('spent two hundred fifty on lunch', 250), ('I paid one thousand two hundred for shoes', 1200), ('spent two hundred and fifty taka on lunch', 250)]) {
      final p = parseOnDevice(prepareTranscript(said).text, _now);
      expect((p['intent'], p['amount']), ('add_expense', amount), reason: said);
    }
    expect(prepareTranscript('read one hundred years of solitude').text, 'read one hundred years of solitude');
  });

  test('notification text is hidden only when the user wants it', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(HideNotificationText.replacement(prefs), isNull);
    await prefs.setBool(HideNotificationText.prefsKey, true);
    expect(HideNotificationText.replacement(prefs), isNotEmpty);
  });

  group('days', () {
    test('every weekday name is a future day for plans and a past one for spending', () {
      for (final d in ['sombar', 'মঙ্গলবার', 'wednesday', 'brihospotibar', 'শুক্রবার', 'saturday', 'রবিবার']) {
        expect(weekdayDate(d, _now)!.compareTo('2026-12-30'), greaterThanOrEqualTo(0), reason: d);
        expect(weekdayDate(d, _now, past: true)!.compareTo('2026-12-30'), lessThanOrEqualTo(0), reason: d);
      }
    });
    test('dates that passed move to next year; impossible ones are reported, not replaced', () {
      expect(calendarDate('10 march', _now).iso, '2027-03-10');
      expect(calendarDate('march 10, 2028', _now).iso, '2028-03-10');
      expect(calendarDate('10 march', _now, past: true).iso, '2026-03-10');
      expect(calendarDate('31 february', _now), (found: true, iso: null));
      expect(calendarDate('31 tarikh', DhakaTime.at(2027, 2, 3)).iso, '2027-03-31');
      expect(calendarDate('lunch 250 taka', _now).found, isFalse);
    });
    test('a chat reply exists for "don\'t remind me" in both languages', () {
      expect(chatKinds, contains('reminder_negated'));
      expect(const ToolPhrases('en').chat('reminder_negated', _now), contains("won't"));
      expect(const ToolPhrases('bn').chat('reminder_negated', _now), contains('দিচ্ছি না'));
    });
    test('tomorrow\'s plan holds tomorrow only', () {
      final s = RecordsSnapshot(
        reminders: [
          Reminder(id: 'a', title: 'today', remindAt: DhakaTime.at(2026, 12, 30, 18)),
          Reminder(id: 'b', title: 'dentist', remindAt: DhakaTime.at(2026, 12, 31, 10)),
          Reminder(id: 'c', title: 'medicine', remindAt: DhakaTime.at(2026, 12, 1, 22), repeat: ReminderRepeat.daily),
        ],
        tasks: [
          TaskItem(id: 'd', title: 'rent', dueAt: DhakaTime.at(2026, 12, 31, 18)),
          TaskItem(id: 'e', title: 'later', dueAt: DhakaTime.at(2027, 1, 1, 9)),
        ],
      );
      final a = answerRecordQuery(RecordQueries.tomorrowPlan, s, _now, 'en');
      expect(a, allOf(contains('dentist'), contains('medicine'), contains('rent')));
      expect(a, allOf(isNot(contains('today')), isNot(contains('later'))));
      expect(answerRecordQuery(RecordQueries.tomorrowPlan, const RecordsSnapshot(), _now, 'en'), 'Nothing is planned for tomorrow in Bolo.');
    });
  });

  group('conversation', () {
    test('"remind me tomorrow at 8" asks what about, then keeps the time', () async {
      final c = await _container();
      final ctl = c.read(captureControllerProvider.notifier);
      CaptureState cap() => c.read(captureControllerProvider);
      await ctl.submit('Remind me tomorrow at 8 in the morning.', source: RecordSource.voice);
      expect(cap().recordQuestion?.slot, RecordSlot.what);
      expect(cap().proposalSerial, 0);
      await ctl.submit('pay the rent', source: RecordSource.voice);
      expect(cap().proposal?.title, 'pay the rent');
      expect((cap().proposal?.date, cap().proposal?.time), ('2026-12-31', '08:00'));
    });

    test('a new request instead of an answer drops the draft for good', () async {
      final c = await _container();
      final ctl = c.read(captureControllerProvider.notifier);
      await ctl.submit('Remind me tomorrow at 8 in the morning.', source: RecordSource.voice);
      await ctl.submit('battery koto ache', source: RecordSource.voice);
      expect(c.read(captureControllerProvider).toolCall?.id, Tools.deviceStatus);
      expect(c.read(captureControllerProvider).recordQuestion, isNull);
      await ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.read(captureControllerProvider).proposal?.intent, isNot(CommandIntent.createReminder));
    });

    for (final (answer, intent) in [
      ('yes, he will pay it back', CommandIntent.addReceivable),
      ('হ্যাঁ ফেরত দেবে', CommandIntent.addReceivable),
      ('না', CommandIntent.addExpense),
      ('khoroch', CommandIntent.addExpense),
      ('cancel', CommandIntent.addLedger),
    ]) {
      test('money given: "$answer" → ${intent.name}', () async {
        final c = await _container();
        final ctl = c.read(captureControllerProvider.notifier);
        await ctl.submit('Kamal ke 500 taka diyechilam', source: RecordSource.voice);
        expect(c.read(captureControllerProvider).recordQuestion?.slot, RecordSlot.loan);
        await ctl.submit(answer, source: RecordSource.voice);
        final p = c.read(captureControllerProvider).proposal!;
        expect(p.intent, intent);
        expect(p.amountPoisha, 50000);
      });
    }

    test('typed: the card opens and the user must choose loan or spending', () async {
      final c = await _container();
      await c.read(captureControllerProvider.notifier).submit('Kamal ke 500 taka diyechilam', source: RecordSource.text);
      final p = c.read(captureControllerProvider).proposal!;
      expect(validateDraft(p, _now), contains(DraftProblem.missingDirection));
      expect(p.clarification, isNotNull);
    });

    test('a correction also moves the day, and the assumption note goes away', () async {
      final c = await _container();
      final ctl = c.read(captureControllerProvider.notifier);
      await ctl.submit('remind me on 5 January to pay rent', source: RecordSource.text);
      expect(c.read(captureControllerProvider).proposal?.clarification, isNotNull);
      await ctl.submit('no, make it 7 pm', source: RecordSource.voice);
      final p = c.read(captureControllerProvider).proposal!;
      expect((p.date, p.time, p.clarification), ('2027-01-05', '19:00', null));
    });
  });

  group('honest saving', () {
    CommandSaver saver(FakeRecordsRepository repo, ReminderScheduler s, {LocalFinance? finance}) =>
        CommandSaver(repo: repo, scheduler: s, now: () => _now, unlockCheck: () async => true, finance: finance);
    const reminder = ParsedCommand(intent: CommandIntent.createReminder, title: 'rent', date: '2026-12-31', time: '10:00');

    test('an alarm Android refuses is reported, the reminder is kept', () async {
      for (final throws in [false, true]) {
        final repo = FakeRecordsRepository();
        final r = await saver(repo, _RefusingScheduler(throws: throws)).save(reminder, userConfirmed: true);
        expect(r.problem, SaveProblem.alarmNotSet);
        expect(repo.reminders, hasLength(1));
      }
      expect((await saver(FakeRecordsRepository(), NoopReminderScheduler()).save(reminder, userConfirmed: true)).problem, isNull);
    });

    test('the same card saved twice is one record', () async {
      final repo = FakeRecordsRepository();
      final s = saver(repo, NoopReminderScheduler());
      final id = s.newRecordId();
      const expense = ParsedCommand(intent: CommandIntent.addExpense, title: 'lunch', amountPoisha: 25000);
      await s.save(expense, userConfirmed: true, recordId: id);
      await s.save(expense, userConfirmed: true, recordId: id);
      expect(repo.expenses, hasLength(1));
    });

    test('a payment whose history fails is not reported as unsaved', () async {
      final repo = FakeRecordsRepository();
      repo.ledger['x'] = const LedgerEntry(id: 'x', direction: LedgerDirection.receivable, person: 'Kamal', amountPoisha: 50000);
      final r = await saver(repo, NoopReminderScheduler(), finance: _BrokenHistory())
          .save(const ParsedCommand(intent: CommandIntent.settleLedger, person: 'Kamal', amountPoisha: 20000), userConfirmed: true, settleEntryId: 'x');
      expect(r.collection, Collections.ledger);
      expect(r.problem, SaveProblem.historyNotSaved);
      expect(repo.ledger['x']!.amountPoisha, 30000);
    });
  });
}
