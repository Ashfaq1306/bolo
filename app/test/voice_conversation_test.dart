import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/conversation/conversational_ai.dart';
import 'package:bolo_app/features/assistant/conversation/follow_up.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/command_service.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A recognizer that plays a script, can fail to start, and counts calls.
class _Speech implements SpeechService {
  _Speech({this.script = const [], this.initFails = 0});
  final List<SpeechState> script;
  int initFails;
  int starts = 0, cancels = 0;
  String? lastLocale;
  final _c = StreamController<SpeechState>.broadcast();
  @override
  Stream<SpeechState> get states => _c.stream;
  SpeechFailure? _failure;
  @override
  SpeechFailure? get initFailure => _failure;
  @override
  Future<bool> init() async {
    if (initFails > 0) {
      initFails--;
      _failure = SpeechFailure.permissionDenied;
      return false;
    }
    _failure = null;
    return true;
  }

  @override
  Future<List<String>> localeIds() async => const ['bn_BD', 'en_US'];
  @override
  Future<void> start({required String localeId}) async {
    starts++;
    lastLocale = localeId;
    _c.add(const SpeechState(listening: true));
    for (final s in script) {
      await Future<void>.delayed(Duration.zero);
      _c.add(s);
    }
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async => cancels++;
  @override
  Future<SpeechDiagnostics> diagnostics() => throw UnimplementedError();
  @override
  void dispose() {}
}

class _FakeAi implements ConversationalAi {
  _FakeAi(this.answer);
  final FutureOr<AiTurn> Function(List<ConversationTurn> context, String text) answer;
  final seen = <List<ConversationTurn>>[];
  @override
  bool get available => true;
  @override
  Future<AiTurn> respond({required List<ConversationTurn> context, required String text, required String lang}) async {
    seen.add(context);
    return answer(context, text);
  }
}

// Monday 2026-11-30, 10:00 in Dhaka.
var _now = DateTime.utc(2026, 11, 30, 4, 0);

Future<(ProviderContainer, _Speech)> _container({_Speech? speech, ConversationalAi? ai}) async {
  _now = DateTime.utc(2026, 11, 30, 4, 0);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final s = speech ?? _Speech();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => _now),
      deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
      speechServiceProvider.overrideWithValue(s),
      // F4: an AI is only used for an entitled user. These tests act as a
    // registered account on a build with the backend flag on (records are
    // still parsed on the phone: no Firebase in tests).
    if (ai != null) ...[
      conversationalAiProvider.overrideWithValue(ai),
      aiBackendFlagProvider.overrideWithValue(true),
      registeredUidProvider.overrideWithValue('test-account'),
      commandServiceProvider.overrideWithValue(OnDeviceCommandService(clock: () => _now)),
    ],
    ],
  );
  addTearDown(c.dispose);
  return (c, s);
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

extension on ProviderContainer {
  CaptureController get ctl => read(captureControllerProvider.notifier);
  CaptureState get cap => read(captureControllerProvider);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // the microphone asks whether Bolo is on screen
  setUpAll(DhakaTime.ensureInitialized);

  group('voice understanding on the phone (no AI function needed)', () {
    test('records are parsed on the phone, without calling the undeployed function', () async {
      final (c, _) = await _container();
      expect(c.read(commandServiceProvider), isA<OnDeviceCommandService>());
      await c.ctl.submit('lunch e 250 taka khoroch holo', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, CommandIntent.addExpense);
      expect(c.cap.proposal?.amountPoisha, 25000);
      expect(c.cap.proposal?.onDevice, isTrue);
      expect(c.cap.message, CaptureMessage.none, reason: 'never "offline, saved to Inbox"');
    });

    test('English heard by the Bangla recognizer is understood, not "didn\'t understand"', () async {
      final (c, _) = await _container();
      await c.ctl.submit('রিমাইন্ড মি টু কল রহিম টুমরো অ্যাট টেন এএম', source: RecordSource.text);
      final p = c.cap.proposal!;
      expect(p.intent, CommandIntent.createReminder);
      expect(p.date, '2026-12-01');
      expect(p.time, '10:00');
      expect(p.title, contains('রহিম'), reason: 'names are kept as heard');
      expect(c.cap.transcript, 'রিমাইন্ড মি টু কল রহিম টুমরো অ্যাট টেন এএম', reason: 'the original transcript is kept');
    });

    test('Bangla number words for money and time', () async {
      final (c, _) = await _container();
      await c.ctl.submit('রিকশা ভাড়া পঞ্চাশ টাকা', source: RecordSource.voice);
      expect(c.cap.proposal?.amountPoisha, 5000);
      await c.ctl.submit('কাল সকাল দশটায় ক্লাসের কথা মনে করিয়ে দিও', source: RecordSource.voice);
      expect(c.cap.proposal?.time, '10:00');
    });

    test('"10 a.m." as written by the English recognizer', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 a.m.', source: RecordSource.voice);
      expect(c.cap.proposal?.time, '10:00');
      expect(c.cap.recordQuestion, isNull, reason: 'the time was said, nothing to ask');
    });

    test('the assistant\'s name said first is not part of the title', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Bolo, amar kalke shokal 9 tay class ache. Amake mone koriye dio.', source: RecordSource.voice);
      final p = c.cap.proposal!;
      expect(p.intent, CommandIntent.createReminder);
      expect(p.time, '09:00');
      expect(p.title.toLowerCase(), isNot(contains('bolo')));
    });

    test('questions about my own records are answered from them, not searched on Google', () async {
      final (c, _) = await _container();
      await c.ctl.submit('How much money did I spend this month?', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.queryRecords);
      expect(c.cap.toolCall?.args['what'], RecordQueries.spentMonth);
      await c.ctl.submit('আমার আজকে কি কি কাজ আছে', source: RecordSource.voice);
      expect(c.cap.toolCall?.args['what'], RecordQueries.todayPlan);
      expect(c.cap.toolCall?.lang, 'bn');
    });

    test('"I\'m feeling overwhelmed" gets a helpful answer, not an empty record card', () async {
      final (c, _) = await _container();
      await c.ctl.submit('I am feeling overwhelmed. I have a lot of work today.', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.chat);
      expect(c.cap.toolCall?.args['kind'], 'overwhelmed');
      expect(c.cap.proposal, isNull);
    });
  });

  group('conversation context: corrections', () {
    test('"actually, make it 11" changes a proposal that is still open', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      expect(c.cap.proposal?.time, '10:00');
      await c.ctl.submit('Actually, make it 11.', source: RecordSource.voice);
      final p = c.cap.proposal!;
      expect(p.intent, CommandIntent.createReminder);
      expect(p.time, '11:00');
      expect(p.date, '2026-12-01');
      expect(p.title, contains('Rahim'));
      expect(c.cap.proposalSerial, 2, reason: 'a new card, nothing saved');
    });

    // Changed 2026-12-01 by the approved hardening rule "a cancelled record
    // proposal must never become saveable through a follow-up correction".
    // Until then this test expected a new 11:00 card after the user closed
    // the 10:00 card unsaved.
    test('a cancelled card never comes back through a correction', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      c.ctl.proposalClosed(saved: false); // the user cancelled the card
      expect(c.read(conversationProvider).lastProposal, isNull, reason: 'forgotten on cancel');
      await c.ctl.submit('Actually, make it 11.', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder));
      await c.ctl.submit('11 tay', source: RecordSource.voice);
      expect(c.cap.proposal?.title ?? '', isNot(contains('Rahim')));
    });

    test('a bare hour keeps the evening when the reminder was in the evening', () async {
      final (c, _) = await _container();
      await c.ctl.submit('kal rat 10 tay ammu ke phone korar kotha mone koriye dio', source: RecordSource.text);
      expect(c.cap.proposal?.time, '22:00');
      await c.ctl.submit('na, 11 tay', source: RecordSource.voice);
      expect(c.cap.proposal?.time, '23:00');
    });

    test('another day: "change it to Friday"', () async {
      final (c, _) = await _container();
      await c.ctl.submit('kal 5 pm e meeting mone koriye dio', source: RecordSource.text);
      await c.ctl.submit('change it to friday', source: RecordSource.voice);
      expect(c.cap.proposal?.date, '2026-12-04');
      expect(c.cap.proposal?.time, '17:00');
    });

    test('money: "no, make it 300" changes the amount; a new expense is a new card', () async {
      final (c, _) = await _container();
      await c.ctl.submit('lunch 250 taka', source: RecordSource.text);
      await c.ctl.submit('no, make it 300', source: RecordSource.voice);
      expect(c.cap.proposal?.amountPoisha, 30000);
      expect(c.cap.proposal?.title, 'lunch');
      await c.ctl.submit('coffee 80 taka', source: RecordSource.text);
      expect(c.cap.proposal?.title, contains('coffee'), reason: 'not a correction of lunch');
      expect(c.cap.proposal?.amountPoisha, 8000);
    });

    test('after saving, a correction can\'t create a second copy', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      c.ctl.proposalClosed(saved: true);
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder), reason: 'no second reminder');
    });

    test('the context expires', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      _now = _now.add(ConversationContext.proposalExpiry + const Duration(seconds: 1));
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder));

      // Turns are bounded and forgotten after a quiet period.
      final convo = c.read(conversationProvider.notifier);
      for (var i = 0; i < 30; i++) {
        convo.user('turn $i');
      }
      expect(c.read(conversationProvider).turns, hasLength(ConversationContext.maxTurns));
      _now = _now.add(ConversationContext.idleExpiry + const Duration(seconds: 1));
      expect(c.read(conversationProvider).recent(_now), isEmpty);
    });
  });

  group('conversation: one missing detail (voice)', () {
    test('a task without a deadline: "When?" → "Friday" → the card', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      expect(c.cap.proposalSerial, 0, reason: 'no card yet');
      expect(c.cap.recordQuestion?.slot, RecordSlot.due);
      expect(c.cap.questionSerial, 1);
      await c.ctl.submit('Friday', source: RecordSource.voice);
      final p = c.cap.proposal!;
      expect(p.intent, CommandIntent.createTask);
      expect(p.date, '2026-12-04');
      expect(c.cap.recordQuestion, isNull);
    });

    test('"no deadline" shows the card without one', () async {
      final (c, _) = await _container();
      await c.ctl.submit('doodh kinte hobe', source: RecordSource.voice);
      expect(c.cap.recordQuestion?.slot, RecordSlot.due);
      await c.ctl.submit('লাগবে না', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, CommandIntent.createTask);
      expect(c.cap.proposal?.date, isNull);
    });

    test('a reminder without a time: "What time?" → "রাত ৯টায়"', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Remind me to submit my assignment tomorrow', source: RecordSource.voice);
      expect(c.cap.recordQuestion?.slot, RecordSlot.time);
      expect(c.cap.recordQuestion?.lang, 'en');
      await c.ctl.submit('রাত ৯টায়', source: RecordSource.voice);
      expect(c.cap.proposal?.time, '21:00');
      expect(c.cap.proposal?.date, '2026-12-01', reason: '"tomorrow" is kept');
    });

    test('typed requests open the card directly', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.text);
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.proposal?.intent, CommandIntent.createTask);
    });

    test('an unclear answer is asked once more, then the card opens unchanged', () async {
      final (c, _) = await _container();
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      await c.ctl.submit('hmm ami jani na', source: RecordSource.voice);
      expect(c.cap.recordQuestion?.attempts, 1);
      expect(c.cap.questionSerial, 2);
      await c.ctl.submit('abar jani na', source: RecordSource.voice);
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.proposal?.intent, CommandIntent.createTask, reason: 'the draft is never lost');
    });

    test('silence after the question still shows the draft', () async {
      final speech = _Speech(
        script: const [SpeechState(error: 'error_speech_timeout', failure: SpeechFailure.noSpeech)],
      );
      final (c, _) = await _container(speech: speech);
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      await c.ctl.toggleListening();
      await _settle();
      expect(c.cap.proposal?.intent, CommandIntent.createTask);
      expect(c.cap.message, CaptureMessage.none);
    });
  });

  group('voice errors, retries and the microphone', () {
    test('permission denied says so; the retry button works once allowed', () async {
      final speech = _Speech(initFails: 1);
      final (c, _) = await _container(speech: speech);
      await c.ctl.toggleListening();
      expect(c.cap.message, CaptureMessage.micPermission, reason: 'not "I didn\'t understand"');
      expect(speech.starts, 0);
      await c.ctl.toggleListening(); // Try again
      expect(c.cap.phase, CapturePhase.listening);
      expect(speech.starts, 1);
    });

    test('each failure has its own message', () async {
      for (final (failure, message) in [
        (SpeechFailure.network, CaptureMessage.speechNetwork),
        (SpeechFailure.languageUnavailable, CaptureMessage.speechLanguageUnavailable),
        (SpeechFailure.notRecognized, CaptureMessage.notRecognized),
        (SpeechFailure.micBusy, CaptureMessage.micBusy),
        (SpeechFailure.noSpeech, CaptureMessage.heardNothing),
      ]) {
        final (c, _) = await _container(
          speech: _Speech(
            script: [SpeechState(error: 'x', failure: failure)],
          ),
        );
        await c.ctl.toggleListening();
        await _settle();
        expect(c.cap.message, message, reason: '$failure');
      }
    });

    test('the speaking language is the one sent to the recognizer, whatever the app language', () async {
      final speech = _Speech();
      final (c, _) = await _container(speech: speech);
      await c.read(localeProvider.notifier).set('en');
      await c.ctl.toggleListening();
      expect(speech.lastLocale, 'bn-BD');
    });

    test('a repeated final result is acted on once', () async {
      final speech = _Speech(
        script: const [
          SpeechState(text: 'torch jalao', isFinal: true),
          SpeechState(text: 'torch jalao', isFinal: true),
        ],
      );
      final (c, _) = await _container(speech: speech);
      await c.ctl.toggleListening();
      await _settle();
      expect(c.cap.toolSerial, 1);
    });

    test('leaving the app stops listening and releases the mic without acting', () async {
      final speech = _Speech();
      final (c, _) = await _container(speech: speech);
      await c.ctl.toggleListening();
      expect(c.cap.phase, CapturePhase.listening);
      await c.ctl.cancelListening();
      expect(c.cap.phase, CapturePhase.idle);
      expect(speech.cancels, 1);
      expect(c.cap.toolSerial + c.cap.proposalSerial, 0);
    });

    test('a corrected transcript is understood as typed text', () async {
      final (c, _) = await _container();
      await c.ctl.submit('lunch fifty', source: RecordSource.voice); // misheard
      await c.ctl.submit('lunch 50 taka', source: RecordSource.text); // fixed by the user
      expect(c.cap.proposal?.amountPoisha, 5000);
    });
  });

  group('conversational AI seam', () {
    test('none is connected by default: Bolo says it didn\'t understand, never pretends', () async {
      final (c, _) = await _container();
      expect(c.read(conversationalAiProvider).available, isFalse);
      await c.ctl.submit('office er presentation', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.chat);
      expect(c.cap.toolCall?.args['kind'], 'unclear');
    });

    test('a connected AI\'s reply is spoken through the reply tool, with the recent context', () async {
      final ai = _FakeAi((ctx, text) => const AiTurn(reply: 'Sure, let us plan your day.'));
      final (c, _) = await _container(ai: ai);
      await c.ctl.submit('hello', source: RecordSource.voice);
      await c.ctl.submit('office er presentation', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.assistantReply);
      expect(c.cap.toolCall?.args['text'], 'Sure, let us plan your day.');
      // Changed 2026-12-01 by the approved F15 fix: the context used to repeat
      // the current sentence, which is also sent as the request text.
      expect(ai.seen.single.map((t) => t.text), contains('hello'));
      expect(ai.seen.single.map((t) => t.text), isNot(contains('office er presentation')));
    });

    test('AI proposals are validated on the phone: invalid or sensitive ones are dropped', () async {
      for (final bad in [
        const ToolCall(Tools.flashlight, {'on': 'yes please'}),
        const ToolCall('wipe_phone', {}),
        const ToolCall(Tools.sensitiveRequest, {}),
        const ToolCall(Tools.assistantReply, {'text': 'Done! I sent the money.'}),
      ]) {
        final (c, _) = await _container(ai: _FakeAi((_, _) => AiTurn(proposal: bad)));
        await c.ctl.submit('office er presentation', source: RecordSource.voice);
        expect(c.cap.toolCall?.id, Tools.chat, reason: '${bad.id} must not run');
      }
    });

    test('a valid AI proposal goes through the normal tool path (and its confirmation rules)', () async {
      final (c, _) = await _container(ai: _FakeAi((_, _) => const AiTurn(proposal: ToolCall(Tools.flashlight, {'on': true}))));
      await c.ctl.submit('office er presentation', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.flashlight);
    });

    // Changed 2026-12-16 (v1.9, docs/20 G8): an AI failure is no longer
    // silent; Bolo says why, and nothing is saved or run.
    test('an AI failure says why, and runs nothing', () async {
      final (c, _) = await _container(ai: _FakeAi((_, _) => throw StateError('server down')));
      await c.ctl.submit('office er presentation', source: RecordSource.voice);
      expect(c.cap.message, CaptureMessage.aiServer);
      expect(c.cap.toolCall, isNull);
      expect(c.cap.proposal, isNull);
    });

    // Changed 2026-12-01 by the approved F11 rule "reject excessively long AI
    // responses": a 5,000-character reply used to be cut to 1,000; it is now
    // rejected (never shortened, which could change its meaning).
    test('checkAiTurn rejects empty and over-long replies', () {
      expect(checkAiTurn(const AiTurn(reply: '   '), lang: 'en'), isNull);
      expect(checkAiTurn(AiTurn(reply: 'x' * 5000), lang: 'en'), isNull);
      expect(checkAiTurn(AiTurn(reply: 'x' * maxAiReplyChars), lang: 'en')!.reply!.length, maxAiReplyChars);
    });
  });

  group('follow-up helpers', () {
    test('weekdays in three languages', () {
      for (final t in ['friday', 'shukrobar', 'শুক্রবার']) {
        expect(weekdayDate(t, _now), '2026-12-04', reason: t);
      }
      expect(weekdayDate('monday', _now), '2026-11-30', reason: 'today');
      expect(weekdayDate('next monday', _now), '2026-12-07');
    });

    test('skip answers', () {
      for (final t in ['no', 'no deadline', 'thak', 'লাগবে না', 'skip']) {
        expect(isSkipAnswer(t), isTrue, reason: t);
      }
      expect(isSkipAnswer('Friday'), isFalse);
    });
  });
}
