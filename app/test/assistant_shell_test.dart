// The product shell (docs/16): five destinations, the feature registry, the
// honest status pages, Home's suggestions, and the assistant's "planned"
// answer. Nothing here may claim that an unbuilt capability works.
import 'dart:convert';
import 'dart:io';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_phrases.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:bolo_app/features/explore/explore_screen.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/money/money_screen.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/shell/app_shell.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:bolo_app/features/shell/feature_text.dart';
import 'package:bolo_app/features/shell/feature_widgets.dart';
import 'package:bolo_app/features/shell/planned_requests.dart';
import 'package:bolo_app/features/tasks/tasks_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

final _now = DhakaTime.at(2026, 12, 2, 10);
final _en = lookupAppLocalizations(const Locale('en'));
final _bn = lookupAppLocalizations(const Locale('bn'));

/// The offline path of CaptureController.submit (as in assistant_tools_test):
/// router, record parser, then the fallback. `tool:<id>` or `record:<intent>`.
String _pipeline(String text) {
  final prepared = prepareTranscript(text);
  final english = prepared.englishReading;
  String recordIntent() {
    final i = parseOnDevice(prepared.text, _now)['intent'] as String;
    return i == 'unknown' && english != null ? parseOnDevice(english, _now)['intent'] as String : i;
  }

  final call = routeCommand(prepared.text, _now) ?? (english == null ? null : routeCommand(english, _now));
  if (call != null) return 'tool:${call.id}';
  final intent = recordIntent();
  if (intent != 'unknown') return 'record:$intent';
  final fallback = unknownFallback(prepared.text);
  return fallback == null ? 'record:unknown' : 'tool:${fallback.id}';
}

ToolCall? _fallbackCall(String text) {
  final prepared = prepareTranscript(text);
  return unknownFallback(prepared.text);
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('feature registry', () {
    test('every FeatureId has exactly one entry, with a unique stable key', () {
      final ids = featureRegistry.map((f) => f.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'duplicate registry entry');
      expect(ids.toSet(), FeatureId.values.toSet(), reason: 'an id without an entry');
      final keys = featureRegistry.map((f) => f.key).toSet();
      expect(keys.length, featureRegistry.length);
      expect(featureById(FeatureId.documentSummaries).key, 'document_summaries');
    });

    test('each area has the subsections the product structure lists', () {
      int count(ShellTab t) => featureRegistry.where((f) => f.group.tab == t).length;
      expect(count(ShellTab.plan), 10);
      expect(count(ShellTab.finance), 11); // + Money SMS (v1.4)
      expect(count(ShellTab.explore), 43); // + Phone control (7, v1.4) + find phone, type by voice, several actions (v1.5)
      expect(count(ShellTab.you), 16); // + Phone access (v1.4) + Bolo Home (concept)
      // Explore lists every group that belongs to it.
      expect(ExploreScreen.groups.toSet(), {for (final g in FeatureGroup.values) if (g.tab == ShellTab.explore) g});
    });

    test('what works today is available; what does not exist is not', () {
      for (final id in [
        FeatureId.tasks, FeatureId.reminders, FeatureId.expenses, FeatureId.debts,
        FeatureId.languages, FeatureId.speaking, FeatureId.calculations, FeatureId.emailAssist,
        // Plan v2 (docs/16 § 16.10).
        FeatureId.dailyPlanner, FeatureId.notes, FeatureId.completed,
        // Finance v2 (docs/16 § 16.11).
        FeatureId.income, FeatureId.repayments, FeatureId.monthlyReports,
        // Budgets and savings goals (docs/16 § 16.12).
        FeatureId.budgets, FeatureId.savingsGoals,
        // v1.5 (docs/16 § 16.14).
        FeatureId.financeInsights, FeatureId.routines, FeatureId.conversions, FeatureId.dataManagement,
        FeatureId.findPhone, FeatureId.typeByVoice, FeatureId.multiCommand,
      ]) {
        expect(featureById(id).status, FeatureStatus.available, reason: id.name);
      }
      for (final id in [
        FeatureId.documentSummaries, FeatureId.pdfAssistant, FeatureId.translation,
        FeatureId.calendar, FeatureId.habits, FeatureId.goals, FeatureId.plans, FeatureId.connectedServices, FeatureId.personality,
      ]) {
        expect(featureById(id).status, isNot(FeatureStatus.available), reason: id.name);
      }
      // Online answers need the one-time consent (docs/14 § 14.19).
      expect(featureById(FeatureId.weather).status, FeatureStatus.requiresSetup);
      expect(featureById(FeatureId.weather).setup, SetupRequirement.onlineAnswers);
    });

    test('entries are consistent: setup only on requiresSetup, a way in for every available feature', () {
      for (final f in featureRegistry) {
        expect(f.setup != null, f.status == FeatureStatus.requiresSetup, reason: '${f.key}: setup ⇔ requiresSetup');
        if (f.status == FeatureStatus.available) {
          expect(f.destination, isNot(FeatureDestination.none), reason: '${f.key} works but has nowhere to open');
        }
        if (f.destination == FeatureDestination.assistant) {
          expect(featureExample(_en, f.id), isNotNull, reason: '${f.key}: used by asking, needs an example');
          expect(featureExample(_bn, f.id), isNotNull);
        }
        if (f.destination.tab != null && f.destination != FeatureDestination.assistant) {
          expect(f.destination.tab, f.group.tab, reason: '${f.key} opens a different tab than it is listed on');
        }
      }
    });

    test('the tab strips never show a working feature as upcoming', () {
      for (final g in FeatureGroup.values) {
        for (final f in upcomingIn(g)) {
          expect(f.opensDirectly, isFalse, reason: f.key);
        }
      }
      expect(upcomingIn(FeatureGroup.plan).map((f) => f.id), isNot(contains(FeatureId.tasks)));
      expect(upcomingIn(FeatureGroup.finance).map((f) => f.id), isNot(contains(FeatureId.financeInsights)));
      expect(upcomingIn(FeatureGroup.plan).map((f) => f.id), contains(FeatureId.habits));
      expect(upcomingIn(FeatureGroup.finance).map((f) => f.id), isNot(contains(FeatureId.income)));
    });
  });

  group('localization', () {
    test('English and Bangla ARB files have the same keys', () {
      Set<String> keys(String lang) => (jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>)
          .keys
          .where((k) => !k.startsWith('@'))
          .toSet();
      expect(keys('bn').difference(keys('en')), isEmpty);
      expect(keys('en').difference(keys('bn')), isEmpty);
    });

    test('every feature is named and described in both languages, and actually translated', () {
      final bangla = RegExp(r'[ঀ-৿]');
      for (final id in FeatureId.values) {
        for (final l in [_en, _bn]) {
          expect(featureName(l, id).trim(), isNotEmpty, reason: id.name);
          expect(featureDescription(l, id).trim(), isNotEmpty, reason: id.name);
        }
        expect(featureName(_bn, id), isNot(featureName(_en, id)), reason: '${id.name}: untranslated name');
        expect(bangla.hasMatch(featureDescription(_bn, id)), isTrue, reason: '${id.name}: Bangla description');
      }
      for (final s in FeatureStatus.values) {
        expect(featureStatusLabel(_bn, s), isNot(featureStatusLabel(_en, s)));
      }
      for (final g in FeatureGroup.values) {
        expect(bangla.hasMatch(featureGroupName(_bn, g)), isTrue);
      }
      expect([_bn.navHome, _bn.navPlan, _bn.navFinance, _bn.navExplore, _bn.navYou].every(bangla.hasMatch), isTrue);
    });
  });

  group('Home suggestions and examples go through the real pipeline', () {
    for (final (lang, l) in [('en', _en), ('bn', _bn)]) {
      test('suggested prompts ($lang)', () {
        expect(_pipeline(l.homeSuggestToday), anyOf('tool:${Tools.queryRecords}', 'tool:${Tools.briefing}', 'record:query_summary'));
        expect(_pipeline(l.homeSuggestSpent), anyOf('tool:${Tools.queryRecords}', 'record:query_summary'));
        expect(_pipeline(l.homeSuggestExpense), 'record:add_expense');
        expect(_pipeline(l.homeSuggestRemind), 'record:create_reminder');
      });

      test('"Try saying" examples reach the capability they illustrate ($lang)', () {
        final expected = {
          FeatureId.emailAssist: ['tool:${Tools.sendEmail}'],
          FeatureId.messageDrafting: ['tool:${Tools.sendMessage}'],
          FeatureId.contactShortcuts: ['tool:${Tools.call}', 'record:call_contact'],
          FeatureId.calculations: ['tool:${Tools.calculate}'],
          FeatureId.webResearch: ['tool:${Tools.webSearch}'],
          FeatureId.generalQuestions: ['tool:${Tools.lookup}'],
          FeatureId.weather: ['tool:${Tools.weather}'],
          // Phone control (v1.4).
          FeatureId.screenControl: ['tool:${Tools.screenControl}'],
          FeatureId.locationHelp: ['tool:${Tools.whereAmI}'],
          FeatureId.phoneCalendar: ['tool:${Tools.calendarEvents}'],
          FeatureId.callHistory: ['tool:${Tools.callHistory}'],
          FeatureId.notificationReading: ['tool:${Tools.readNotifications}'],
          FeatureId.smsReading: ['tool:${Tools.readSms}'],
          FeatureId.brightnessControl: ['tool:${Tools.brightness}'],
          // v1.5.
          FeatureId.conversions: ['tool:${Tools.convert}'],
          FeatureId.findPhone: ['tool:${Tools.findPhone}'],
          FeatureId.typeByVoice: ['tool:${Tools.screenControl}'],
          FeatureId.multiCommand: ['tool:${Tools.sequence}'],
        };
        for (final f in featureRegistry.where((f) => f.destination == FeatureDestination.assistant)) {
          final example = featureExample(l, f.id)!;
          expect(expected[f.id], contains(_pipeline(example)), reason: '${f.key}: "$example"');
        }
      });
    }
  });

  group('assistant: planned capabilities are named honestly', () {
    final cases = {
      'Summarize this PDF': FeatureId.documentSummaries,
      'can you summarise this document for me': FeatureId.documentSummaries,
      'এই পিডিএফটার সারাংশ দাও': FeatureId.documentSummaries,
      'read my pdf': FeatureId.pdfAssistant,
      'translate this into english': FeatureId.translation,
      'এটা ইংরেজিতে অনুবাদ করে দাও': FeatureId.translation,
      'help me prepare for my exam': FeatureId.studyPlanner,
      'পরীক্ষার প্রস্তুতির একটা রুটিন বানাও': FeatureId.studyPlanner,
    };
    cases.forEach((text, feature) {
      test(text, () {
        final call = _fallbackCall(text);
        expect(call?.id, Tools.chat);
        expect(call?.str('kind'), 'planned');
        expect(call?.str('feature'), feature.name);
        expect(_pipeline(text), 'tool:${Tools.chat}', reason: 'no working capability may claim it first');
        // The chat tool must accept it, or the user hears "I can't do that yet"
        // instead of the planned answer (found testing 1.4 on the emulator).
        expect(() => toolRegistry.validate(call!), returnsNormally);
      });
    });

    test('the answer names the capability in the reply language and never claims it works', () {
      final en = const ToolPhrases('en').planned(FeatureId.documentSummaries.name);
      expect(en, contains(_en.featureDocumentSummariesName));
      expect(en, contains("isn't available"));
      final bn = const ToolPhrases('bn').planned(FeatureId.translation.name);
      expect(bn, contains(_bn.featureTranslationName));
      expect(bn, contains('এখনো বলোতে নেই'));
      expect(const ToolPhrases('en').planned('noSuchFeature'), const ToolPhrases('en').notUnderstood);
    });

    test('a capability that shipped is no longer called planned: budgets open Budgets', () {
      expect(_fallbackCall('make a monthly budget for me')?.str('kind'), isNot('planned'));
      expect(_pipeline('make a monthly budget for me'), 'tool:${Tools.showBudgets}');
    });

    test('working requests are unaffected', () {
      expect(_pipeline('rickshaw fare 50 taka'), 'record:add_expense');
      expect(_pipeline('রবীন্দ্রনাথ ঠাকুর কে?'), 'tool:${Tools.lookup}');
      expect(plannedFeatureFor('how are you'), isNull);
      // A capability that ships stops being "planned" by itself.
      for (final id in FeatureId.values) {
        if (featureById(id).status == FeatureStatus.available) {
          expect(plannedFeatureFor(id.name.toLowerCase()), isNot(id));
        }
      }
    });
  });

  group('shell navigation', () {
    late FakeRecordsRepository repo;

    Future<ProviderContainer> pumpShell(WidgetTester tester, {String lang = 'en', Size size = const Size(400, 800), double scale = 1}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'settings.voiceReplies': false, 'settings.locale': lang});
      final prefs = await SharedPreferences.getInstance();
      repo = FakeRecordsRepository();
      repo.tasks['t1'] = const TaskItem(id: 't1', title: 'Pay the electricity bill');
      final built = <ShellTab>{};
      Widget page(ShellTab t, Widget child) => Builder(builder: (_) {
            built.add(t);
            return child;
          });
      final container = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => _now),
        recordsRepositoryProvider.overrideWithValue(repo),
        reminderSchedulerProvider.overrideWithValue(NoopReminderScheduler()),
      ]);
      addTearDown(container.dispose);
      _built = built;
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: BoloTheme.dark(),
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: c!),
          home: AppShell(pages: {
            // Home and You need the phone (speech, package info): stand-ins
            // here; their own tests cover them.
            ShellTab.home: (_) => page(ShellTab.home, Consumer(builder: (_, ref, _) {
              _homeRef = ref;
              return const Center(child: Text('home-page'));
            })),
            ShellTab.plan: (c) => page(ShellTab.plan, TasksScreen(title: AppLocalizations.of(c).navPlan, header: const UpcomingFeatureStrip(FeatureGroup.plan))),
            ShellTab.finance: (c) => page(ShellTab.finance, MoneyScreen(title: AppLocalizations.of(c).navFinance, header: const UpcomingFeatureStrip(FeatureGroup.finance))),
            ShellTab.explore: (_) => page(ShellTab.explore, const ExploreScreen()),
            ShellTab.you: (_) => page(ShellTab.you, ListView(children: const [UpcomingFeatureStrip(FeatureGroup.you), Text('you-page')])),
          }),
        ),
      ));
      await tester.pumpAndSettle();
      return container;
    }

    for (final (lang, l) in [('en', _en), ('bn', _bn)]) {
      testWidgets('five destinations, labelled in the app language ($lang)', (tester) async {
        await pumpShell(tester, lang: lang);
        final bar = find.byKey(const ValueKey('mainNavigation'));
        for (final label in [l.navHome, l.navPlan, l.navFinance, l.navExplore, l.navYou]) {
          expect(find.descendant(of: bar, matching: find.text(label)), findsOneWidget, reason: label);
        }
        expect(find.byType(NavigationDestination), findsNWidgets(5));
      });
    }

    testWidgets('tabs open the real screens, load only when first opened, and keep their state', (tester) async {
      final container = await pumpShell(tester);
      expect(find.text('home-page'), findsOneWidget);
      expect(_built, {ShellTab.home}, reason: 'other tabs must not be built at startup');

      await tester.tap(find.byKey(const ValueKey('nav-plan')));
      await tester.pumpAndSettle();
      expect(container.read(shellTabProvider), ShellTab.plan);
      expect(find.text('Pay the electricity bill'), findsOneWidget, reason: 'existing tasks still show');
      expect(find.byKey(const ValueKey('upcoming-plan')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-finance')));
      await tester.pumpAndSettle();
      expect(find.text(_en.expensesTitle), findsOneWidget, reason: 'the existing money screen');
      expect(find.text(_en.ledgerTitle), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('nav-explore')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('group-everyday')), findsOneWidget);
      expect(_built, {ShellTab.home, ShellTab.plan, ShellTab.finance, ShellTab.explore});

      // Switching back keeps the plan tab alive (no rebuild from scratch).
      await tester.tap(find.byKey(const ValueKey('nav-plan')));
      await tester.pumpAndSettle();
      expect(find.text('Pay the electricity bill'), findsOneWidget);
    });

    testWidgets('Android back on another tab returns to Home instead of leaving', (tester) async {
      final container = await pumpShell(tester);
      await tester.tap(find.byKey(const ValueKey('nav-finance')));
      await tester.pumpAndSettle();
      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handled, isTrue, reason: 'the app must not close from Finance');
      expect(container.read(shellTabProvider), ShellTab.home);
      expect(find.text('home-page'), findsOneWidget);
    });

    testWidgets('back from a feature page returns to the tab it was opened from', (tester) async {
      final container = await pumpShell(tester);
      await tester.tap(find.byKey(const ValueKey('nav-explore')));
      await tester.pumpAndSettle();
      // What is only planned is folded under what works (docs/32 § 32.10).
      await tester.scrollUntilVisible(find.byKey(const ValueKey('comingTile-everyday')), 200,
          scrollable: find.descendant(of: find.byKey(const ValueKey('exploreList')), matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('comingTile-everyday')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('feature-translation')), 200,
          scrollable: find.descendant(of: find.byKey(const ValueKey('exploreList')), matching: find.byType(Scrollable)).first);
      // scrollUntilVisible scrolls the tile into view but doesn't lay out the
      // new frame; tap where the tile is now, not where it was.
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('feature-translation')));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureInfoScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(FeatureInfoScreen), findsNothing);
      expect(container.read(shellTabProvider), ShellTab.explore);
    });

    testWidgets('a Coming-soon feature opens an honest page with nothing to press', (tester) async {
      await pumpShell(tester);
      // Finance insights shipped in v1.5; Habits (Plan) is still planned.
      await tester.tap(find.byKey(const ValueKey('nav-plan')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('feature-habits')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('feature-habits')));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureInfoScreen), findsOneWidget);
      expect(find.text(_en.featureHabitsName), findsOneWidget);
      expect(find.text(_en.statusComingSoon), findsOneWidget);
      expect(find.text(_en.statusExplainComingSoon), findsOneWidget);
      expect(find.byKey(const ValueKey('featureAction')), findsNothing, reason: 'no button that does nothing');
    });

    testWidgets('a Needs-setup feature explains the setup and opens You', (tester) async {
      final container = await pumpShell(tester);
      await tester.tap(find.byKey(const ValueKey('nav-explore')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('feature-weather')));
      await tester.pumpAndSettle();
      expect(find.text(_en.statusRequiresSetup), findsOneWidget);
      expect(find.text(_en.setupOnlineAnswers), findsOneWidget);
      expect(find.text(_en.featureWeatherExample), findsNothing);
      expect(find.text('"${_en.featureWeatherExample}"'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('featureAction')));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureInfoScreen), findsNothing);
      expect(container.read(shellTabProvider), ShellTab.you);
    });

    testWidgets('an available ask-Bolo feature shows no status badge and goes to Home', (tester) async {
      final container = await pumpShell(tester);
      await tester.tap(find.byKey(const ValueKey('nav-explore')));
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('feature-calculations'));
      for (final s in FeatureStatus.values) {
        expect(find.descendant(of: tile, matching: find.text(featureStatusLabel(_en, s))), findsNothing);
      }
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.text(_en.featureAskBolo), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('featureAction')));
      await tester.pumpAndSettle();
      expect(container.read(shellTabProvider), ShellTab.home);
    });

    testWidgets('an available feature with its own tab opens that tab directly', (tester) async {
      final container = await pumpShell(tester);
      final context = tester.element(find.text('home-page'));
      openFeature(context, _homeRef!, featureById(FeatureId.expenses));
      await tester.pumpAndSettle();
      expect(container.read(shellTabProvider), ShellTab.finance);
      expect(find.byType(FeatureInfoScreen), findsNothing);
    });

    testWidgets('wide screens use a navigation rail', (tester) async {
      await pumpShell(tester, size: const Size(1000, 700));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    for (final lang in ['bn', 'en']) {
      testWidgets('small phone, 2× text, $lang: shell, strips, Explore and a feature page fit', (tester) async {
        await pumpShell(tester, lang: lang, size: const Size(320, 568), scale: 2);
        for (final t in [ShellTab.plan, ShellTab.finance, ShellTab.explore, ShellTab.you]) {
          await tester.tap(find.byKey(ValueKey('nav-${t.name}')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: t.name);
        }
        await tester.tap(find.byKey(const ValueKey('feature-personality')));
        await tester.pumpAndSettle();
        expect(find.byType(FeatureInfoScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('Home "Try asking" fills the type box; it never runs by itself', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('bn'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: SuggestedPrompts(onPick: picked.add)),
    ));
    await tester.pumpAndSettle();
    expect(find.text(_bn.homeTryAsking), findsOneWidget);
    await tester.tap(find.text(_bn.homeSuggestToday));
    expect(picked, [_bn.homeSuggestToday]);
  });
}

Set<ShellTab> _built = {};

/// The stand-in Home page's [WidgetRef], for calling [openFeature] directly.
WidgetRef? _homeRef;
