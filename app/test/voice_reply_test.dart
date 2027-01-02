// Bolo's spoken replies: the real service and the real flutter_tts Dart code
// against a scripted Android side. (Sound itself needs a real phone.)
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/inbox/inbox_store.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:bolo_app/features/voice/voice_check_card.dart';
import 'package:bolo_app/features/voice/voice_reply.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

const _samsung = 'com.samsung.SMT';
const _google = 'com.google.android.tts';
const _channel = MethodChannel('flutter_tts');

/// What the plugin's Android side does, as in flutter_tts 4.2.5.
class _Android {
  _Android({this.languages = const {_google: {'bn-BD', 'en-US'}}, this.byDefault = _google}) : engine = byDefault;

  /// Languages by installed engine.
  Map<String, Set<String>> languages;
  String byDefault;
  String engine;

  /// The first calls wait for this (engine initialisation).
  Completer<void>? initialising;
  bool dead = false; // the service connection is gone
  final broken = <String>{}; // engines that don't start
  List<Map<String, String>> voices = [];

  /// How the next replies go: 'ok', 'hold' (keeps talking), 'error',
  /// 'silence' (no callback at all), 'refused' (speak() never answers).
  List<String> script = [];
  final log = <String>[];
  final spoken = <(String engine, String text)>[];
  bool talking = false;

  TestDefaultBinaryMessenger get _m => TestWidgetsFlutterBinding.instance.defaultBinaryMessenger;
  void install() => _m.setMockMethodCallHandler(_channel, _handle);

  Future<void> event(String name, [Object? args = true]) =>
      _m.handlePlatformMessage('flutter_tts', const StandardMethodCodec().encodeMethodCall(MethodCall(name, args)), (_) {});

  Future<Object?> _handle(MethodCall c) async {
    if (initialising != null) await initialising!.future;
    log.add(c.method);
    switch (c.method) {
      case 'getDefaultEngine':
        return byDefault;
      case 'getEngines':
        return languages.keys.toList();
      case 'setEngine':
        final e = c.arguments as String;
        if (broken.contains(e)) throw PlatformException(code: 'TtsError', message: 'Failed to initialize');
        engine = e;
        dead = false;
        return 1;
      case 'isLanguageAvailable':
        return !dead && languages[engine]!.contains(c.arguments);
      case 'setLanguage':
        return !dead && languages[engine]!.contains(c.arguments) ? 1 : 0;
      case 'getVoices':
        return voices;
      case 'stop':
        if (talking) {
          talking = false;
          scheduleMicrotask(() => event('speak.onCancel'));
        }
        return 1;
      case 'speak':
        final args = c.arguments; // plain text when the test runs on a PC
        spoken.add((engine, (args is Map ? args['text'] : args) as String));
        final how = script.isEmpty ? 'ok' : script.removeAt(0);
        if (how == 'refused') return Completer<Object?>().future;
        Timer.run(() async {
          if (how == 'error') await event('speak.onError', 'Error from TextToSpeech (speak) - -4');
          if (how == 'ok' || how == 'hold') await event('speak.onStart');
          if (how == 'hold') talking = true;
          if (how == 'ok') await event('speak.onComplete');
        });
        return 1;
    }
    return 1;
  }
}

class _Mic implements SpeechService {
  final _c = StreamController<SpeechState>.broadcast();
  int starts = 0;
  @override
  Stream<SpeechState> get states => _c.stream;
  @override
  SpeechFailure? get initFailure => null;
  @override
  Future<bool> init() async => true;
  @override
  Future<List<String>> localeIds() async => const ['en_US'];
  @override
  Future<void> start({required String localeId}) async {
    if (++starts == 1) scheduleMicrotask(() => _c.add(const SpeechState(text: 'hello', isFinal: true)));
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DeviceVoiceReplyService service() => DeviceVoiceReplyService(startTimeout: const Duration(milliseconds: 60));
  Future<void> tick([int ms = 10]) => Future<void>.delayed(Duration(milliseconds: ms));

  /// Until it really talks: 10 ms isn't enough on a busy computer. Gives up
  /// after a while; the caller's expectation then fails.
  Future<void> untilTalking(_Android a) async {
    for (var i = 0; i < 200 && !a.talking; i++) {
      await tick();
    }
  }

  group('speaking', () {
    test('the sound is asked for before a reply and given back however it ends', () async {
      final a = _Android()..install();
      final focus = <bool>[];
      final v = DeviceVoiceReplyService(startTimeout: const Duration(milliseconds: 60), focus: (on) async => focus.add(on));
      await v.speak('Hello', languageCode: 'en');
      expect(focus, [true, false]);
      focus.clear();
      a.script = List.filled(12, 'error', growable: true);
      expect(await v.speak('Hello', languageCode: 'en'), VoiceOutcome.failed);
      expect(focus.last, isFalse, reason: 'music must not stay turned down after an engine error');
      focus.clear();
      a.script = ['hold'];
      final talking = v.speak('A long reply', languageCode: 'en');
      while (!v.speaking.value) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      await v.stop();
      expect(await talking, VoiceOutcome.interrupted);
      expect(focus, [true, false]);
    });

    test('a reply is spoken; the speaking sign is on only while it plays', () async {
      final a = _Android()..install();
      final v = service();
      final seen = <bool>[];
      v.speaking.addListener(() => seen.add(v.speaking.value));
      expect(await v.speak('হ্যালো', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(await v.speak('Hello', languageCode: 'en'), VoiceOutcome.spoken);
      expect(a.spoken.map((s) => s.$2), ['হ্যালো', 'Hello']);
      expect(seen, [true, false, true, false]);
      expect(v.problem.value, isNull);
      expect(a.log, isNot(contains('awaitSpeakCompletion')), reason: 'it hangs after an error');
    });

    test('after a warm-up a reply starts without searching the engines again', () async {
      final a = _Android()..install();
      final v = service();
      expect(await v.isAvailable('bn'), isTrue);
      a.log.clear();
      expect(await v.speak('জি, বলুন।', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(a.log, isNot(anyOf(contains('getEngines'), contains('getDefaultEngine'), contains('isLanguageAvailable'), contains('getVoices'))));
      expect(v.events.join(), contains('first sound after'));
    });

    test('the voice that worked is remembered: a silent online voice delays one reply, not every one', () async {
      final a = _Android()
        ..script = ['silence', 'ok', 'ok']
        ..voices = [
          {'name': 'bn-local', 'locale': 'bn-BD', 'network_required': '0', 'quality': 'normal', 'features': ''},
        ]
        ..install();
      final v = service();
      expect(await v.speak('এক', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(a.spoken, hasLength(2));
      a.log.clear();
      expect(await v.speak('দুই', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(a.spoken, hasLength(3), reason: 'no second silent try');
      expect(a.log, contains('setVoice'));
    });

    test('a request before the engine is ready waits and is then spoken once', () async {
      final a = _Android()..initialising = Completer();
      a.install();
      final v = service();
      final r = v.speak('Hello', languageCode: 'en');
      await tick();
      expect(a.spoken, isEmpty);
      a.initialising!.complete();
      expect(await r, VoiceOutcome.spoken);
      expect(a.spoken, hasLength(1));
    });

    test('an old reply that was still waiting is not spoken after a newer one', () async {
      final a = _Android()..initialising = Completer();
      a.install();
      final v = service();
      final first = v.speak('old', languageCode: 'en');
      final second = v.speak('new', languageCode: 'en');
      a.initialising!.complete();
      expect(await first, VoiceOutcome.interrupted);
      expect(await second, VoiceOutcome.spoken);
      expect(a.spoken.map((s) => s.$2), ['new']);
    });

    test('a newer reply replaces the one being spoken', () async {
      final a = _Android()..script = ['hold', 'ok'];
      a.install();
      final v = service();
      final first = v.speak('old', languageCode: 'en');
      await untilTalking(a);
      expect(v.speaking.value, isTrue);
      final second = v.speak('new', languageCode: 'en');
      expect(await first, VoiceOutcome.interrupted);
      expect(await second, VoiceOutcome.spoken);
      expect(v.speaking.value, isFalse);
    });

    test('stop() ends it at once', () async {
      final a = _Android()..script = ['hold'];
      a.install();
      final v = service();
      final r = v.speak('Hello', languageCode: 'en');
      await untilTalking(a);
      expect(v.speaking.value, isTrue);
      await v.stop();
      expect(await r, VoiceOutcome.interrupted);
      expect(v.speaking.value, isFalse);
      expect(v.problem.value, isNull);
      expect(a.talking, isFalse);
    });
  });

  group('when the engine cannot speak', () {
    test("the phone's own engine has no Bangla: Google's is used, and stays in use", () async {
      final a = _Android(byDefault: _samsung, languages: {_samsung: {'en-US'}, _google: {'bn-BD', 'en-US'}})..install();
      final v = service();
      expect(await v.speak('হ্যালো', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(await v.speak('আবার', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(a.spoken.map((s) => s.$1), [_google, _google]);
      expect(a.log.where((m) => m == 'setEngine'), hasLength(1));
    });

    test('no Bangla voice anywhere: never read with an English voice, and it says so', () async {
      final a = _Android(languages: {_google: {'en-US'}})..install();
      final v = service();
      expect(await v.speak('হ্যালো', languageCode: 'bn'), VoiceOutcome.failed);
      expect(a.spoken, isEmpty);
      expect(v.problem.value, VoiceProblem.noVoice);
      expect(await v.speak('Hello', languageCode: 'en'), VoiceOutcome.spoken, reason: 'the other language still works');
      expect(v.problem.value, isNull);
    });

    test('a voice installed later is found without restarting Bolo', () async {
      final a = _Android(languages: {_google: {'en-US'}})..install();
      final v = DeviceVoiceReplyService(retryAfter: Duration.zero);
      expect(await v.isAvailable('bn'), isFalse);
      a.languages = {_google: {'en-US', 'bn-BD'}};
      expect(await v.isAvailable('bn'), isTrue);
      expect(await v.speak('হ্যালো', languageCode: 'bn'), VoiceOutcome.spoken);
    });

    test('an engine that stopped answering is started again', () async {
      final a = _Android()..install();
      final v = service();
      await v.speak('one', languageCode: 'en');
      a.dead = true;
      expect(await v.speak('two', languageCode: 'en'), VoiceOutcome.spoken);
      expect(a.log, contains('setEngine'));
    });

    test('an engine that fails to start: the other one is tried; none: a clear failure', () async {
      final a = _Android(byDefault: _samsung, languages: {_samsung: {'en-US'}, _google: {'en-US'}})
        ..dead = true
        ..broken.add(_samsung)
        ..install();
      expect(await service().speak('Hello', languageCode: 'en'), VoiceOutcome.spoken);
      expect(a.engine, _google);

      final none = _Android()
        ..dead = true
        ..broken.add(_google)
        ..install();
      final v = service();
      expect(await v.speak('Hello', languageCode: 'en'), VoiceOutcome.failed);
      expect(v.problem.value, VoiceProblem.noVoice);
      expect(none.spoken, isEmpty);
    });

    test('a playback error: tried again with a voice on the phone', () async {
      final a = _Android()
        ..script = ['error', 'ok']
        ..voices = [
          {'name': 'bn-online', 'locale': 'bn-BD', 'network_required': '1', 'quality': 'very high', 'features': ''},
          {'name': 'bn-missing', 'locale': 'bn-BD', 'network_required': '0', 'quality': 'high', 'features': 'notInstalled'},
          {'name': 'bn-local', 'locale': 'bn-BD', 'network_required': '0', 'quality': 'normal', 'features': ''},
        ]
        ..install();
      expect(await service().speak('হ্যালো', languageCode: 'bn'), VoiceOutcome.spoken);
      expect(a.log, contains('setVoice'));
      expect(a.spoken, hasLength(2));
    });

    for (final how in ['error', 'silence', 'refused']) {
      test('$how: speak() still ends, says why, and the next reply works', () async {
        final a = _Android()..script = [how];
        a.install();
        final v = service();
        expect(await v.speak('one', languageCode: 'en').timeout(const Duration(seconds: 2)), VoiceOutcome.failed);
        expect(v.problem.value, VoiceProblem.playbackFailed);
        expect(v.speaking.value, isFalse);
        expect(await v.speak('two', languageCode: 'en'), VoiceOutcome.spoken);
        expect(v.problem.value, isNull);
      });
    }
  });

  test('disposal stops the voice; the log never contains what was said', () async {
    final a = _Android()..script = ['hold'];
    a.install();
    final v = service();
    final r = v.speak('secret 4512', languageCode: 'en');
    await untilTalking(a);
    v.dispose();
    expect(await r, VoiceOutcome.interrupted);
    await tick();
    expect(a.talking, isFalse);
    expect(v.events.join('\n'), contains('disposed'));
    expect(v.events.join('\n'), isNot(anyOf(contains('secret'), contains('4512'))));
    final report = buildVoiceReport(
      env: const {'mediaVolume': '0/15', 'mediaMuted': true, 'audioOutputs': ['bluetooth']},
      speech: const SpeechDiagnostics(initialised: true, hasPermission: true, locales: [], lastError: null, maxLevel: 0),
      speechLocale: 'bn-BD',
      voiceEvents: v.events,
    );
    expect(report, allOf(contains('Media volume: 0/15 (MUTED)'), contains('Sound outputs: bluetooth'), contains('playback started')));
  });

  group('in the app', () {
    setUpAll(() async {
      DhakaTime.ensureInitialized();
      await initializeDateFormatting('en');
    });

    Future<(SilentVoiceReplyService, _Mic)> home(WidgetTester tester, VoiceOutcome outcome) async {
      SharedPreferences.setMockInitialValues({'settings.locale': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final voice = SilentVoiceReplyService()..outcome = outcome;
      final mic = _Mic();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
          reminderSchedulerProvider.overrideWithValue(NoopReminderScheduler()),
          recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
          speechServiceProvider.overrideWithValue(mic),
          voiceReplyProvider.overrideWithValue(voice),
          inboxItemsProvider.overrideWith((ref) => Stream.value(const <InboxItem>[])),
          registeredUidProvider.overrideWithValue(null),
        ],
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
          home: const Scaffold(body: HomeScreen()),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('homeMic')));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return (voice, mic);
    }

    testWidgets('a spoken request: the reply is shown and spoken, then Bolo listens again', (tester) async {
      final (voice, mic) = await home(tester, VoiceOutcome.spoken);
      expect(voice.spoken, hasLength(1));
      expect(mic.starts, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });

    testWidgets('interrupted: the old request does not touch the microphone', (tester) async {
      final (voice, mic) = await home(tester, VoiceOutcome.interrupted);
      expect(voice.spoken, hasLength(1));
      expect(mic.starts, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });

    testWidgets('not heard: the text stays and Bolo says why', (tester) async {
      final (voice, _) = await home(tester, VoiceOutcome.interrupted);
      expect(find.byKey(const ValueKey('voiceProblem')), findsNothing);
      voice.problem.value = VoiceProblem.noVoice;
      await tester.pump();
      expect(find.byKey(const ValueKey('voiceProblem')), findsOneWidget);
      expect(find.byKey(const ValueKey('turn1')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });
  });
}
