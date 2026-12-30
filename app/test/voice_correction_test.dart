// "Correct by voice" on the confirmation card (docs/14 § 14.4).
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/conversation/follow_up.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Speech implements SpeechService {
  _Speech({this.script = const [], this.initFails = false});
  final List<SpeechState> script;
  final bool initFails;
  int cancels = 0;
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
  Future<void> cancel() async => cancels++;
  @override
  Future<SpeechDiagnostics> diagnostics() => throw UnimplementedError();
  @override
  void dispose() {}
}

// Monday 2026-11-30, 10:00 in Dhaka.
var _now = DateTime.utc(2026, 11, 30, 4, 0);

const _reminder = ParsedCommand(
  intent: CommandIntent.createReminder,
  title: 'call Rahim',
  date: '2026-12-01',
  time: '10:00',
  transcript: 'Remind me to call Rahim tomorrow at 10 AM',
  source: RecordSource.voice,
);

Future<(ProviderContainer, _Speech)> _container({_Speech? speech}) async {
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
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('the correction window (one sentence)', () {
    test('"make it 11" → a new card at 11:00, same day and title', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'en');
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      final p = c.cap.proposal!;
      expect(p.intent, CommandIntent.createReminder);
      expect(p.time, '11:00');
      expect(p.date, '2026-12-01');
      expect(p.title, 'call Rahim');
      expect(c.cap.correction, isNull, reason: 'used up');
      expect(c.cap.message, CaptureMessage.none);
    });

    test('no cue word is needed after the tap ("11 te koro", "শুক্রবার")', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'bn');
      await c.ctl.submit('11 te koro', source: RecordSource.voice);
      expect(c.cap.proposal?.time, '11:00');
      c.ctl.startCorrection(_reminder, lang: 'bn');
      await c.ctl.submit('শুক্রবার', source: RecordSource.voice);
      expect(c.cap.proposal?.date, '2026-12-04');
      expect(c.cap.proposal?.time, '10:00');
    });

    test('the user\'s edits on the card are kept', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder.copyWith(title: 'call Rahim about rent'), lang: 'en');
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.title, 'call Rahim about rent');
    });

    test('money: a new amount', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(
        const ParsedCommand(intent: CommandIntent.addExpense, title: 'lunch', amountPoisha: 25000, date: '2026-11-30'),
        lang: 'en',
      );
      await c.ctl.submit('300', source: RecordSource.voice);
      expect(c.cap.proposal?.amountPoisha, 30000);
      expect(c.cap.proposal?.title, 'lunch');
    });

    test('not understood: the same card again, with a message', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'en');
      await c.ctl.submit('torch jalao', source: RecordSource.voice);
      expect(c.cap.toolCall, isNull, reason: 'the sentence was meant as a correction');
      expect(c.cap.proposal?.time, '10:00');
      expect(c.cap.proposal?.title, 'call Rahim');
      expect(c.cap.message, CaptureMessage.correctionNotUnderstood);
    });

    test('"থাক" drops it: no card, nothing saved', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'bn');
      await c.ctl.submit('থাক', source: RecordSource.voice);
      expect(c.cap.proposal, isNull);
      expect(c.cap.toolCall?.args[cancelArg], isTrue);
      expect(c.cap.correction, isNull);
    });

    test('silence: the same card again', () async {
      final speech = _Speech(
        script: const [SpeechState(error: 'error_speech_timeout', failure: SpeechFailure.noSpeech)],
      );
      final (c, _) = await _container(speech: speech);
      c.ctl.startCorrection(_reminder, lang: 'en');
      await c.ctl.toggleListening();
      await _settle();
      expect(c.cap.proposal?.time, '10:00');
      expect(c.cap.correction, isNull);
    });

    test('the mic cannot start: the same card again, with the mic message', () async {
      final (c, _) = await _container(speech: _Speech(initFails: true));
      c.ctl.startCorrection(_reminder, lang: 'en');
      await c.ctl.toggleListening();
      expect(c.cap.proposal?.time, '10:00');
      expect(c.cap.correction, isNull);
      expect(c.cap.message, CaptureMessage.micPermission);
    });

    test('only one sentence: a later "make it 12" changes nothing', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'en');
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      c.ctl.proposalClosed(saved: false); // the user cancelled the corrected card
      await c.ctl.submit('make it 12', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder));
    });
  });

  group('the window never outlives its purpose', () {
    test('after 2 minutes it is dropped and the text is a new request', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'en');
      _now = _now.add(questionExpiry + const Duration(seconds: 1));
      await c.ctl.submit('torch jalao', source: RecordSource.voice);
      expect(c.cap.toolCall?.id, Tools.flashlight);
      expect(c.cap.correction, isNull);
    });

    test('leaving the app forgets it: no card comes back', () async {
      final speech = _Speech();
      final (c, _) = await _container(speech: speech);
      c.ctl.startCorrection(_reminder, lang: 'en');
      await c.ctl.toggleListening();
      await c.ctl.cancelListening();
      expect(speech.cancels, 1);
      expect(c.cap.correction, isNull);
      expect(c.cap.proposal, isNull);
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder));
    });

    test('a locked wake session drops it', () async {
      final (c, _) = await _container();
      c.ctl.startCorrection(_reminder, lang: 'en');
      c.ctl.resetConversation(); // what HomeShell does for a locked session
      expect(c.cap.correction, isNull);
      await c.ctl.submit('make it 11', source: RecordSource.voice);
      expect(c.cap.proposal?.intent, isNot(CommandIntent.createReminder));
    });
  });

  group('the button on the card', () {
    Future<CardResult?> open(WidgetTester tester, ParsedCommand proposal, {required bool allow, bool locked = false, String? editTitle}) async {
      CardResult? result;
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()..locked = locked),
            clockProvider.overrideWithValue(() => _now),
            openLedgerProvider.overrideWith((ref) => Stream.value(const <LedgerEntry>[])),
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
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => TextButton(
                  onPressed: () async => result = await showProposalCard(context, ref, proposal, allowVoiceCorrection: allow),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      if (editTitle != null) {
        await tester.enterText(find.widgetWithText(TextField, proposal.title), editTitle);
        await tester.pumpAndSettle();
      }
      final button = find.byKey(const ValueKey('correctByVoice'));
      if (button.evaluate().isEmpty) return null;
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('on a proposed card it hands back the draft with the user\'s edits', (tester) async {
      final r = await open(tester, _reminder, allow: true, editTitle: 'call Rahim about rent');
      expect(r?.outcome, CardOutcome.correctByVoice);
      expect(r?.draft?.title, 'call Rahim about rent');
      expect(find.byType(ConfirmationSheet), findsNothing, reason: 'the card closed; nothing saved');
    });

    testWidgets('not on manual-entry cards, and not on cards it can\'t correct', (tester) async {
      expect(await open(tester, _reminder, allow: false), isNull);
      expect(find.byKey(const ValueKey('correctByVoice')), findsNothing);
      expect(await open(tester, const ParsedCommand(intent: CommandIntent.unknown, title: 'x'), allow: true), isNull);
      expect(find.byKey(const ValueKey('correctByVoice')), findsNothing);
    });

    testWidgets('a locked phone shows no card, so no button', (tester) async {
      expect(await open(tester, _reminder, allow: true, locked: true), isNull);
      expect(find.byType(ConfirmationSheet), findsNothing);
    });

    test('which cards support it', () {
      expect(supportsVoiceCorrection(CommandIntent.createReminder), isTrue);
      expect(supportsVoiceCorrection(CommandIntent.createTask), isTrue);
      expect(supportsVoiceCorrection(CommandIntent.addExpense), isTrue);
      expect(supportsVoiceCorrection(CommandIntent.unknown), isFalse);
      expect(supportsVoiceCorrection(CommandIntent.querySummary), isFalse);
    });
  });
}
