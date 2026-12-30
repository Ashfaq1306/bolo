// Ecosystem design pass (docs/32): Home's focus, You as a short list, what is
// coming below the user's content, and the honest Bolo Home concept page.
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/core/widgets/bolo_widgets.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/assistant_settings_card.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/profile/profile_card.dart';
import 'package:bolo_app/features/assistant/memory/memory_card.dart';
import 'package:bolo_app/features/voice/voice_check_card.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/devices/bolo_home_screen.dart';
import 'package:bolo_app/features/devices/device_preview_screens.dart';
import 'package:bolo_app/features/devices/pairing_preview_screen.dart';
import 'package:bolo_app/features/security/lock_screen.dart';
import 'package:bolo_app/features/explore/explore_screen.dart';
import 'package:bolo_app/features/explore/feature_search.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/money/money_screen.dart';
import 'package:bolo_app/features/plan/daily_planner_screen.dart';
import 'package:bolo_app/features/plans/plans_screen.dart';
import 'package:bolo_app/features/inbox/inbox_store.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/settings/privacy_card.dart';
import 'package:bolo_app/features/settings/settings_screen.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:bolo_app/features/shell/feature_widgets.dart';
import 'package:bolo_app/features/tasks/tasks_screen.dart';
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

/// Holds one capture state (no microphone).
class _Capture extends CaptureController {
  _Capture(this.initial);
  final CaptureState initial;
  @override
  CaptureState build() => initial;
}

FakeRecordsRepository _withRecords() => FakeRecordsRepository()
  ..reminders['r'] = Reminder(id: 'r', title: 'ওষুধ', remindAt: _now.add(const Duration(hours: 5)))
  ..expenses['e'] = Expense(id: 'e', amountPoisha: 25000, spentAt: _now)
  ..ledger['a'] = const LedgerEntry(id: 'a', direction: LedgerDirection.receivable, person: 'রহিম', amountPoisha: 50000)
  ..ledger['b'] = const LedgerEntry(id: 'b', direction: LedgerDirection.payable, person: 'করিম', amountPoisha: 20000);

Future<ProviderContainer> _pump(WidgetTester tester, Widget child,
    {String lang = 'en',
    bool dark = true,
    double scale = 1,
    Size size = const Size(400, 860),
    CaptureState? capture,
    List<InboxItem> inbox = const [],
    FakeRecordsRepository? repo,
    Map<String, Object> prefs = const {}}) async {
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
    recordsRepositoryProvider.overrideWithValue(repo ?? FakeRecordsRepository()),
    speechServiceProvider.overrideWithValue(_Speech()),
    voiceReplyProvider.overrideWithValue(_Voice()),
    inboxItemsProvider.overrideWith((ref) => Stream.value(inbox)),
    registeredUidProvider.overrideWithValue(null), // a guest: no Firebase here
    if (capture != null) captureControllerProvider.overrideWith(() => _Capture(capture)),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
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
  await tester.pump(const Duration(milliseconds: 500));
  return container;
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  double boloSize(WidgetTester t) => t.widget<BoloOrb>(find.byKey(const ValueKey('boloOrb'))).size;

  group('Home gives the room to what matters now', () {
    testWidgets('a conversation makes Bolo small and hides the headline', (tester) async {
      final c = await _pump(tester, const HomeScreen());
      final l = lookupAppLocalizations(const Locale('en'));
      final alone = boloSize(tester);
      expect(find.text(l.homeHeadline), findsOneWidget);
      c.read(conversationProvider.notifier)
        ..user('hello')
        ..assistant('Hello!');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(l.homeHeadline), findsNothing);
      expect(boloSize(tester), lessThan(alone * 0.75));
    });

    testWidgets('while listening: Bolo grows, the microphone is announced, the summary steps back', (tester) async {
      await _pump(tester, const HomeScreen(), repo: _withRecords(), capture: const CaptureState(phase: CapturePhase.listening, transcript: 'remind me'));
      expect(find.byKey(const ValueKey('micLive')), findsOneWidget);
      expect(find.text('remind me'), findsOneWidget);
      expect(find.byType(TodaySummaryView), findsNothing);
      expect(find.byKey(const ValueKey('homeMic')), findsOneWidget, reason: 'stop is always there');
      expect(boloSize(tester), greaterThan(260));
    });

    testWidgets('thinking (e.g. a typed sentence) does not make the page jump', (tester) async {
      await _pump(tester, const HomeScreen(), repo: _withRecords());
      final idle = boloSize(tester);
      await _pump(tester, const HomeScreen(), repo: _withRecords(), capture: const CaptureState(phase: CapturePhase.thinking, transcript: 'x'));
      expect(boloSize(tester), idle);
      expect(find.byType(TodaySummaryView, skipOffstage: false), findsOneWidget);
    });

    testWidgets('while listening: which language and how to finish, not a greyed-out button', (tester) async {
      await _pump(tester, const HomeScreen(), capture: const CaptureState(micOpen: true, phase: CapturePhase.listening));
      expect(find.byKey(const ValueKey('listeningHint')), findsOneWidget);
      expect(find.byKey(const ValueKey('speechLanguageChip')), findsNothing);
      await _pump(tester, const HomeScreen());
      expect(find.byKey(const ValueKey('listeningHint')), findsNothing);
      expect(find.byKey(const ValueKey('speechLanguageChip')), findsOneWidget);
    });

    testWidgets('in a conversation Bolo sits beside its words, and a new reply comes into view', (tester) async {
      final c = await _pump(tester, const HomeScreen(), size: const Size(360, 640));
      final chat = c.read(conversationProvider.notifier);
      Future<void> settle() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      chat.user('hello');
      await settle();
      final orb = tester.getRect(find.byKey(const ValueKey('boloOrb')));
      expect(tester.getTopLeft(find.byKey(const ValueKey('speechLanguageChip'))).dx, greaterThan(orb.right));
      final composer = tester.getTopLeft(find.byKey(const ValueKey('homeTypeField'))).dy;

      chat.assistant('A reply of several lines. ' * 5);
      await settle();
      expect(tester.getBottomLeft(find.byKey(const ValueKey('turn1'))).dy, lessThanOrEqualTo(composer));

      // Longer than the screen: it starts at the beginning, not the end.
      chat.assistant('A very long reply. ' * 120);
      await settle();
      expect(tester.getTopLeft(find.byKey(const ValueKey('turn2'))).dy, inInclusiveRange(-1, composer));
      expect(tester.takeException(), isNull);
    });

    testWidgets('no microphone sign when it is off', (tester) async {
      await _pump(tester, const HomeScreen());
      expect(find.byKey(const ValueKey('micLive')), findsNothing);
      await _pump(tester, const HomeScreen(), capture: const CaptureState(phase: CapturePhase.thinking));
      expect(find.byKey(const ValueKey('micLive')), findsNothing);
    });

    testWidgets('one spending line instead of four money tiles', (tester) async {
      await _pump(tester, const Material(child: SingleChildScrollView(child: TodaySummaryView())), repo: _withRecords());
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.byKey(const ValueKey('homeSpending')), findsOneWidget);
      expect(find.byType(StatTile), findsNothing);
      expect(find.text(l.toReceive), findsNothing);
      expect(find.text('ওষুধ'), findsOneWidget);
    });
  });

  testWidgets('Finance shows what is owed both ways, only when something is', (tester) async {
    await _pump(tester, const MoneyScreen(), repo: _withRecords(), size: const Size(400, 2400));
    expect(find.descendant(of: find.byKey(const ValueKey('totalToReceive')), matching: find.textContaining('500')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('totalToPay')), matching: find.textContaining('200')), findsOneWidget);
    await _pump(tester, const MoneyScreen(), size: const Size(400, 2400));
    expect(find.byKey(const ValueKey('totalToReceive')), findsNothing);
  });

  testWidgets('what is coming sits below the user\'s own content', (tester) async {
    await _pump(
      tester,
      const TasksScreen(header: TabHeader(FeatureGroup.plan), footer: UpcomingFeatureStrip(FeatureGroup.plan)),
      size: const Size(400, 3000),
    );
    expect(tester.getTopLeft(find.byType(UpcomingFeatureStrip)).dy, greaterThan(tester.getTopLeft(find.byType(FeatureTools)).dy));
    final l = lookupAppLocalizations(const Locale('en'));
    expect(tester.getTopLeft(find.byType(UpcomingFeatureStrip)).dy, greaterThan(tester.getTopLeft(find.text(l.tasksTitle).last).dy));
  });

  group('You', () {
    // Every card of the old single page has exactly one home (Inbox also
    // shows on top while something waits).
    test('no setting was lost', () {
      final cards = [for (final p in SettingsPage.values) ...p.cards];
      for (final t in [ProfileCard, MemoryCard, AssistantSettingsCard, VoiceCheckCard, AppearanceCard, InboxCard, AppLockCard, PrivacyFactsCard]) {
        expect(cards.where((c) => c.runtimeType == t), hasLength(1), reason: '$t');
      }
      expect(cards, hasLength(15)); // v1.9.2: + app lock, + what is kept where
    });

    for (final page in SettingsPage.values) {
      testWidgets('${page.name}: opens from the list', (tester) async {
        await _pump(tester, const SettingsScreen(), size: const Size(400, 1800));
        await tester.tap(find.byKey(ValueKey('you-${page.name}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(SettingsPageScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('sentences waiting in the inbox are on top, not buried', (tester) async {
      final item = InboxItem(id: 'i', text: 'waiting sentence', createdAt: _now, fromVoice: false);
      await _pump(tester, const SettingsScreen(), size: const Size(400, 1800), inbox: [item]);
      expect(find.text('waiting sentence'), findsOneWidget);
      expect(tester.getTopLeft(find.byType(InboxCard)).dy, lessThan(tester.getTopLeft(find.byKey(const ValueKey('you-profile'))).dy));
    });

    testWidgets('Bolo Home is listed once', (tester) async {
      await _pump(tester, const SettingsScreen(footer: UpcomingFeatureStrip(FeatureGroup.you)), size: const Size(400, 1800));
      expect(find.text(lookupAppLocalizations(const Locale('en')).featureBoloHomeName), findsOneWidget);
    });

    testWidgets('the language setting still changes the app language', (tester) async {
      final c = await _pump(tester, const SettingsPageScreen(SettingsPage.look));
      expect(find.byType(LanguageSettings), findsOneWidget);
      expect(c.read(localeProvider).languageCode, 'en');
    });
  });

  group('Bolo Home is a concept, and says so', () {
    test('the registry says it does not exist yet', () {
      expect(featureById(FeatureId.boloHome).status, FeatureStatus.comingSoon);
    });

    testWidgets('no device, nothing can be pressed, no invented values', (tester) async {
      await _pump(tester, const BoloHomeScreen(), size: const Size(400, 2600));
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.homeDeviceNone), findsOneWidget);
      expect(find.text(l.homeDeviceConcept), findsOneWidget);
      expect(find.byType(FeatureStatusBadge), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('homeDevicePair'))).onPressed, isNull);
      final rows = tester.widgetList<ListTile>(find.byType(ListTile));
      expect(rows, hasLength(10));
      for (final r in rows) {
        expect(r.enabled, isFalse);
        expect(r.onTap, isNull);
        expect(r.subtitle, isNull);
        expect(r.trailing, isNull);
      }
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(Slider), findsNothing);
    });

    // v1.9.1: the steps can be read; nothing can be typed, chosen or connected.
    testWidgets('the pairing preview says so on every step and ends with no device', (tester) async {
      final c = await _pump(tester, const BoloHomeScreen(), size: const Size(400, 2600));
      final l = lookupAppLocalizations(const Locale('en'));
      final before = c.read(sharedPreferencesProvider).getKeys().toSet();
      await tester.tap(find.byKey(const ValueKey('pairPreviewOpen')));
      await tester.pumpAndSettle();
      for (var step = 1; step <= 6; step++) {
        expect(find.text(l.pairPreviewNotice), findsOneWidget, reason: 'step $step');
        expect(find.text(l.pairStepOf('$step', '6')), findsOneWidget);
        for (final t in [TextField, Switch, Slider, CircularProgressIndicator, LinearProgressIndicator]) {
          expect(find.byType(t), findsNothing, reason: '$t on step $step');
        }
        await tester.tap(find.byKey(const ValueKey('pairNext')));
        await tester.pumpAndSettle();
      }
      expect(find.byType(PairingPreviewScreen), findsNothing);
      expect(find.text(l.homeDeviceNone), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('homeDevicePair'))).onPressed, isNull);
      expect((c.read(deviceBridgeProvider) as FakeDeviceBridge).calls, isEmpty);
      expect(c.read(sharedPreferencesProvider).getKeys().toSet(), before);
    });

    // v1.9.2: the planned pages show words only, no invented device.
    testWidgets('every planned page says it is a preview and does nothing', (tester) async {
      final c = await _pump(tester, const BoloHomeScreen(), size: const Size(400, 2400));
      final l = lookupAppLocalizations(const Locale('en'));
      final before = c.read(sharedPreferencesProvider).getKeys().toSet();
      for (final p in DevicePreview.values) {
        await tester.tap(find.byKey(ValueKey('preview-${p.name}')));
        await tester.pumpAndSettle();
        expect(find.text(l.devPreviewNotice), findsOneWidget, reason: p.name);
        expect(find.text(l.homeDeviceNone), findsOneWidget, reason: p.name);
        expect(tester.widget<FilledButton>(find.byKey(const ValueKey('devicePreviewAction'))).onPressed, isNull);
        for (final t in [TextField, Switch, Slider, CircularProgressIndicator, LinearProgressIndicator]) {
          expect(find.byType(t), findsNothing, reason: '$t on ${p.name}');
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      expect((c.read(deviceBridgeProvider) as FakeDeviceBridge).calls, isEmpty);
      expect(c.read(sharedPreferencesProvider).getKeys().toSet(), before);
    });

    testWidgets('every sign is a still drawing with words, called a drawing', (tester) async {
      await _pump(tester, const BoloHomeScreen(), size: const Size(400, 2600));
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.homeSignsNote), findsOneWidget);
      for (final s in DeviceSign.values) {
        final (name, body) = s.text(l);
        expect(find.text(name), findsOneWidget);
        expect(find.text(body), findsOneWidget);
      }
      final bolos = tester.widgetList<BoloOrb>(find.byType(BoloOrb));
      expect(bolos, hasLength(5), reason: 'the microphone switch is not an app state');
      expect(bolos.every((o) => !o.animate && o.onTap == null), isTrue);
    });

    testWidgets('You opens it', (tester) async {
      await _pump(tester, const SettingsScreen(), size: const Size(400, 1800));
      await tester.tap(find.byKey(const ValueKey('you-boloHome')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(BoloHomeScreen), findsOneWidget);
    });
  });

  group('every function can be found', () {
    String first(String q) => FeatureSearch.find(q).first.id;

    test('by its own name, in either language', () {
      for (final lang in ['bn', 'en']) {
        final l = lookupAppLocalizations(Locale(lang));
        for (final e in FeatureSearch.entries) {
          expect(FeatureSearch.find(e.name(l)).map((r) => r.id), contains(e.id), reason: '$lang: ${e.name(l)}');
        }
      }
    });

    test('by everyday words, in Bangla, English and Banglish', () {
      expect(first('dhar'), 'debts');
      expect(first('ধার'), 'debts');
      expect(first('khoroch'), 'expenses');
      expect(first('dark'), 'theme');
      expect(first('receipt'), 'scan_receipt');
      expect(first('bkash'), 'money_sms');
      expect(first('backup'), 'data_management');
      expect(first('আবহাওয়া'), 'weather');
    });

    test('what works comes before what is only planned; nonsense finds nothing', () {
      final r = FeatureSearch.find('calendar');
      expect(r.first.id, 'phone_calendar');
      expect(r.map((e) => e.id), contains('calendar'));
      expect(FeatureSearch.find('zzqx'), isEmpty);
      expect(FeatureSearch.find('  '), isEmpty);
    });

    testWidgets('typing shows the result, tapping opens the exact page', (tester) async {
      await _pump(tester, const FeatureSearchScreen());
      await tester.enterText(find.byKey(const ValueKey('featureSearchField')), 'dark');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('result-theme')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.widget<SettingsPageScreen>(find.byType(SettingsPageScreen)).page, SettingsPage.look);
    });

    testWidgets('Home: search and four labelled shortcuts; none on the lock screen', (tester) async {
      await _pump(tester, const HomeScreen());
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.byKey(const ValueKey('homeSearch')), findsOneWidget);
      for (final s in [l.homeAllFunctions, l.featureNotesName, l.featureBudgetsName]) {
        expect(find.descendant(of: find.byType(HomeShortcuts), matching: find.text(s)), findsOneWidget);
      }
      await _pump(tester, const HomeScreen(privacy: true), repo: _withRecords(), prefs: {'profile.name': 'Mina'});
      expect(find.byKey(const ValueKey('homeSearch')), findsNothing);
      expect(find.byType(HomeShortcuts), findsNothing);
      expect(find.byKey(const ValueKey('homeBriefing')), findsNothing);
    });

    testWidgets('Explore lists every capability: working ones as tiles, planned ones folded', (tester) async {
      expect(ExploreScreen.catalogue.toSet(), FeatureGroup.values.toSet());
      await _pump(tester, const ExploreScreen(), size: const Size(400, 6000));
      for (final f in featureRegistry) {
        expect(find.byKey(ValueKey('feature-${f.key}')), f.status == FeatureStatus.comingSoon ? findsNothing : findsOneWidget, reason: f.key);
      }
      await tester.ensureVisible(find.byKey(const ValueKey('area-learning')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('area-learning')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('feature-study_planner')), findsOneWidget, reason: 'one area: its plans are open');
      expect(find.byKey(const ValueKey('feature-weather')), findsNothing);
    });
  });

  group('briefing on Home', () {
    testWidgets('says what is really planned, and what is next', (tester) async {
      await _pump(tester, const HomeScreen(), repo: _withRecords());
      final text = tester.widget<Text>(find.byKey(const ValueKey('homeBriefing'))).data!;
      expect(text, contains('1 thing'));
      expect(text, contains('ওষুধ'));
      expect(text, contains('3:00'));
    });

    testWidgets('it opens the daily planner', (tester) async {
      await _pump(tester, const HomeScreen(), repo: _withRecords());
      await tester.tap(find.byKey(const ValueKey('homeBriefingOpen')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(DailyPlannerScreen), findsOneWidget);
    });

    testWidgets('nothing planned: says nothing', (tester) async {
      await _pump(tester, const HomeScreen());
      expect(find.byKey(const ValueKey('homeBriefing')), findsNothing);
    });
  });

  group('Plans', () {
    testWidgets('four audiences, one real; nothing to buy and no price', (tester) async {
      await _pump(tester, const PlansScreen(), size: const Size(400, 2400));
      final l = lookupAppLocalizations(const Locale('en'));
      for (final n in [l.planFree, l.planPremium, l.planBusiness, l.planGov]) {
        expect(find.text(n), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('planCurrent')), findsOneWidget);
      expect(find.byType(FeatureStatusBadge), findsNWidgets(3));
      expect(find.byWidgetPredicate((w) => w is ButtonStyleButton), findsNothing);
      expect(find.textContaining(RegExp(r'[৳\$]|\d')), findsNothing, reason: 'no price is decided');
      expect(find.text(l.plansNotice), findsOneWidget);
    });
  });

  group('small phone, 2x text, both languages and themes', () {
    for (final (lang, dark) in [('bn', true), ('bn', false), ('en', true), ('en', false)]) {
      for (final (name, screen) in <(String, Widget)>[
        ('You', const SettingsScreen(footer: UpcomingFeatureStrip(FeatureGroup.you))),
        ('Bolo Home', const BoloHomeScreen()),
        ('Pairing preview', const PairingPreviewScreen()),
        for (final p in DevicePreview.values) ('Device/${p.name}', DevicePreviewScreen(p)),
        ('Lock screen', const LockScreen()),
        ('Plans', const PlansScreen()),
        ('Explore', const ExploreScreen()),
        ('Search', const FeatureSearchScreen()),
        ('Home', const HomeScreen()),
        for (final p in SettingsPage.values) ('You/${p.name}', SettingsPageScreen(p)),
      ]) {
        testWidgets('$name · $lang · ${dark ? 'dark' : 'light'}', (tester) async {
          await _pump(tester, screen, lang: lang, dark: dark, scale: 2, size: const Size(320, 568), repo: _withRecords());
          for (var i = 0; i < 12; i++) {
            await tester.drag(find.byType(Scrollable).first, const Offset(0, -400), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull);
        });
      }
      testWidgets('Home while listening · $lang · ${dark ? 'dark' : 'light'}', (tester) async {
        await _pump(tester, const HomeScreen(),
            lang: lang, dark: dark, scale: 2, size: const Size(320, 568), capture: const CaptureState(phase: CapturePhase.listening, transcript: 'কাল সকাল দশটায় ওষুধ খাওয়ার কথা মনে করিয়ে দিও'));
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('homeMic')), findsOneWidget);
      });
    }
  });
}
