// v1.9: docs/20 § 20.12 Phase 3 (follow-ups, corrections, changing your
// mind, new conversation) and Phase 4 (typed AI turns, error classes, the
// lock boundary). No AI provider is connected: fakes stand in for one.
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/assistant/conversation/cloud_conversational_ai.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/conversation/conversational_ai.dart';
import 'package:bolo_app/features/assistant/conversation/follow_up.dart';
import 'package:bolo_app/features/assistant/conversation/query_follow_up.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/records_period.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/assistant/unlock_gate.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/command_service.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Speech implements SpeechService {
  final _c = StreamController<SpeechState>.broadcast();
  @override
  Stream<SpeechState> get states => _c.stream;
  @override
  SpeechFailure? get initFailure => null;
  @override
  Future<bool> init() async => true;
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

class _FakeAi implements ConversationalAi {
  _FakeAi({this.turn = const AiTurn(reply: 'Dhaka is the capital of Bangladesh.'), this.error});
  final AiTurn turn;
  final Object? error;
  int calls = 0;
  @override
  bool get available => true;
  @override
  Future<AiTurn> respond({required List<ConversationTurn> context, required String text, required String lang}) async {
    calls++;
    if (error != null) throw error!;
    return turn;
  }
}

var _now = DhakaTime.at(2026, 12, 16, 10);

Future<ProviderContainer> _container({List extra = const []}) async {
  _now = DhakaTime.at(2026, 12, 16, 10);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    clockProvider.overrideWithValue(() => _now),
    deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
    speechServiceProvider.overrideWithValue(_Speech()),
    commandServiceProvider.overrideWithValue(OnDeviceCommandService(clock: () => _now)),
    ...extra.cast(),
  ]);
  addTearDown(c.dispose);
  return c;
}

List _ai(ConversationalAi ai, {Future<bool> Function()? unlocked}) => [
      conversationalAiProvider.overrideWithValue(ai),
      aiBackendFlagProvider.overrideWithValue(true),
      registeredUidProvider.overrideWithValue('u1'),
      if (unlocked != null) unlockCheckProvider.overrideWithValue(unlocked),
    ];

extension on ProviderContainer {
  CaptureController get ctl => read(captureControllerProvider.notifier);
  CaptureState get cap => read(captureControllerProvider);
  Future<ToolCall?> say(String text, {RecordSource source = RecordSource.text}) async {
    await ctl.submit(text, source: source);
    return cap.toolCall;
  }
}

void main() {
  setUpAll(DhakaTime.ensureInitialized);

  group('Phase 3: follow-ups to a records question', () {
    test('"what about last month?", "আর গত মাসে?", "ar food e?", "and income?"', () async {
      final c = await _container();
      expect((await c.say('how much did i spend this month?'))!.args, {'what': RecordQueries.spentMonth});
      expect((await c.say('what about last month?'))!.args, {'what': RecordQueries.spentMonth, 'period': RecordPeriods.lastMonth});
      expect((await c.say('ar food e?'))!.args, {'what': RecordQueries.spentMonth, 'period': RecordPeriods.lastMonth, 'category': 'food'});
      expect((await c.say('and income?'))!.args, {'what': RecordQueries.incomeMonth, 'period': RecordPeriods.lastMonth});
      expect((await c.say('আর গত সপ্তাহে?'))!.args, {'what': RecordQueries.incomeMonth, 'period': RecordPeriods.lastWeek});
    });

    test('Bangla: "এই মাসে কত খরচ হলো?" → "আর গত মাসে?"', () async {
      final c = await _container();
      await c.say('এই মাসে কত খরচ হলো?');
      final f = await c.say('আর গত মাসে?');
      expect(f!.id, Tools.queryRecords);
      expect(f.args['period'], RecordPeriods.lastMonth);
      expect(f.lang, 'bn');
    });

    test('without a recent records answer the same phrases are not follow-ups', () async {
      final c = await _container();
      final f = await c.say('what about last month?');
      expect(f?.id, isNot(Tools.queryRecords));
    });

    test('the frame expires with the conversation (5 minutes idle)', () async {
      final c = await _container();
      await c.say('how much did i spend this month?');
      _now = _now.add(const Duration(minutes: 6));
      expect((await c.say('and last month?'))?.id, isNot(Tools.queryRecords));
    });

    test('other requests after a records answer stay new requests', () async {
      final c = await _container();
      await c.say('how much did i spend this month?');
      expect((await c.say('what about the weather?'))?.id, isNot(Tools.queryRecords));
      await c.say('how much did i spend this month?');
      final expense = await c.ctl.submit('and lunch 250 taka', source: RecordSource.text).then((_) => c.cap.proposal);
      expect(expense?.intent, CommandIntent.addExpense, reason: 'an amount is a new record');
    });

    test('the frame holds only the kind, period and category', () async {
      final c = await _container();
      await c.say('how much did i spend on food last month');
      final f = c.read(conversationProvider).followUpFrame(_now)!;
      expect([f.what, f.period, f.category], [RecordQueries.spentMonth, RecordPeriods.lastMonth, 'food']);
    });

    test('unit: phrases that are not follow-ups', () {
      const frame = QueryFrame(what: RecordQueries.spentMonth);
      for (final s in ['and remind me to call mom', 'what about the weather', 'ar kal sokal 8 tay alarm', 'today\'s tasks', 'aj ki ki kaj ache', 'and play some music']) {
        expect(queryFollowUp(s, frame, _now), isNull, reason: s);
      }
      expect(queryFollowUp('last month?', const QueryFrame(what: RecordQueries.tasks), _now), isNull, reason: 'only totals have periods');
    });
  });

  group('Phase 3: start over', () {
    test('"start over" clears turns, the frame, questions and the last proposal, not records or settings', () async {
      final c = await _container();
      await c.read(contactAliasStoreProvider).remember('ammu', const ContactChoice(name: 'Ammu', phone: '01700000000'));
      await c.say('how much did i spend this month?');
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      expect(c.read(conversationProvider).lastProposal, isNotNull);
      final reply = await c.say('start over');
      expect(reply!.args['kind'], 'new_conversation');
      final ctx = c.read(conversationProvider);
      expect(ctx.lastProposal, isNull);
      expect(ctx.lastQuery, isNull);
      expect(ctx.turns.where((t) => t.role == TurnRole.assistant), isEmpty);
      expect(c.cap.pending, isNull);
      expect(c.cap.recordQuestion, isNull);
      expect(c.read(contactAliasStoreProvider).find('ammu'), isNotNull, reason: 'contact names are kept');
      expect((await c.say('and last month?'))?.id, isNot(Tools.queryRecords));
    });

    test('in Bangla and Banglish, and the button', () async {
      for (final s in ['নতুন করে শুরু', 'notun kore shuru koro', 'new chat', 'Start over.', 'নতুন করে শুরু করো']) {
        expect(isNewConversation(s), isTrue, reason: s);
      }
      for (final s in ['start the timer', 'start over the music', 'notun task', 'new note']) {
        expect(isNewConversation(s), isFalse, reason: s);
      }
      final c = await _container();
      await c.say('how much did i spend this month?');
      c.ctl.startNewConversation();
      expect(c.read(conversationProvider).turns, isEmpty);
      expect(c.read(conversationProvider).lastQuery, isNull);
    });
  });

  group('Phase 3: title and person corrections', () {
    test('"no, call Karim instead" and "no, Karim" change only the open card', () async {
      final c = await _container();
      await c.ctl.submit('Remind me to call Ashfaq tomorrow at 10 AM', source: RecordSource.text);
      final first = c.cap.proposal!;
      await c.ctl.submit('no, call Karim instead', source: RecordSource.text);
      final second = c.cap.proposal!;
      expect(second.title.toLowerCase(), 'call karim');
      expect([second.date, second.time, second.intent], [first.date, first.time, first.intent]);
      await c.ctl.submit('no, Rahim', source: RecordSource.text);
      expect(c.cap.proposal!.title.toLowerCase(), 'call rahim');
    });

    test('after the card is saved nothing changes and no second record appears', () async {
      final c = await _container();
      await c.ctl.submit('Remind me to call Ashfaq tomorrow at 10 AM', source: RecordSource.text);
      final serial = c.cap.proposalSerial;
      c.ctl.proposalClosed(saved: true);
      await c.ctl.submit('no, call Karim instead', source: RecordSource.text);
      expect(c.cap.proposalSerial == serial || c.cap.proposal?.title.toLowerCase() != 'call karim', isTrue);
      expect(c.read(conversationProvider).correctable(_now), isNull);
    });

    test('a debt\'s person changes; its direction and amount never do', () {
      const debt = ParsedCommand(intent: CommandIntent.addReceivable, amountPoisha: 50000, person: 'Karim', title: 'Karim');
      final p = amendTitleOrPerson(debt, 'no, Rahim')!;
      expect([p.intent, p.amountPoisha, p.person], [CommandIntent.addReceivable, 50000, 'Rahim']);
      final bn = amendTitleOrPerson(const ParsedCommand(intent: CommandIntent.addPayable, amountPoisha: 2000, person: 'করিম', title: 'করিম'), 'না, রহিমকে')!;
      expect([bn.intent, bn.person], [CommandIntent.addPayable, 'রহিম']);
      const unclear = ParsedCommand(intent: CommandIntent.addLedger, amountPoisha: 2000, person: 'Karim', title: 'Karim');
      expect(amendTitleOrPerson(unclear, 'no, Rahim')!.intent, CommandIntent.addLedger, reason: 'direction is never guessed');
    });

    test('Bangla name swap and explicit titles', () {
      const r = ParsedCommand(intent: CommandIntent.createReminder, title: 'আশফাককে ফোন');
      expect(amendTitleOrPerson(r, 'না, রহিমকে')!.title, 'রহিমকে ফোন');
      const t = ParsedCommand(intent: CommandIntent.createTask, title: 'groceries');
      expect(amendTitleOrPerson(t, "make it 'buy milk'")!.title, 'buy milk');
      expect(amendTitleOrPerson(t, 'call it buy milk')!.title, 'buy milk');
      expect(amendTitleOrPerson(t, 'নাম দাও দুধ কেনা')!.title, 'দুধ কেনা');
    });

    test('not corrections: numbers, times, yes/no and long sentences', () {
      const r = ParsedCommand(intent: CommandIntent.createReminder, title: 'call Ashfaq');
      for (final s in ['make it 11', 'no, tomorrow', 'no', 'ok', 'no, I want to go to the market and buy rice and fish today', 'Karim']) {
        expect(amendTitleOrPerson(r, s), isNull, reason: s);
      }
    });
  });

  group('Phase 3: changing your mind while Bolo asks (G4)', () {
    test('a new request while Bolo asks "when?" drops the draft, which never comes back', () async {
      final c = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      expect(c.cap.recordQuestion, isNotNull);
      final serial = c.cap.proposalSerial;
      final call = await c.say("what's the weather in Dhaka", source: RecordSource.voice);
      expect(call!.id, Tools.weather);
      expect(call.args[droppedArg], isTrue, reason: 'Bolo says the old question was dropped');
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.proposalSerial, serial, reason: 'no card for the dropped draft');
      expect(c.read(conversationProvider).correctable(_now), isNull);
    });

    test('a real answer still fills the question', () async {
      final c = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      await c.ctl.submit('Friday', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, CommandIntent.createTask);
      expect(c.cap.proposal?.date, isNotNull);
    });

    test('with "who should I call?" open, a new request wins; a name answers', () async {
      final c = await _container();
      c.ctl.ask(const ToolCall(Tools.call, {}, lang: 'en'), 'person');
      final call = await c.say("what's the weather in Dhaka");
      expect([call!.id, call.args[droppedArg]], [Tools.weather, true]);
      c.ctl.ask(const ToolCall(Tools.call, {}, lang: 'en'), 'person');
      final named = await c.say('Karim');
      expect([named!.id, named.args['person'], named.args[droppedArg]], [Tools.call, 'Karim', null]);
    });

    test('a message text is never mistaken for a new request without "actually"', () async {
      final c = await _container();
      c.ctl.ask(const ToolCall(Tools.sendMessage, {'person': 'Karim'}, lang: 'en'), 'text');
      final msg = await c.say('call me when you reach home');
      expect(msg!.id, Tools.sendMessage);
      expect(msg.args['text'], isNotNull);
      c.ctl.ask(const ToolCall(Tools.sendMessage, {'person': 'Karim'}, lang: 'en'), 'text');
      final other = await c.say("actually, what's the weather in Dhaka");
      expect([other!.id, other.args[droppedArg]], [Tools.weather, true]);
    });
  });

  group('Phase 4: the AI boundary (D4)', () {
    test('the AI is never asked while the phone is locked or its state is unknown', () async {
      for (final check in <Future<bool> Function()>[() async => false, () async => throw StateError('x'), () => Completer<bool>().future]) {
        final ai = _FakeAi();
        final c = await _container(extra: _ai(ai, unlocked: check));
        await c.ctl.submit('office er presentation', source: RecordSource.voice);
        expect(ai.calls, 0);
        expect(c.cap.message, CaptureMessage.aiLocked);
        expect(c.cap.toolCall?.args['kind'], isNot('unclear'));
      }
    });

    test('a direct caller is blocked too', () async {
      final ai = _FakeAi();
      final c = await _container(extra: _ai(ai, unlocked: () async => false));
      await expectLater(c.read(aiBoundaryProvider).respond(context: const [], text: 'hi', lang: 'en'), throwsA(isA<AiException>().having((e) => e.failure, 'failure', AiFailure.locked)));
      expect(ai.calls, 0);
    });

    test('unlocked: the AI answers, typed and labelled as an AI reply', () async {
      final ai = _FakeAi(turn: const AiTurn(reply: 'Dhaka is the capital of Bangladesh.', kind: AiTurnKind.answer));
      final c = await _container(extra: _ai(ai, unlocked: () async => true));
      final call = await c.say('office er presentation', source: RecordSource.voice);
      expect(ai.calls, 1);
      expect([call!.id, call.args['kind']], [Tools.assistantReply, 'answer']);
      expect(() => toolRegistry.validate(call), returnsNormally);
    });

    test('each failure has its own message; none says "didn\'t understand"', () async {
      final seen = <CaptureMessage>{};
      for (final f in AiFailure.values.where((f) => f != AiFailure.locked)) {
        final c = await _container(extra: _ai(_FakeAi(error: AiException(f)), unlocked: () async => true));
        await c.ctl.submit('office er presentation', source: RecordSource.voice);
        expect(c.cap.message, aiFailureMessage(f));
        expect(c.cap.toolCall?.args['kind'], isNot('unclear'), reason: '$f');
        expect(c.cap.proposal, isNull, reason: '$f: never an empty card');
        seen.add(c.cap.message);
      }
      expect(seen, hasLength(AiFailure.values.length - 1));
    });
  });

  group('Phase 4: the cloud client contract (not deployed)', () {
    test('the request carries no private turns', () {
      final t = DateTime(2026);
      final body = chatRequest(
        context: [ConversationTurn(TurnRole.user, 'how much did I spend', t), ConversationTurn(TurnRole.assistant, 'You spent ৳500', t, private: true)],
        text: 'and who are you?',
        lang: 'en',
      );
      expect(body['context'], [{'role': 'user', 'text': 'how much did I spend'}]);
    });

    test('server answers are parsed and malformed ones rejected', () {
      final turn = aiTurnFromServer({'kind': 'suggestion', 'reply': 'Shall I set a reminder?'}, transcript: 'x');
      expect([turn.kind, turn.reply], [AiTurnKind.suggestion, 'Shall I set a reminder?']);
      final tool = aiTurnFromServer({'kind': 'answer', 'proposal': {'tool': 'flashlight', 'args': {'on': true}}}, transcript: 'x');
      expect(tool.proposal!.id, 'flashlight');
      for (final bad in [<String, dynamic>{}, {'kind': 'done'}, {'kind': 'answer', 'reply': 5}, {'kind': 'answer', 'proposal': {'tool': 3}}]) {
        expect(() => aiTurnFromServer(bad, transcript: 'x'), throwsA(isA<AiException>()), reason: '$bad');
      }
    });

    test('error codes map to failures', () {
      expect(aiFailureForCode('resource-exhausted'), AiFailure.quota);
      expect(aiFailureForCode('unauthenticated'), AiFailure.notEntitled);
      expect(aiFailureForCode('deadline-exceeded'), AiFailure.timeout);
      expect(aiFailureForCode('unavailable'), AiFailure.offline);
      expect(aiFailureForCode('internal'), AiFailure.server);
    });

    test('long replies: shown whole, spoken in short, never cut mid-word', () {
      final long = '${'Bangladesh has many rivers. ' * 30}End.';
      final spoken = spokenPart(long);
      expect(spoken.length, lessThanOrEqualTo(maxSpokenChars));
      expect(spoken, endsWith('.'));
      expect(spokenPart('Short.'), 'Short.');
    });

    test('the default build has no AI at all', () async {
      final c = await _container();
      expect(c.read(conversationalAiProvider), isA<NoConversationalAi>());
      expect(c.read(aiBoundaryProvider).available, isFalse);
      expect(guestCloudAiApproved, isFalse);
    });
  });
}
