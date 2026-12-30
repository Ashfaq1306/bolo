// Regression tests for the approved v1.3 hardening (docs/14 § 14.11):
// F1/F1b (lock screen), F3/F5 (fail-closed unlock at the execution layer),
// F7 (repeating reminders), F9 (question expiry), F10 (bounded listening).
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/assistant/unlock_gate.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/records/records_repository.dart';
import 'package:bolo_app/features/reminders/reminder_occurrence.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/summary/daily_summary.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

/// A bridge whose lock answers can be scripted, including failures.
class _LockBridge extends FakeDeviceBridge {
  _LockBridge({this.lockedAnswer, this.unlockAnswer, this.unlocksOnRequest = false});
  Future<bool> Function()? lockedAnswer;
  Future<bool> Function()? unlockAnswer;
  bool unlocksOnRequest;
  int unlockRequests = 0;

  @override
  Future<bool> isLocked() => lockedAnswer != null ? lockedAnswer!() : Future.value(locked);

  @override
  Future<bool> requestUnlock() async {
    unlockRequests++;
    if (unlockAnswer != null) return unlockAnswer!();
    if (unlocksOnRequest) locked = false;
    return !locked;
  }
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

class _Speech implements SpeechService {
  _Speech({this.initFails = false});
  final bool initFails;
  final _c = StreamController<SpeechState>.broadcast();
  @override
  Stream<SpeechState> get states => _c.stream;
  @override
  SpeechFailure? get initFailure => initFails ? SpeechFailure.permissionDenied : null;
  @override
  Future<bool> init() async => !initFails;
  @override
  Future<List<String>> localeIds() async => const ['bn_BD'];
  @override
  Future<void> start({required String localeId}) async => _c.add(const SpeechState(listening: true));
  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
  @override
  Future<SpeechDiagnostics> diagnostics() => throw UnimplementedError();
  @override
  void dispose() {}
}

// Monday 2026-11-30, 10:00 in Dhaka.
var _now = DateTime.utc(2026, 11, 30, 4, 0);
DateTime _dhaka(int day, int hour, [int month = 11, int minute = 0]) => DhakaTime.at(2026, month, day, hour, minute);

Future<ProviderContainer> _container({bool micFails = false}) async {
  _now = DateTime.utc(2026, 11, 30, 4, 0);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => _now),
      deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
      speechServiceProvider.overrideWithValue(_Speech(initFails: micFails)),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

extension on ProviderContainer {
  CaptureController get ctl => read(captureControllerProvider.notifier);
  CaptureState get cap => read(captureControllerProvider);
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('F3: unlock checks fail closed', () {
    test('a clear answer is used as it is', () async {
      expect(await deviceUnlocked(_LockBridge()..locked = false), isTrue);
      expect(await deviceUnlocked(_LockBridge()..locked = true), isFalse);
    });

    test('an error or a hang counts as locked', () async {
      expect(await deviceUnlocked(_LockBridge(lockedAnswer: () => Future.error(StateError('channel')))), isFalse);
      expect(await deviceUnlocked(_LockBridge(lockedAnswer: () => Completer<bool>().future), timeout: const Duration(milliseconds: 20)), isFalse);
    });

    test('the Android bridge says "locked" when Android cannot answer', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      // No platform handler in tests: the call fails like a broken channel.
      expect(await ChannelDeviceBridge().isLocked(), isTrue);
      expect(await deviceUnlocked(ChannelDeviceBridge()), isFalse);
    });

    test('asking to unlock: only a verified unlock counts', () async {
      expect(await ensureUnlocked(_LockBridge()..locked = false), isTrue);
      final refuses = _LockBridge()..locked = true;
      expect(await ensureUnlocked(refuses), isFalse);
      expect(refuses.unlockRequests, 1);
      // Android says "dismissed", but the keyguard is still up: locked.
      expect(await ensureUnlocked(_LockBridge(unlockAnswer: () async => true)..locked = true), isFalse);
      expect(await ensureUnlocked(_LockBridge(unlockAnswer: () => Future.error(StateError('x')))..locked = true), isFalse);
      expect(await ensureUnlocked(_LockBridge(unlocksOnRequest: true)..locked = true), isTrue);
    });
  });

  group('F5: the executor enforces needsUnlock itself', () {
    late ContactAliasStore aliases;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      aliases = ContactAliasStore(await SharedPreferences.getInstance());
    });

    test('a record question is refused while locked, and the records are never read', () async {
      var reads = 0;
      final executor = ToolExecutor(
        bridge: FakeToolBridge(),
        aliases: aliases,
        records: () async {
          reads++;
          return const RecordsSnapshot();
        },
        unlockCheck: () async => false,
        clock: () => _now,
      );
      final r = await executor.run(const ToolCall(Tools.queryRecords, {'what': RecordQueries.spentMonth}, lang: 'en'), _NoUi());
      expect(r.status, ToolStatus.needsUser);
      expect(r.message, 'Please unlock the phone first.');
      expect(reads, 0);
    });

    test('an error in the check counts as locked; Android is never asked to act', () async {
      final bridge = FakeToolBridge({'webSearch': (_) => 'search'});
      final executor = ToolExecutor(bridge: bridge, aliases: aliases, unlockCheck: () => Future.error(StateError('x')), clock: () => _now);
      final r = await executor.run(const ToolCall(Tools.webSearch, {'query': 'private words'}, lang: 'en'), _NoUi());
      expect(r.status, ToolStatus.needsUser);
      expect(bridge.calls, isEmpty);
    });

    test('tools that need no unlock still work on a locked phone', () async {
      final executor = ToolExecutor(bridge: FakeToolBridge(), aliases: aliases, unlockCheck: () async => false, clock: () => _now);
      final r = await executor.run(const ToolCall(Tools.chat, {'kind': 'greeting'}, lang: 'en'), _NoUi());
      expect(r.status, ToolStatus.done);
    });

    test('a refused call does not trip the duplicate guard after unlocking', () async {
      var unlocked = false;
      final executor = ToolExecutor(
        bridge: FakeToolBridge(),
        aliases: aliases,
        records: () async => const RecordsSnapshot(),
        unlockCheck: () async => unlocked,
        clock: () => _now,
      );
      const call = ToolCall(Tools.queryRecords, {'what': RecordQueries.tasks}, lang: 'en');
      expect((await executor.run(call, _NoUi())).status, ToolStatus.needsUser);
      unlocked = true;
      expect((await executor.run(call, _NoUi())).status, ToolStatus.done);
    });
  });

  group('F1b: records are never written while locked', () {
    final now = DhakaTime.at(2026, 11, 19, 20, 15);
    const expense = ParsedCommand(intent: CommandIntent.addExpense, amountPoisha: 35000, title: 'lunch');

    test('save and undo refuse on a locked phone (or an unknown state); nothing is written', () async {
      for (final check in <Future<bool> Function()>[() async => false, () => Future.error(StateError('x'))]) {
        final repo = FakeRecordsRepository();
        final saver = CommandSaver(repo: repo, scheduler: NoopReminderScheduler(), now: () => now, unlockCheck: check);
        await expectLater(saver.save(expense, userConfirmed: true), throwsA(isA<DeviceLocked>()));
        await expectLater(saver.undo(const SaveResult(Collections.tasks, 't1')), throwsA(isA<DeviceLocked>()));
        expect(repo.expenses, isEmpty);
      }
    });

    test('financial confirmation is still required first (the existing boundary)', () async {
      final saver = CommandSaver(repo: FakeRecordsRepository(), scheduler: NoopReminderScheduler(), now: () => now, unlockCheck: () async => true);
      await expectLater(saver.save(expense, userConfirmed: false), throwsA(isA<FinancialConfirmationRequired>()));
    });

    Widget app(Widget child, List overrides) => ProviderScope(
      overrides: [...overrides.cast()],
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
        home: Scaffold(body: child),
      ),
    );

    testWidgets('no card is shown over the lock screen when the user does not unlock', (tester) async {
      bool? result;
      await tester.pumpWidget(
        app(
          Consumer(
            builder: (context, ref, _) =>
                TextButton(onPressed: () async => result = await showConfirmationSheet(context, ref, expense), child: const Text('open')),
          ),
          [deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()..locked = true)],
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
      expect(find.byType(ConfirmationSheet), findsNothing);
      expect(find.text('lunch'), findsNothing);
      expect(find.text(lookupAppLocalizations(const Locale('en')).needUnlock), findsOneWidget);
    });

    testWidgets('a card shown anyway cannot save while locked', (tester) async {
      final repo = FakeRecordsRepository();
      final scheduler = NoopReminderScheduler();
      await tester.pumpWidget(
        app(const ConfirmationSheet(proposal: expense), [
          clockProvider.overrideWithValue(() => now),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          commandSaverProvider.overrideWithValue(CommandSaver(repo: repo, scheduler: scheduler, now: () => now, unlockCheck: () async => false)),
          openLedgerProvider.overrideWith((ref) => Stream.value(const <LedgerEntry>[])),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(repo.expenses, isEmpty);
      expect(find.text(lookupAppLocalizations(const Locale('en')).needUnlock), findsOneWidget);
    });
  });

  group('F1: nothing private is spoken while locked; locked sessions start clean', () {
    final l = lookupAppLocalizations(const Locale('en'));
    const reminder = ParsedCommand(intent: CommandIntent.createReminder, title: 'call Dr. Karim about my test', date: '2026-12-01', time: '10:00');

    test('locked: only the generic unlock sentence, never the record', () async {
      final gate = await announceProposal(() => ensureUnlocked(_LockBridge()..locked = true), reminder, l, 'en');
      expect(gate.unlocked, isFalse);
      expect(gate.speech, l.needUnlock);
      expect(gate.speech, isNot(contains('Karim')));
      final unknown = await announceProposal(() => ensureUnlocked(_LockBridge(lockedAnswer: () => Future.error(StateError('x')))), reminder, l, 'en');
      expect(unknown.unlocked, isFalse, reason: 'unknown state = locked');
    });

    test('unlocked: the summary is said as before', () async {
      final gate = await announceProposal(() => ensureUnlocked(_LockBridge()..locked = false), reminder, l, 'en');
      expect(gate.unlocked, isTrue);
      expect(gate.speech, isNot(l.needUnlock));
    });

    test('a locked wake session gets no earlier card, question or conversation', () async {
      final c = await _container();
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      expect(c.cap.recordQuestion, isNotNull);
      // What HomeShell._onWake does for a locked session:
      c.read(conversationProvider.notifier).clear();
      c.ctl.resetConversation();
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.pending, isNull);
      expect(c.cap.transcript, isEmpty);
      expect(c.read(conversationProvider).turns, isEmpty);
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder), reason: "the owner's card can't be reached");
    });
  });

  group('F9: open questions expire and never swallow unrelated requests', () {
    test('an expired record question lets the next request through', () async {
      final c = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      expect(c.cap.recordQuestion, isNotNull);
      _now = _now.add(questionExpiry + const Duration(seconds: 1));
      await c.ctl.submit('torch jalao', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.flashlight);
      expect(c.cap.recordQuestion, isNull);
    });

    test('within the time limit it is still answered', () async {
      final c = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      _now = _now.add(questionExpiry - const Duration(seconds: 5));
      await c.ctl.submit('Friday', source: RecordSource.voice);
      expect(c.cap.proposal?.date, '2026-12-04');
    });

    test('an expired tool question lets the next request through', () async {
      final c = await _container();
      await c.ctl.submit('message dao', source: RecordSource.voice);
      c.ctl.ask(c.cap.toolCall!, 'person');
      _now = _now.add(questionExpiry + const Duration(seconds: 1));
      await c.ctl.submit('lunch 250 taka', source: RecordSource.text);
      expect(c.cap.pending, isNull);
      expect(c.cap.proposal?.amountPoisha, 25000, reason: 'a new expense, not the message text');
    });

    test('if the mic cannot start, questions are dropped (the record draft becomes a card)', () async {
      final c = await _container(micFails: true);
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      await c.ctl.toggleListening();
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.proposal?.intent, CommandIntent.createTask, reason: 'the draft is not lost');
      expect(c.cap.message, CaptureMessage.micPermission);
      await c.ctl.submit('torch jalao', source: RecordSource.text);
      expect(c.cap.toolCall?.id, Tools.flashlight, reason: 'not taken as a due date');

      await c.ctl.submit('message dao', source: RecordSource.text);
      c.ctl.ask(c.cap.toolCall!, 'person');
      await c.ctl.toggleListening();
      expect(c.cap.pending, isNull);
    });

    test('each question is asked at most twice', () async {
      final c = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      await c.ctl.submit('hmm', source: RecordSource.voice);
      expect(c.cap.recordQuestion?.attempts, 1);
      await c.ctl.submit('hmm again', source: RecordSource.voice);
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.questionSerial, 2, reason: 'asked twice, never a third time');
    });
  });

  group('F10: bounded listening', () {
    test('two "didn\'t understand" answers in a row stop the follow-up listening', () {
      final b = FollowUpBudget();
      expect(b.next(unclear: true), isTrue);
      expect(b.next(unclear: true), isFalse);
    });

    test('a clear answer in between resets the unclear streak', () {
      final b = FollowUpBudget();
      expect(b.next(unclear: true), isTrue);
      expect(b.next(unclear: false), isTrue);
      expect(b.next(unclear: true), isTrue);
    });

    test('at most maxAutoTurns automatic re-listens, then a fresh start is needed', () {
      final b = FollowUpBudget();
      for (var i = 0; i < FollowUpBudget.maxAutoTurns; i++) {
        expect(b.next(unclear: false), isTrue);
      }
      expect(b.next(unclear: false), isFalse);
      b.reset();
      expect(b.next(unclear: false), isTrue);
    });

    test('the controller resets the budget only when the user starts listening', () async {
      final c = await _container();
      for (var i = 0; i < FollowUpBudget.maxAutoTurns; i++) {
        expect(c.ctl.allowFollowUp(unclear: false), isTrue);
      }
      await c.ctl.toggleListening(followUp: true); // Bolo listening by itself
      await c.ctl.cancelListening();
      expect(c.ctl.allowFollowUp(unclear: false), isFalse);
      await c.ctl.toggleListening(); // the user tapped the robot
      await c.ctl.cancelListening();
      expect(c.ctl.allowFollowUp(unclear: false), isTrue);
    });
  });

  group('F7: repeating reminders', () {
    final daily = Reminder(id: 'd', title: 'medicine', remindAt: _dhaka(27, 8), repeat: ReminderRepeat.daily);
    final weekly = Reminder(id: 'w', title: 'team call', remindAt: _dhaka(23, 18), repeat: ReminderRepeat.weekly); // a Monday
    final weeklyOther = Reminder(id: 'w2', title: 'market', remindAt: _dhaka(25, 17), repeat: ReminderRepeat.weekly); // a Wednesday
    final once = Reminder(id: 'o', title: 'dentist', remindAt: _dhaka(30, 15));
    final future = Reminder(id: 'f', title: 'starts later', remindAt: _dhaka(3, 9, 12), repeat: ReminderRepeat.daily);

    test('which day a reminder rings', () {
      expect(occurrenceOn(daily, _now), _dhaka(30, 8));
      expect(occurrenceOn(weekly, _now), _dhaka(30, 18));
      expect(occurrenceOn(weeklyOther, _now), isNull);
      expect(occurrenceOn(once, _now), _dhaka(30, 15));
      expect(occurrenceOn(future, _now), isNull, reason: 'not before its first time');
    });

    test('when it rings next', () {
      expect(nextOccurrence(daily, _now), _dhaka(1, 8, 12), reason: "today's 8:00 has passed");
      expect(nextOccurrence(weekly, _now), _dhaka(30, 18));
      expect(nextOccurrence(weeklyOther, _now), _dhaka(2, 17, 12));
      expect(nextOccurrence(future, _now), _dhaka(3, 9, 12));
      expect(nextOccurrence(Reminder(id: 'p', title: 'past', remindAt: _dhaka(29, 9)), _now), isNull);
    });

    test('record questions and the daily summary include repeating reminders', () {
      final s = RecordsSnapshot(reminders: [daily, weekly, weeklyOther, once]);
      final plan = answerRecordQuery(RecordQueries.todayPlan, s, _now, 'en');
      expect(plan, allOf(contains('medicine'), contains('team call'), contains('dentist')));
      expect(plan, isNot(contains('market')));
      expect(plan.indexOf('medicine'), lessThan(plan.indexOf('dentist')), reason: 'in time order: 8:00 before 15:00');

      final upcoming = answerRecordQuery(RecordQueries.reminders, s, _now, 'en');
      // In time order: dentist 15:00, team call 18:00, medicine tomorrow 8:00; market (Wed) is the 4th.
      expect(upcoming, allOf(contains('medicine'), contains('1 more')));
      expect(answerRecordQuery(RecordQueries.reminders, RecordsSnapshot(reminders: [weeklyOther]), _now, 'en'), contains('market'));

      final summary = DailySummary.compute(now: _now, reminders: s.reminders, tasks: const [], monthExpenses: const [], openLedger: const []);
      expect(summary.remindersToday.map((r) => r.title), containsAll(['medicine', 'team call', 'dentist']));
      expect(summary.remindersToday.map((r) => r.title), isNot(contains('market')));
    });

    test('an empty day is still said honestly', () {
      final s = RecordsSnapshot(reminders: [weeklyOther]);
      expect(answerRecordQuery(RecordQueries.todayPlan, s, _now, 'en'), 'Nothing is planned for today in Bolo.');
    });
  });
}
