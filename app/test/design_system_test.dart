// v1.6 design system: theme setting, colour contrast, Bolo's character
// (states, animation budget), and layouts in both themes and languages.
import 'dart:async';
import 'dart:math' as math;

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/home/conversation_view.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/settings/settings_screen.dart';
import 'package:bolo_app/features/voice/bolo_character.dart';
import 'package:bolo_app/features/voice/bolo_orb.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:bolo_app/features/voice/voice_reply.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

// Monday 2026-11-30, 10:00 in Dhaka.
final _now = DateTime.utc(2026, 11, 30, 4, 0);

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
  Future<void> start({required String localeId}) async {}
  @override
  Future<void> stop() async {}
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
  Future<bool> isAvailable(String languageCode) async => true;
  @override
  Future<VoiceOutcome> speak(String text, {required String languageCode}) async => VoiceOutcome.spoken;
  @override
  final ValueNotifier<VoiceProblem?> problem = ValueNotifier(null);
  @override
  List<String> get events => const [];
  @override
  Future<void> stop() async {}
}

/// WCAG 2 contrast ratio.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Future<ProviderContainer> _pump(WidgetTester tester, Widget child,
    {required String lang, required bool dark, double scale = 1, Size size = const Size(320, 568), Map<String, Object> prefs = const {}}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'settings.voiceReplies': false, 'settings.locale': lang, ...prefs});
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
    clockProvider.overrideWithValue(() => _now),
    deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
    reminderSchedulerProvider.overrideWithValue(NoopReminderScheduler()),
    recordsRepositoryProvider.overrideWithValue(FakeRecordsRepository()),
    speechServiceProvider.overrideWithValue(_Speech()),
    voiceReplyProvider.overrideWithValue(_Voice()),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: dark ? BoloTheme.dark() : BoloTheme.light(),
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: c!),
      home: Scaffold(body: child),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 50));
  return container;
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('theme setting', () {
    Future<ProviderContainer> container(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      return c;
    }

    test('nothing stored: stays dark, as every build before v1.6', () async {
      final c = await container({});
      expect(c.read(themeModeProvider), ThemeMode.dark);
    });

    test('a broken stored value falls back to dark', () async {
      final c = await container({ThemeModeNotifier.prefsKey: 'purple'});
      expect(c.read(themeModeProvider), ThemeMode.dark);
    });

    test('the choice is stored on the phone and read back', () async {
      final c = await container({});
      await c.read(themeModeProvider.notifier).set(ThemeMode.light);
      expect(c.read(themeModeProvider), ThemeMode.light);
      expect(c.read(sharedPreferencesProvider).getString(ThemeModeNotifier.prefsKey), 'light');
      await c.read(themeModeProvider.notifier).set(ThemeMode.system);
      expect(c.read(sharedPreferencesProvider).getString(ThemeModeNotifier.prefsKey), 'system');
    });

    test('changing the theme touches no other setting', () async {
      final c = await container({'settings.locale': 'en', 'settings.speechLocale': 'bn-BD'});
      await c.read(themeModeProvider.notifier).set(ThemeMode.light);
      expect(c.read(localeProvider).languageCode, 'en');
      expect(c.read(speechLocaleProvider), 'bn-BD');
    });
  });

  group('colour contrast (WCAG AA)', () {
    for (final (name, theme) in [('dark', BoloTheme.dark()), ('light', BoloTheme.light())]) {
      final s = theme.colorScheme;
      final p = theme.extension<BoloPalette>()!;
      test('$name: text on every surface ≥ 4.5', () {
        for (final bg in [s.surface, s.surfaceContainerLowest, s.surfaceContainerLow, s.surfaceContainer, s.surfaceContainerHigh]) {
          expect(_contrast(s.onSurface, bg), greaterThanOrEqualTo(4.5), reason: 'onSurface on $bg');
          expect(_contrast(s.onSurfaceVariant, bg), greaterThanOrEqualTo(4.5), reason: 'onSurfaceVariant on $bg');
        }
      });

      test('$name: buttons and bubbles ≥ 4.5', () {
        expect(_contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
        expect(_contrast(s.onPrimaryContainer, s.primaryContainer), greaterThanOrEqualTo(4.5));
        expect(_contrast(s.onError, s.error), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onUserBubble, p.userBubble), greaterThanOrEqualTo(4.5));
        expect(_contrast(s.onSurface, p.assistantBubble), greaterThanOrEqualTo(4.5));
        expect(_contrast(s.onInverseSurface, s.inverseSurface), greaterThanOrEqualTo(4.5));
      });

      test('$name: status and money colours readable as text on cards ≥ 4.5', () {
        final card = name == 'dark' ? s.surfaceContainerLow : s.surfaceContainerLowest;
        for (final c in [p.accent, p.sky, p.success, p.warning, p.receive, p.pay, s.error, p.spark]) {
          expect(_contrast(c, card), greaterThanOrEqualTo(4.5), reason: '$c on $card');
        }
      });
    }

    // v1.8: the founder moved the dark theme from indigo (#011A62) to obsidian.
    test('the dark theme is Bolo\'s obsidian #0B0912', () {
      expect(BoloTheme.dark().scaffoldBackgroundColor, const Color(0xFF0B0912));
    });
  });

  group('Bolo character states', () {
    test('the yellow marks (success) appear only in the success state', () {
      for (final e in FaceExpression.values) {
        final pose = CharacterPose.target(e, 0.7, 0.5, null);
        if (e == FaceExpression.success) {
          expect(pose.sparks, 1);
        } else {
          expect(pose.sparks, 0, reason: '$e must not look like a finished action');
        }
      }
    });

    test('each state is visibly different', () {
      final poses = {for (final e in FaceExpression.values) e: CharacterPose.target(e, 0, 0.5, null)};
      expect(poses[FaceExpression.listening]!.mic, 1);
      expect(poses[FaceExpression.thinking]!.dots, 1);
      expect(poses[FaceExpression.thinking]!.orbit, 1);
      expect(poses[FaceExpression.clarify]!.question, 1);
      expect(poses[FaceExpression.error]!.eyeSad, 1);
      expect(poses[FaceExpression.error]!.warm, 1);
      expect(poses[FaceExpression.speaking]!.mouthOpen, greaterThan(0));
      for (final a in FaceExpression.values) {
        for (final b in FaceExpression.values) {
          if (a.index < b.index) expect(poses[a]!.closeTo(poses[b]!), isFalse, reason: '$a vs $b');
        }
      }
    });

    testWidgets('idle: the animation stops once Bolo has settled (no frames while idle)', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Center(child: BoloCharacter(expression: FaceExpression.idle, size: 200))));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('listening keeps animating; back to idle it stops again', (tester) async {
      Widget at(FaceExpression e) => MaterialApp(home: Center(child: BoloCharacter(expression: e, size: 200)));
      await tester.pumpWidget(at(FaceExpression.listening));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpWidget(at(FaceExpression.idle));
      // Sample 6 s: idle may blink (a short burst) but must not run on.
      var busy = 0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (tester.binding.hasScheduledFrame) busy++;
      }
      expect(busy, lessThan(25), reason: 'idle animated in $busy of 60 samples');
    });

    testWidgets('reduced motion: a still picture, even while listening', (tester) async {
      await tester.pumpWidget(const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: Center(child: BoloCharacter(expression: FaceExpression.thinking, size: 200))),
      ));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('message avatars and the nav icon never animate', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Center(child: BoloCharacter(expression: FaceExpression.speaking, size: 30, badge: true, animate: false))));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  for (final dark in [true, false]) {
    final themeName = dark ? 'dark' : 'light';
    for (final lang in ['bn', 'en']) {
      testWidgets('Home on a small phone with 2× text · $themeName · $lang', (tester) async {
        await _pump(tester, const HomeScreen(), lang: lang, dark: dark, scale: 2);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('boloOrb')), findsOneWidget);
        expect(find.byKey(const ValueKey('homeMic')), findsOneWidget);
        expect(find.byKey(const ValueKey('homeTypeField')), findsOneWidget);
        expect(find.byIcon(Icons.smart_toy_rounded), findsNothing, reason: 'no generic robot icon');
      });

      testWidgets('Home over the lock screen shows no composer or totals · $themeName · $lang', (tester) async {
        await _pump(tester, const HomeScreen(privacy: true), lang: lang, dark: dark, scale: 1.5);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('homeMic')), findsNothing);
        expect(find.byType(TodaySummaryView), findsNothing);
      });

      testWidgets('conversation bubbles with Bolo\'s face, long Bangla text · $themeName · $lang', (tester) async {
        final c = await _pump(tester, const SingleChildScrollView(child: _Conversation()), lang: lang, dark: dark, scale: 2);
        c.read(conversationProvider.notifier)
          ..user('কাল সকাল সাড়ে নয়টায় মায়ের ডাক্তারের অ্যাপয়েন্টমেন্টের কাগজপত্র গুছিয়ে নিয়ে যেতে হবে মনে করিয়ে দিও')
          ..assistant('ঠিক আছে, কাল সকাল ৯:৩০-এ মনে করিয়ে দেব। Save চাপলে সেভ হবে।');
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(BoloCharacter), findsOneWidget);
      });

      testWidgets('Settings appearance card · $themeName · $lang', (tester) async {
        final c = await _pump(tester, const SingleChildScrollView(child: AppearanceCard()), lang: lang, dark: dark, scale: 2);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(const ValueKey('theme-light')));
        await tester.tap(find.byKey(const ValueKey('theme-light')));
        await tester.pump();
        expect(c.read(themeModeProvider), ThemeMode.light);
      });
    }
  }

  // v1.9: the glass orb is Bolo's voice; New chat; AI replies are labelled.
  group('v1.9 orb and conversation', () {
    testWidgets('the orb: still when idle, animates while listening, still again once settled', (tester) async {
      Widget orb(FaceExpression e) => MaterialApp(home: Center(child: BoloOrb(expression: e)));
      await tester.pumpWidget(orb(FaceExpression.idle));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(orb(FaceExpression.listening));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpWidget(orb(FaceExpression.idle));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('the orb with reduced motion: a still picture, even while thinking', (tester) async {
      await tester.pumpWidget(const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: Center(child: BoloOrb(expression: FaceExpression.thinking))),
      ));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    for (final dark in [true, false]) {
      for (final lang in ['bn', 'en']) {
        final themeName = dark ? 'dark' : 'light';
        testWidgets('Home shows the orb and the headline; the robot stays in replies · $themeName · $lang', (tester) async {
          await _pump(tester, const HomeScreen(), lang: lang, dark: dark);
          expect(tester.takeException(), isNull);
          final l = lookupAppLocalizations(Locale(lang));
          expect(find.byKey(const ValueKey('boloOrb')), findsOneWidget);
          expect(find.text(l.homeHeadline), findsOneWidget);
          expect(find.byType(BoloCharacter), findsNothing, reason: 'on Home the orb is Bolo');
        });

        testWidgets('New chat clears the conversation; AI replies carry the label · $themeName · $lang', (tester) async {
          final c = await _pump(tester, const SingleChildScrollView(child: _Conversation()), lang: lang, dark: dark, scale: 1.5);
          final l = lookupAppLocalizations(Locale(lang));
          c.read(conversationProvider.notifier)
            ..user('what is photosynthesis?')
            ..assistant('Plants make food from light.', fromAi: true)
            ..assistant('ঠিক আছে।');
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('aiReplyLabel')), findsOneWidget, reason: 'only the AI reply is labelled');
          expect(find.text(l.chatAiLabel), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('newChat')));
          await tester.pump();
          expect(c.read(conversationProvider).turns, isEmpty);
          expect(find.text('Plants make food from light.'), findsNothing);
        });
      }
    }
  });
}

class _Conversation extends StatelessWidget {
  const _Conversation();
  @override
  Widget build(BuildContext context) => ConversationView(onEdit: (_) {});
}
