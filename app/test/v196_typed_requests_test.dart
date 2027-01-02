// v1.9.6 (founder's decision): after a typed request the microphone stays
// closed, also for Bolo's questions. After a spoken one it opens, as before.
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_actions.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/run_tool.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/inbox/inbox_store.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:bolo_app/features/voice/voice_reply.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

/// Hears nothing; counts how often it was opened.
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
  Future<void> start({required String localeId}) async => starts++;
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
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
  });

  late _Mic mic;
  late SilentVoiceReplyService voice;

  Future<ProviderContainer> open(WidgetTester tester, Widget home) async {
    SharedPreferences.setMockInitialValues({'settings.locale': 'en'});
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
      toolBridgeProvider.overrideWithValue(FakeToolBridge({})),
      reminderSchedulerProvider.overrideWithValue(NoopReminderScheduler()),
      recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
      speechServiceProvider.overrideWithValue(mic = _Mic()),
      voiceReplyProvider.overrideWithValue(voice = SilentVoiceReplyService()),
      inboxItemsProvider.overrideWith((ref) => Stream.value(const <InboxItem>[])),
      registeredUidProvider.overrideWithValue(null),
    ]);
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: BoloTheme.dark(),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: home),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    return c;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }

  for (final source in [RecordSource.text, RecordSource.voice]) {
    final spoken = source == RecordSource.voice;
    final starts = spoken ? 1 : 0;

    testWidgets('a missing detail, ${source.name}: microphone ${spoken ? 'opens' : 'stays closed'}', (tester) async {
      final c = await open(tester, const HomeScreen());
      unawaited(c.read(captureControllerProvider.notifier).submit('send a message to Rahim', source: source));
      await settle(tester);
      expect(c.read(captureControllerProvider).pending, isNotNull, reason: 'the question waits for an answer');
      expect(voice.spoken, hasLength(1), reason: 'still asked aloud');
      expect(mic.starts, starts);
      await close(tester);
    });

    testWidgets('"Call …?", ${source.name}: microphone ${spoken ? 'opens' : 'stays closed'}', (tester) async {
      final c = await open(tester, const HomeScreen());
      unawaited(c.read(captureControllerProvider.notifier).submit('call 01700000000', source: source));
      await settle(tester);
      expect(find.byType(CallSheet), findsOneWidget);
      expect(voice.spoken, hasLength(1));
      expect(mic.starts, starts);
      await close(tester);
    });

    testWidgets('yes or no, ${source.name}: microphone ${spoken ? 'opens' : 'stays closed'}, and a tap answers', (tester) async {
      bool? answer;
      await open(
        tester,
        Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () async => answer = await FlutterToolUi(context, ref, spoken: spoken).confirm('Send it?', lang: 'en'),
            child: const Text('go'),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await settle(tester);
      expect(voice.spoken, hasLength(1));
      expect(mic.starts, starts);
      expect(find.textContaining('say yes or no'), spoken ? findsOneWidget : findsNothing);
      await tester.tap(find.text('Yes'));
      await settle(tester);
      expect(answer, isTrue);
      await close(tester);
    });
  }

  testWidgets('a typed answer to a spoken request closes the voice conversation', (tester) async {
    final c = await open(tester, const HomeScreen());
    final capture = c.read(captureControllerProvider.notifier);
    unawaited(capture.submit('send a message', source: RecordSource.voice));
    await settle(tester);
    expect(mic.starts, 1);
    unawaited(capture.submit('Rahim', source: RecordSource.text));
    await settle(tester);
    expect(voice.spoken, hasLength(2), reason: 'the next question');
    expect(mic.starts, 1, reason: 'the user is typing now');
    await close(tester);
  });
}
