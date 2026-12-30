// v1.9.1: the screen says only what is true. "Microphone is on" needs an open
// microphone, "thinking" needs a running request, and nothing hides
// "listening" or "speaking" (docs/35).
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/working.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/voice/bolo_character.dart';
import 'package:bolo_app/features/voice/bolo_orb.dart';
import 'package:bolo_app/features/voice/face_mood.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:bolo_app/features/voice/voice_reply.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

class _Speech implements SpeechService {
  final _c = StreamController<SpeechState>.broadcast();
  Completer<bool>? gate;
  int inits = 0, starts = 0, stops = 0;
  void emit(SpeechState s) => _c.add(s);
  @override
  Stream<SpeechState> get states => _c.stream;
  @override
  SpeechFailure? get initFailure => null;
  @override
  Future<bool> init() async {
    inits++;
    return gate == null ? true : gate!.future;
  }

  @override
  Future<List<String>> localeIds() async => const ['bn_BD'];
  @override
  Future<void> start({required String localeId}) async {
    starts++;
    emit(const SpeechState(listening: true));
  }

  @override
  Future<void> stop() async => stops++;
  @override
  Future<void> cancel() async {}
  @override
  Future<SpeechDiagnostics> diagnostics() => throw UnimplementedError();
  @override
  void dispose() {}
}

class _Voice implements VoiceReplyService {
  @override
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  @override
  final ValueNotifier<VoiceProblem?> problem = ValueNotifier(null);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// The wake word listener keeps the microphone until [free].
class _BusyMic extends FakeDeviceBridge {
  bool free = false;
  @override
  Future<bool> wakeMicInUse() async => !free;
}

Future<ProviderContainer> _container(_Speech s, {DeviceBridge? device, _Voice? voice}) async {
  SharedPreferences.setMockInitialValues({'settings.voiceReplies': false, 'settings.locale': 'en'});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    speechServiceProvider.overrideWithValue(s),
    deviceBridgeProvider.overrideWithValue(device ?? FakeDeviceBridge()),
    voiceReplyProvider.overrideWithValue(voice ?? _Voice()),
    recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
    reminderSchedulerProvider.overrideWithValue(NoopReminderScheduler()),
    registeredUidProvider.overrideWithValue(null),
    clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 30, 4)),
  ]);
  addTearDown(c.dispose);
  return c;
}

Future<void> _home(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      theme: BoloTheme.dark(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(body: HomeScreen()),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
}

FaceExpression _face(WidgetTester t) => t.widget<BoloOrb>(find.byType(BoloOrb).first).expression;

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
  });

  group('starting to listen', () {
    test('two quick taps start one session, not two', () async {
      final s = _Speech()..gate = Completer<bool>();
      final c = await _container(s);
      final ctl = c.read(captureControllerProvider.notifier);
      final a = ctl.toggleListening();
      final b = ctl.toggleListening();
      s.gate!.complete(true);
      await Future.wait([a, b]);
      expect(s.starts, 1);
      expect(c.read(captureControllerProvider).phase, CapturePhase.listening);
    });

    test('a tap while the microphone is still being freed cancels: it never opens', () async {
      final s = _Speech();
      final mic = _BusyMic();
      final c = await _container(s, device: mic);
      final ctl = c.read(captureControllerProvider.notifier);
      final starting = ctl.toggleListening();
      await _settle();
      expect(c.read(captureControllerProvider).phase, CapturePhase.listening);
      await ctl.toggleListening(); // "stop"
      mic.free = true;
      await starting;
      expect(s.starts, 0);
      expect(c.read(captureControllerProvider).phase, CapturePhase.idle);
    });

    test('after a cancelled start, the next tap listens normally', () async {
      final s = _Speech();
      final mic = _BusyMic();
      final c = await _container(s, device: mic);
      final ctl = c.read(captureControllerProvider.notifier);
      final starting = ctl.toggleListening();
      await _settle();
      await ctl.toggleListening();
      mic.free = true;
      await starting;
      await ctl.toggleListening();
      expect(s.starts, 1);
    });
  });

  group('the recognizer itself', () {
    const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Future<void> native(String method, Object arg) =>
        messenger.handlePlatformMessage(channel.name, channel.codec.encodeMethodCall(MethodCall(method, arg)), (_) {});

    test('the microphone counts as open only once sound arrives', () async {
      var listens = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'listen') listens++;
        return call.method == 'locales' ? ['bn_BD:Bangla'] : true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final service = PlatformSpeechService();
      final seen = <SpeechState>[];
      final sub = service.states.listen(seen.add);
      addTearDown(sub.cancel);
      await service.start(localeId: 'bn-BD');
      await _settle();
      expect(seen.last.listening, isTrue);
      expect(seen.last.micOpen, isFalse, reason: 'asked for, not confirmed');
      await native('notifyStatus', 'listening');
      await _settle();
      expect(seen.last.micOpen, isFalse, reason: 'the plugin says this before Android has answered');
      await native('soundLevelChange', 3.0);
      await _settle();
      expect(seen.last.micOpen, isTrue, reason: 'sound arrives: the microphone is on');
      await native('notifyStatus', 'notListening');
      await _settle();
      expect((seen.last.listening, seen.last.micOpen), (false, false));

      // A recognizer that never reports sound: open after a short wait.
      await service.start(localeId: 'bn-BD');
      await native('notifyStatus', 'listening');
      await _settle();
      expect(seen.last.micOpen, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 1700));
      expect(seen.last.micOpen, isTrue);
      await native('notifyStatus', 'notListening');

      // Cancelled while still preparing: Android is never asked to listen.
      listens = 0;
      final starting = service.start(localeId: 'bn-BD');
      await service.cancel();
      await starting;
      expect(listens, 0);
      expect(seen.last.listening, isFalse);
    });
  });

  group('Home', () {
    testWidgets('says "Microphone is on" only when it is', (tester) async {
      final s = _Speech();
      final c = await _container(s);
      await _home(tester, c);
      await c.read(captureControllerProvider.notifier).toggleListening();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('micLive')), findsNothing);
      expect(find.text('Turning the microphone on…'), findsOneWidget);
      expect(find.textContaining('Listening'), findsNothing);
      expect(_face(tester), isNot(FaceExpression.listening));
      s.emit(const SpeechState(listening: true, micOpen: true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('micLive')), findsOneWidget);
      expect(_face(tester), FaceExpression.listening);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a "done!" face never hides listening or speaking', (tester) async {
      final s = _Speech();
      final voice = _Voice();
      final c = await _container(s, voice: voice);
      await _home(tester, c);
      c.read(faceMoodProvider.notifier).flash(FaceExpression.success);
      await tester.pump();
      expect(_face(tester), FaceExpression.success);
      voice.speaking.value = true;
      await tester.pump();
      expect(_face(tester), FaceExpression.speaking);
      voice.speaking.value = false;
      await c.read(captureControllerProvider.notifier).toggleListening();
      s.emit(const SpeechState(listening: true, micOpen: true));
      await tester.pump();
      await tester.pump();
      expect(_face(tester), FaceExpression.listening);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a slow action shows thinking, then stops, also when it fails', (tester) async {
      final c = await _container(_Speech());
      await _home(tester, c);
      final work = Completer<void>();
      final run = c.read(workingProvider.notifier).during(() => work.future);
      unawaited(run.catchError((Object _) {}));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_face(tester), FaceExpression.idle, reason: 'no flash for quick actions');
      await tester.pump(const Duration(milliseconds: 150));
      expect(_face(tester), FaceExpression.thinking);
      work.completeError(StateError('x'));
      await tester.pump();
      await tester.pump();
      expect(_face(tester), FaceExpression.idle);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('a wake session outlasts a reply longer than 30 seconds', (tester) async {
    final voice = _Voice();
    final c = await _container(_Speech(), voice: voice);
    c.read(wakeSessionProvider.notifier).begin(locked: false);
    voice.speaking.value = true;
    await tester.pump(const Duration(seconds: 33));
    expect(c.read(wakeSessionProvider).active, isTrue);
    voice.speaking.value = false;
    await tester.pump(const Duration(seconds: 6));
    expect(c.read(wakeSessionProvider).active, isFalse);
  });
}
