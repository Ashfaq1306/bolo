import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/command_service.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingCommandService implements CommandService {
  _CountingCommandService({this.unknown = false});

  /// Answer "unknown" (like the AI / parser when nothing matched).
  final bool unknown;
  final texts = <String>[];
  @override
  Future<ParsedCommand> parse(String text, {required RecordSource source, required String locale}) async {
    texts.add(text);
    return ParsedCommand(intent: unknown ? CommandIntent.unknown : CommandIntent.addExpense, transcript: text);
  }
}

/// Plays a scripted recognition session.
class _ScriptedSpeech implements SpeechService {
  _ScriptedSpeech(this.script);
  final List<SpeechState> script;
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
  Future<void> start({required String localeId}) async {
    _c.add(const SpeechState(listening: true));
    for (final s in script) {
      await Future<void>.delayed(Duration.zero);
      _c.add(s);
    }
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
  @override
  Future<SpeechDiagnostics> diagnostics() => throw UnimplementedError();
  @override
  void dispose() {}
}

final _now = DateTime.utc(2026, 11, 30, 4, 0);

Future<(ProviderContainer, _CountingCommandService)> _container({List<SpeechState> speech = const [], bool unknown = false}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final commands = _CountingCommandService(unknown: unknown);
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    commandServiceProvider.overrideWithValue(commands),
    clockProvider.overrideWithValue(() => _now),
    deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
    speechServiceProvider.overrideWithValue(_ScriptedSpeech(speech)),
  ]);
  addTearDown(c.dispose);
  return (c, commands);
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // the microphone asks whether Bolo is on screen
  setUpAll(DhakaTime.ensureInitialized);

  test('phone actions run on the phone without waiting for the AI', () async {
    final (c, commands) = await _container();
    await c.read(captureControllerProvider.notifier).submit('torch jalao', source: RecordSource.voice);
    final s = c.read(captureControllerProvider);
    expect(s.toolCall?.id, Tools.flashlight);
    expect(s.toolSerial, 1);
    expect(commands.texts, isEmpty);
  });

  test('records still go to the AI / record parser', () async {
    final (c, commands) = await _container();
    await c.read(captureControllerProvider.notifier).submit('lunch e 350 taka khoroch', source: RecordSource.text);
    expect(commands.texts, ['lunch e 350 taka khoroch']);
    expect(c.read(captureControllerProvider).toolCall, isNull);
  });

  test('hello gets an answer, not an empty record card', () async {
    final (c, commands) = await _container();
    await c.read(captureControllerProvider.notifier).submit('hello', source: RecordSource.voice);
    final s = c.read(captureControllerProvider);
    expect(s.toolCall?.id, Tools.chat);
    expect(s.toolCall?.lang, 'bn'); // short "hello": the app's language (Bangla)
    expect(s.proposal, isNull);
    expect(commands.texts, isEmpty);

    await c.read(captureControllerProvider.notifier).submit('what can you do for me', source: RecordSource.voice);
    expect(c.read(captureControllerProvider).toolCall?.lang, 'en'); // a real English sentence
    await c.read(captureControllerProvider.notifier).submit('dhonnobad', source: RecordSource.voice);
    expect(c.read(captureControllerProvider).toolCall?.lang, 'bn'); // Banglish
  });

  test('"good morning" in a Bangla app gets the briefing in Bangla', () async {
    final (c, commands) = await _container();
    await c.read(captureControllerProvider.notifier).submit('good morning', source: RecordSource.voice);
    final s = c.read(captureControllerProvider);
    expect(s.toolCall?.id, Tools.briefing);
    expect(s.toolCall?.lang, 'bn');
    expect(commands.texts, isEmpty);
    await c.read(captureControllerProvider.notifier).submit('give me my daily briefing please', source: RecordSource.voice);
    expect(c.read(captureControllerProvider).toolCall?.lang, 'en'); // a real English sentence
  });

  test('when nothing understood it, a question is searched and chit-chat gets "didn\'t understand"', () async {
    final (c, commands) = await _container(unknown: true);
    final ctl = c.read(captureControllerProvider.notifier);
    await ctl.submit('bangladesher rajdhani ki', source: RecordSource.voice);
    var s = c.read(captureControllerProvider);
    expect(s.toolCall?.id, Tools.lookup); // Wikipedia first; it offers the search if nothing matches
    expect(s.proposalSerial, 0); // no card

    await ctl.submit('office er presentation', source: RecordSource.voice);
    s = c.read(captureControllerProvider);
    expect(s.toolCall?.id, Tools.chat);
    expect(s.toolCall?.args['kind'], 'unclear');

    // Something with an amount may be a record: the card still opens.
    await ctl.submit('lunch 350', source: RecordSource.text);
    s = c.read(captureControllerProvider);
    expect(s.proposalSerial, 1);
    expect(commands.texts, hasLength(3));
  });

  test('a question is answered by the next thing the user says', () async {
    final (c, commands) = await _container();
    final ctl = c.read(captureControllerProvider.notifier);
    await ctl.submit('আম্মুকে একটা মেসেজ দাও', source: RecordSource.voice);
    final call = c.read(captureControllerProvider).toolCall!;
    ctl.ask(call, 'text');
    expect(c.read(captureControllerProvider).pending?.slot, 'text');

    await ctl.submit('আমি বাসায় আসছি', source: RecordSource.voice);
    final s = c.read(captureControllerProvider);
    expect(s.toolCall?.str('text'), 'আমি বাসায় আসছি');
    expect(s.pending, isNull);
    expect(s.toolSerial, 2);
    expect(commands.texts, isEmpty); // the answer is not a new command
  });

  test('"থাক" cancels the conversation', () async {
    final (c, _) = await _container();
    final ctl = c.read(captureControllerProvider.notifier);
    await ctl.submit('message dao', source: RecordSource.voice);
    ctl.ask(c.read(captureControllerProvider).toolCall!, 'person');
    await ctl.submit('থাক', source: RecordSource.voice);
    expect(c.read(captureControllerProvider).toolCall?.args[cancelArg], isTrue);
  });

  test('an unclear answer is asked once more, then the conversation ends', () async {
    final (c, _) = await _container();
    final ctl = c.read(captureControllerProvider.notifier);
    await ctl.submit('timer chalu koro', source: RecordSource.voice);
    ctl.ask(c.read(captureControllerProvider).toolCall!, 'seconds');
    await ctl.submit('jani na', source: RecordSource.voice);
    var s = c.read(captureControllerProvider);
    expect(s.toolCall?.args[retryArg], isTrue);
    expect(s.pending?.attempts, 1);
    ctl.ask(s.pending!.call, 'seconds', attempts: 1);
    await ctl.submit('abar jani na', source: RecordSource.voice);
    s = c.read(captureControllerProvider);
    expect(s.toolCall?.args[cancelArg], isTrue);
  });

  test('silence after Bolo answered ends the conversation quietly', () async {
    final (c, _) = await _container(speech: const [
      SpeechState(error: 'error_speech_timeout', failure: SpeechFailure.noSpeech),
    ]);
    await c.read(captureControllerProvider.notifier).toggleListening(followUp: true);
    await _settle();
    final s = c.read(captureControllerProvider);
    expect(s.phase, CapturePhase.idle);
    expect(s.message, CaptureMessage.none); // no "I didn't hear anything"
  });

  test('silence on a question drops the question', () async {
    final (c, _) = await _container(speech: const [
      SpeechState(error: 'error_speech_timeout', failure: SpeechFailure.noSpeech),
    ]);
    final ctl = c.read(captureControllerProvider.notifier);
    await ctl.submit('alarm set koro', source: RecordSource.voice);
    ctl.ask(c.read(captureControllerProvider).toolCall!, 'hour');
    await ctl.toggleListening();
    await _settle();
    expect(c.read(captureControllerProvider).pending, isNull);
  });
}
