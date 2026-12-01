// Small screens + large fonts (docs/14 § 14.13): the components this release
// touched must not overflow at 320×568 with 1.5× / 2× text, in Bangla and
// English. A RenderFlex overflow fails the test.
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/run_tool.dart';
import 'package:bolo_app/features/assistant/tools/tool_phrases.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/settings/settings_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

final _now = DhakaTime.at(2026, 11, 30, 10);

Future<void> _pump(WidgetTester tester, Widget child, {required String lang, required double scale, List extra = const []}) async {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'settings.voiceReplies': false, 'settings.locale': lang});
  final prefs = await SharedPreferences.getInstance();
  final repo = FakeRecordsRepository();
  final scheduler = NoopReminderScheduler();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => _now),
        deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
        reminderSchedulerProvider.overrideWithValue(scheduler),
        commandSaverProvider.overrideWithValue(CommandSaver(repo: repo, scheduler: scheduler, now: () => _now, unlockCheck: () async => true)),
        openLedgerProvider.overrideWith(
          (ref) => Stream.value(const [LedgerEntry(id: 'l1', direction: LedgerDirection.receivable, person: 'আব্দুর রহমান চৌধুরী', amountPoisha: 12345600)]),
        ),
        ...extra.cast(),
      ],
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
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: Scaffold(body: SafeArea(child: child)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  const longPerson = 'আব্দুর রহমান চৌধুরী';
  final cards = <String, ParsedCommand>{
    'reminder': const ParsedCommand(
      intent: CommandIntent.createReminder,
      title: 'কাল সকালে মায়ের ডাক্তারের অ্যাপয়েন্টমেন্টের কাগজপত্র গুছিয়ে নিয়ে যেতে হবে',
      date: '2026-12-01',
      time: '09:30',
      ambiguity: Ambiguity.amPm,
      alternatives: [DateTimeOption(date: '2026-12-01', time: '21:30')],
      transcript: 'কাল সকাল সাড়ে নয়টায় মায়ের ডাক্তারের অ্যাপয়েন্টমেন্টের কাগজপত্র গুছিয়ে নিয়ে যেতে হবে মনে করিয়ে দিও',
    ),
    'expense': const ParsedCommand(intent: CommandIntent.addExpense, amountPoisha: 12345650, title: 'বাসার বিদ্যুৎ আর গ্যাসের বিল', date: '2026-11-30'),
    'debt-unclear': const ParsedCommand(intent: CommandIntent.addLedger, amountPoisha: 150000, person: longPerson),
    'debt-clear': const ParsedCommand(intent: CommandIntent.addPayable, amountPoisha: 150000, person: longPerson),
    'repayment-partial': const ParsedCommand(intent: CommandIntent.settleLedger, amountPoisha: 20000, person: longPerson),
  };

  for (final lang in ['bn', 'en']) {
    for (final scale in [1.5, 2.0]) {
      for (final e in cards.entries) {
        testWidgets('card ${e.key} · $lang · ${scale}x', (tester) async {
          await _pump(
            tester,
            ConfirmationSheet(proposal: e.value, allowVoiceCorrection: true),
            lang: lang,
            scale: scale,
          );
          if (e.key == 'repayment-partial') {
            await tester.tap(find.byType(RadioListTile<String>));
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('language controls · $lang · ${scale}x', (tester) async {
        await _pump(
          tester,
          ListView(
            children: [
              Row(
                children: [
                  Expanded(child: Text(lang == 'bn' ? 'শুভ সন্ধ্যা' : 'Good evening', style: const TextStyle(fontSize: 24))),
                  const AppLanguageToggle(),
                ],
              ),
              const Center(child: SpeechLanguageChip()),
              const LanguageSettings(),
            ],
          ),
          lang: lang,
          scale: scale,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('language onboarding · $lang · ${scale}x', (tester) async {
        await _pump(
          tester,
          Builder(
            builder: (context) => TextButton(onPressed: () => showLanguageOnboarding(context), child: const Text('go')),
          ),
          lang: lang,
          scale: scale,
        );
        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('languageOnboardingContinue')), findsOneWidget);
      });

      testWidgets('web-search consent sheet · $lang · ${scale}x', (tester) async {
        final question = ToolPhrases(lang).searchConsentImplicit('বাংলাদেশের সবচেয়ে লম্বা নদী কোনটা এবং সেটা কত কিলোমিটার লম্বা');
        await _pump(
          tester,
          VoiceConfirmSheet(question: question, lang: lang),
          lang: lang,
          scale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
