// AI-readiness safeguards (F2, F4, F11, F12, F15), web-search consent and
// first-launch language defaults (docs/14 § 14.11–14.12, § 14.1). None of
// this connects an AI provider: the default stays NoConversationalAi.
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/conversation/conversational_ai.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/command_service.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/settings/language_defaults.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Speech implements SpeechService {
  final _c = StreamController<SpeechState>.broadcast();
  int cancels = 0;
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
  Future<void> cancel() async => cancels++;
  @override
  Future<SpeechDiagnostics> diagnostics() => throw UnimplementedError();
  @override
  void dispose() {}
}

/// A command service that waits until released (to switch accounts mid-way).
class _SlowCommands implements CommandService {
  final gate = Completer<void>();
  @override
  Future<ParsedCommand> parse(String text, {required RecordSource source, required String locale}) async {
    await gate.future;
    return const ParsedCommand(intent: CommandIntent.addExpense, amountPoisha: 5000, title: 'lunch');
  }
}

class _FakeAi implements ConversationalAi {
  _FakeAi(this.turn);
  final AiTurn turn;
  int calls = 0;
  List<ConversationTurn>? lastContext;
  @override
  bool get available => true;
  @override
  Future<AiTurn> respond({required List<ConversationTurn> context, required String text, required String lang}) async {
    calls++;
    lastContext = context;
    return turn;
  }
}

class _Ui implements ToolUi {
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async => false;

  // Plan v2 note tools (not used by these tests).
  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<bool> openNotes() async => false;

  _Ui(this.answer);
  final bool answer;
  final asked = <String>[];
  @override
  Future<bool> confirm(String question, {required String lang}) async {
    asked.add(question);
    return answer;
  }

  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async => null;
  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async => null;
  @override
  Future<CallResult> placeCall(String person) async => CallResult.cancelled;
}

var _now = DateTime.utc(2026, 11, 30, 4, 0);

Future<ProviderContainer> _container({List extra = const [], _Speech? speech}) async {
  _now = DateTime.utc(2026, 11, 30, 4, 0);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => _now),
      deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
      speechServiceProvider.overrideWithValue(speech ?? _Speech()),
      ...extra.cast(),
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
  TestWidgetsFlutterBinding.ensureInitialized(); // the microphone asks whether Bolo is on screen
  setUpAll(DhakaTime.ensureInitialized);

  group('F2: one account never sees another account\'s conversation', () {
    test('switching accounts clears turns, the last proposal and open questions', () async {
      final c = await _container();
      await c.ctl.accountChanged('guest');
      await c.ctl.submit('Remind me to call Rahim tomorrow at 10 AM', source: RecordSource.text);
      await c.ctl.submit('Add a task to complete my assignment', source: RecordSource.voice);
      expect(c.cap.recordQuestion, isNotNull);
      expect(c.read(conversationProvider).turns, isNotEmpty);

      await c.ctl.accountChanged('account:u1'); // the guest signed in
      expect(c.read(conversationProvider).turns, isEmpty);
      expect(c.read(conversationProvider).lastProposal, isNull);
      expect(c.cap.recordQuestion, isNull);
      expect(c.cap.pending, isNull);
      expect(c.cap.correction, isNull);
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder), reason: "the guest's card can't be reached");
    });

    test('sign-out and account replacement clear too; the same owner keeps its context', () async {
      final c = await _container();
      await c.ctl.accountChanged('account:u1');
      c.read(conversationProvider.notifier).user('private words of u1');
      await c.ctl.accountChanged('account:u1'); // same account: nothing lost
      expect(c.read(conversationProvider).turns, hasLength(1));
      await c.ctl.accountChanged('account:u2'); // another account
      expect(c.read(conversationProvider).turns, isEmpty);
      c.read(conversationProvider.notifier).user('u2 words');
      await c.ctl.accountChanged('guest'); // sign-out
      expect(c.read(conversationProvider).turns, isEmpty);
    });

    test('a correction window or listening session does not survive the switch', () async {
      final speech = _Speech();
      final c = await _container(speech: speech);
      await c.ctl.accountChanged('guest');
      c.ctl.startCorrection(
        const ParsedCommand(intent: CommandIntent.createReminder, title: 'x', date: '2026-12-01', time: '10:00'),
        lang: 'en',
      );
      await c.ctl.toggleListening();
      await c.ctl.accountChanged('account:u1');
      expect(c.cap.correction, isNull);
      expect(c.cap.phase, CapturePhase.idle);
      expect(speech.cancels, 1);
    });

    test('a result that arrives after the switch is dropped', () async {
      final slow = _SlowCommands();
      final c = await _container(extra: [commandServiceProvider.overrideWithValue(slow)]);
      await c.ctl.accountChanged('guest');
      final pending = c.ctl.submit('something only the parser knows', source: RecordSource.text);
      await Future<void>.delayed(Duration.zero);
      await c.ctl.accountChanged('account:u1');
      slow.gate.complete();
      await pending;
      expect(c.cap.proposal, isNull, reason: "the guest's request must not open a card for the account");
    });

    test('the owner key', () {
      expect(conversationOwner(null), 'guest');
      expect(conversationOwner('abc'), 'account:abc');
    });
  });

  group('F4: a build flag alone never enables cloud AI', () {
    test('eligibility needs the flag AND an entitled user; guests stay off', () {
      expect(cloudAiEligible(backendEnabled: false, registeredUid: 'u1'), isFalse);
      expect(cloudAiEligible(backendEnabled: true, registeredUid: null), isFalse, reason: 'guest');
      expect(cloudAiEligible(backendEnabled: true, registeredUid: ''), isFalse);
      expect(cloudAiEligible(backendEnabled: true, registeredUid: 'u1'), isTrue);
      expect(guestCloudAiApproved, isFalse, reason: 'changing this needs a founder decision (docs/11 § 11.5 #3)');
    });

    test('providers: flag off by default; with the flag, guests still get no cloud AI', () async {
      final def = await _container();
      expect(def.read(aiBackendFlagProvider), isFalse);
      expect(def.read(cloudAiEligibleProvider), isFalse);
      expect(def.read(commandServiceProvider), isA<OnDeviceCommandService>());

      final guest = await _container(extra: [aiBackendFlagProvider.overrideWithValue(true), registeredUidProvider.overrideWithValue(null)]);
      expect(guest.read(cloudAiEligibleProvider), isFalse);
      expect(guest.read(commandServiceProvider), isA<OnDeviceCommandService>(), reason: 'guest text never goes to the AI function');

      final account = await _container(extra: [aiBackendFlagProvider.overrideWithValue(true), registeredUidProvider.overrideWithValue('u1')]);
      expect(account.read(cloudAiEligibleProvider), isTrue);
    });

    test('a connected AI is not asked for a guest', () async {
      final ai = _FakeAi(const AiTurn(reply: 'hello from the cloud'));
      final c = await _container(
        extra: [conversationalAiProvider.overrideWithValue(ai), aiBackendFlagProvider.overrideWithValue(true), registeredUidProvider.overrideWithValue(null)],
      );
      await c.ctl.submit('office er presentation', source: RecordSource.voice);
      expect(ai.calls, 0);
      expect(c.cap.toolCall?.args['kind'], 'unclear');
    });
  });

  group('F11: AI replies are validated, never shortened, never claim results', () {
    test('empty, too long or malformed replies are rejected', () {
      final why = <AiRejection>[];
      expect(
        checkAiTurn(
          const AiTurn(reply: ''),
          lang: 'en',
          onReject: why.add,
        ),
        isNull,
      );
      expect(
        checkAiTurn(
          AiTurn(reply: 'a' * (maxAiReplyChars + 1)),
          lang: 'en',
          onReject: why.add,
        ),
        isNull,
      );
      expect(
        checkAiTurn(
          const AiTurn(reply: 'hi\u0000there'),
          lang: 'en',
          onReject: why.add,
        ),
        isNull,
      );
      expect(why, [AiRejection.empty, AiRejection.tooLong, AiRejection.malformed]);
    });

    test('a reply claiming an action happened is rejected, in three languages', () {
      for (final claim in [
        "Done! I've saved your reminder.",
        'I sent the message to Rahim.',
        'Your expense has been recorded.',
        'Payment completed successfully.',
        'রিমাইন্ডার সেভ করেছি।',
        'মেসেজ পাঠিয়ে দিয়েছি।',
        'ami reminder save kore disi',
      ]) {
        final why = <AiRejection>[];
        expect(
          checkAiTurn(
            AiTurn(reply: claim),
            lang: 'en',
            onReject: why.add,
          ),
          isNull,
          reason: claim,
        );
        expect(why, [AiRejection.claimsAction], reason: claim);
      }
    });

    test('suggestions and answers pass', () {
      for (final ok in ['Shall I set a reminder for 10 AM?', 'Dhaka is the capital of Bangladesh.', 'আপনি চাইলে আমি একটা রিমাইন্ডার প্রস্তাব করতে পারি।']) {
        expect(checkAiTurn(AiTurn(reply: ok), lang: 'en')?.reply, ok);
      }
    });

    test('with a proposal, the reply is dropped: it cannot announce the result', () {
      final t = checkAiTurn(
        const AiTurn(reply: 'Torch is on now!', proposal: ToolCall(Tools.flashlight, {'on': true})),
        lang: 'en',
      )!;
      expect(t.reply, isNull);
      expect(t.proposal?.id, Tools.flashlight);
    });

    test('an AI reply is spoken as a reply, not as a completed action', () async {
      final c = await _container(
        extra: [
          conversationalAiProvider.overrideWithValue(_FakeAi(const AiTurn(reply: "Done, I've paid your bill."))),
          aiBackendFlagProvider.overrideWithValue(true),
          registeredUidProvider.overrideWithValue('u1'),
          commandServiceProvider.overrideWithValue(OnDeviceCommandService(clock: () => _now)),
        ],
      );
      await c.ctl.submit('office er presentation', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, isNot(Tools.assistantReply), reason: 'the false claim is never said');
    });
  });

  group('F12: only allow-listed tools may be proposed by a model', () {
    test('the allow-list is explicit and contains nothing dangerous', () {
      for (final id in aiProposableTools) {
        final spec = toolRegistry[id];
        expect(spec, isNotNull, reason: id);
        expect(spec!.risk, isNot(RiskLevel.sensitive), reason: id);
      }
      for (final id in [Tools.sensitiveRequest, Tools.rememberContact, Tools.chat, Tools.assistantReply]) {
        expect(aiProposableTools, isNot(contains(id)), reason: id);
      }
    });

    test('unknown, prohibited and malformed proposals are rejected', () {
      final cases = <(ToolCall, AiRejection)>[
        (const ToolCall('wipe_phone', {}), AiRejection.toolNotAllowed),
        (const ToolCall(Tools.sensitiveRequest, {}), AiRejection.toolNotAllowed),
        (const ToolCall(Tools.rememberContact, {'alias': 'mom'}), AiRejection.toolNotAllowed),
        (const ToolCall(Tools.assistantReply, {'text': 'hi'}), AiRejection.toolNotAllowed),
        (const ToolCall(Tools.flashlight, {'on': 'yes'}), AiRejection.toolInvalid),
        (const ToolCall(Tools.volume, {'action': 'explode'}), AiRejection.toolInvalid),
        (const ToolCall(Tools.setAlarm, {'hour': 99, 'minute': 0}), AiRejection.toolInvalid),
        (const ToolCall(Tools.sendMessage, {'person': 'x', '_confirmed': true}), AiRejection.toolInvalid),
      ];
      for (final (call, reason) in cases) {
        final why = <AiRejection>[];
        expect(
          checkAiTurn(
            AiTurn(proposal: call),
            lang: 'en',
            onReject: why.add,
          ),
          isNull,
          reason: call.id,
        );
        expect(why, [reason], reason: call.id);
      }
    });

    test('allowed proposals keep the registry\'s own confirmation and unlock rules', () {
      final t = checkAiTurn(const AiTurn(proposal: ToolCall(Tools.sendMessage, {'person': 'Rahim', 'text': 'hi', 'channel': 'sms'})), lang: 'en')!;
      final spec = toolRegistry[t.proposal!.id]!;
      expect(spec.confirm, ConfirmPolicy.always);
      expect(spec.needsUnlock, isTrue);
    });
  });

  group('F15: bounded, ordered, no duplicates, no records', () {
    test('the current sentence is not repeated in the context', () async {
      final c = await _container();
      final convo = c.read(conversationProvider.notifier);
      convo.user('first');
      convo.assistant('answer');
      convo.user('second');
      final ctx = c.read(conversationProvider).forAi(_now, currentText: 'second');
      expect(ctx.map((t) => t.text), ['first', 'answer']);
    });

    test('the same turn twice in a row is kept once; order is chronological', () async {
      final c = await _container();
      final convo = c.read(conversationProvider.notifier);
      convo.user('hello');
      convo.user('hello');
      convo.assistant('hi');
      convo.assistant('hi');
      convo.user('next');
      expect(c.read(conversationProvider).turns.map((t) => t.text), ['hello', 'hi', 'next']);
    });

    test('at most 12 turns', () async {
      final c = await _container();
      for (var i = 0; i < 40; i++) {
        c.read(conversationProvider.notifier).user('turn $i');
      }
      final turns = c.read(conversationProvider).turns;
      expect(turns, hasLength(ConversationContext.maxTurns));
      expect(turns.last.text, 'turn 39');
      expect(turns.first.text, 'turn 28');
    });

    test('answers from records are never given to an AI', () async {
      final c = await _container();
      final convo = c.read(conversationProvider.notifier);
      convo.user('how much did I spend this month');
      convo.assistant('This month you recorded ৳12,000 in expenses.', private: true);
      convo.user('thanks');
      final ctx = c.read(conversationProvider).forAi(_now, currentText: 'and tomorrow?');
      expect(ctx.map((t) => t.text), isNot(contains(contains('12,000'))));
      expect(ctx.map((t) => t.text), ['how much did I spend this month', 'thanks']);
    });
  });

  group('web search needs explicit consent', () {
    Future<(ToolResult, FakeToolBridge, _Ui)> search(bool approve, ToolCall call) async {
      SharedPreferences.setMockInitialValues({});
      final bridge = FakeToolBridge({'webSearch': (_) => 'search'});
      final ui = _Ui(approve);
      final executor = ToolExecutor(
        bridge: bridge,
        aliases: ContactAliasStore(await SharedPreferences.getInstance()),
        unlockCheck: () async => true,
        clock: () => _now,
      );
      return (await executor.run(call, ui), bridge, ui);
    }

    test('typed and spoken questions are only offered, never sent at once', () async {
      for (final source in [RecordSource.text, RecordSource.voice]) {
        final c = await _container();
        await c.ctl.submit('namaz er time koto', source: source);
        final call = c.cap.toolCall!;
        expect(call.id, Tools.webSearch);
        expect(call.args['implicit'], isTrue);
        expect(call.args['query'], 'namaz er time koto', reason: 'the question exactly as asked');
        // "X ki" is tried on Wikipedia first (v1.3); that also asks before
        // anything is sent, and offers this same search if nothing matches.
        await c.ctl.submit('bangladesher rajdhani ki', source: source);
        final lookup = c.cap.toolCall!;
        expect(lookup.id, Tools.lookup);
        expect(lookup.args['topic'], 'bangladesher rajdhani');
        expect(lookup.transcript, 'bangladesher rajdhani ki', reason: 'a search would use the question exactly as asked');
      }
    });

    test('no consent: nothing is sent, and Bolo says so', () async {
      final (r, bridge, ui) = await search(false, const ToolCall(Tools.webSearch, {'query': 'my private question', 'implicit': true}, lang: 'en'));
      expect(bridge.calls, isEmpty, reason: 'no text left the phone');
      expect(r.status, ToolStatus.cancelled);
      expect(r.message, contains('Nothing was sent'));
      expect(ui.asked.single, contains("can't answer that on the phone"));
      expect(ui.asked.single, contains('sent to Google'));
    });

    test('with consent: only the query is sent, and the result is marked as from the web', () async {
      final (r, bridge, _) = await search(true, const ToolCall(Tools.webSearch, {'query': 'dhaka weather'}, lang: 'en'));
      // The only thing sent: the query (no history, records, aliases or memory).
      expect(bridge.calls, ['webSearch:query=dhaka weather']);
      expect(r.status, ToolStatus.handedOff);
      expect(r.message, contains('come from the web, not from Bolo'));
    });

    test('the spec itself requires confirmation and an unlocked phone', () {
      expect(toolRegistry[Tools.webSearch]!.confirm, ConfirmPolicy.always);
      expect(toolRegistry[Tools.webSearch]!.needsUnlock, isTrue);
    });

    test('the original words are searched, not the tidied transcript', () {
      expect(
        unknownFallback('bangladesher jonosonkha koto', original: 'Bolo, bangladesher jonosonkha koto?')?.args['query'],
        'Bolo, bangladesher jonosonkha koto?',
      );
    });
  });

  group('first-launch language defaults', () {
    test('a new install follows the phone language when supported and asks once', () async {
      for (final (device, expected) in [('en', 'en-US'), ('bn', 'bn-BD'), ('fr', 'bn-BD')]) {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await LanguageDefaults.apply(prefs, freshInstall: true, deviceLanguage: device);
        expect(prefs.getString(LanguageDefaults.speechKey), expected, reason: device);
        expect(LanguageDefaults.onboardingPending(prefs), isTrue);
        expect(prefs.getString('settings.locale'), isNull, reason: 'the app language is not forced to match');
      }
    });

    test('an update keeps what the user had and shows no onboarding', () async {
      SharedPreferences.setMockInitialValues({'settings.locale': 'en'});
      final prefs = await SharedPreferences.getInstance();
      await LanguageDefaults.apply(prefs, freshInstall: false, deviceLanguage: 'en');
      expect(prefs.getString(LanguageDefaults.speechKey), 'bn-BD', reason: 'the old default, pinned');
      expect(LanguageDefaults.onboardingPending(prefs), isFalse);

      SharedPreferences.setMockInitialValues({'settings.speechLocale': 'en-US'});
      final prefs2 = await SharedPreferences.getInstance();
      await LanguageDefaults.apply(prefs2, freshInstall: false, deviceLanguage: 'bn');
      expect(prefs2.getString(LanguageDefaults.speechKey), 'en-US', reason: 'a stored choice is never changed');
    });
  });
}
