import 'dart:convert';
import 'dart:io';

import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/home/home_screen.dart';
import 'package:bolo_app/features/settings/settings_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The same locale wiring as BoloApp (app.dart): MaterialApp watches
/// [localeProvider]. The home page shows the home-screen toggle, a
/// localized label, and a button to Settings' language section.
class _App extends ConsumerWidget {
  const _App();
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    locale: ref.watch(localeProvider),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Builder(
      builder: (context) => Scaffold(
        body: Column(
          children: [
            const AppLanguageToggle(),
            const SpeechLanguageChip(),
            Text(AppLocalizations.of(context).navSettings, key: const ValueKey('label')),
            TextButton(
              key: const ValueKey('openSettings'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    appBar: AppBar(),
                    body: ListView(
                      children: [
                        Text(AppLocalizations.of(context).settingsTitle, key: const ValueKey('settingsLabel')),
                        const LanguageSettings(),
                      ],
                    ),
                  ),
                ),
              ),
              child: const Text('→'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<SharedPreferences> _prefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

Future<void> _pump(WidgetTester tester, SharedPreferences prefs) async {
  await tester.pumpWidget(ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)], child: const _App()));
  await tester.pumpAndSettle();
}

String _label(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final bn = lookupAppLocalizations(const Locale('bn'));

  testWidgets('the home-screen toggle changes the language of the whole app', (tester) async {
    final prefs = await _prefs();
    await _pump(tester, prefs);
    expect(_label(tester, 'label'), bn.navSettings, reason: 'Bangla is the default');

    await tester.tap(find.descendant(of: find.byKey(const ValueKey('appLanguageToggle')), matching: find.text('EN')));
    await tester.pumpAndSettle();
    expect(_label(tester, 'label'), en.navSettings);
    expect(prefs.getString(LocaleNotifier.prefsKey), 'en', reason: 'persisted');
    // Material's own strings follow too (e.g. the back-button tooltip).
    expect(MaterialLocalizations.of(tester.element(find.byKey(const ValueKey('label')))).backButtonTooltip, 'Back');
  });

  testWidgets('Settings and the home toggle are one state and stay in sync', (tester) async {
    final prefs = await _prefs();
    await _pump(tester, prefs);

    await tester.tap(find.byKey(const ValueKey('openSettings')));
    await tester.pumpAndSettle();
    expect(_label(tester, 'settingsLabel'), bn.settingsTitle);

    // Change it in Settings…
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('settingsLanguage')), matching: find.text('English')));
    await tester.pumpAndSettle();
    expect(_label(tester, 'settingsLabel'), en.settingsTitle);

    // …and going back does not bring the old language back.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_label(tester, 'label'), en.navSettings);
    final toggle = tester.widget<SegmentedButton<String>>(find.byKey(const ValueKey('appLanguageToggle')));
    expect(toggle.selected, {'en'}, reason: 'the home toggle shows the same choice');

    // Change it back on the home screen: Settings shows it too.
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('appLanguageToggle')), matching: find.text('বাংলা')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('openSettings')));
    await tester.pumpAndSettle();
    final settings = tester.widget<SegmentedButton<String>>(find.byKey(const ValueKey('settingsLanguage')));
    expect(settings.selected, {'bn'});
    expect(_label(tester, 'settingsLabel'), bn.settingsTitle);
  });

  testWidgets('the language survives a restart', (tester) async {
    final prefs = await _prefs();
    await _pump(tester, prefs);
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('appLanguageToggle')), matching: find.text('EN')));
    await tester.pumpAndSettle();

    // A new app instance on the same stored preferences.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, prefs);
    expect(_label(tester, 'label'), en.navSettings);
  });

  testWidgets('app language and speaking language are independent', (tester) async {
    final prefs = await _prefs();
    await _pump(tester, prefs);
    final container = ProviderScope.containerOf(tester.element(find.byType(_App)));

    await tester.tap(find.descendant(of: find.byKey(const ValueKey('appLanguageToggle')), matching: find.text('EN')));
    await tester.pumpAndSettle();
    expect(container.read(speechLocaleProvider), 'bn-BD', reason: 'English interface, still listening for Bangla');

    await tester.tap(find.byKey(const ValueKey('speechLanguageChip')));
    await tester.pumpAndSettle();
    expect(container.read(speechLocaleProvider), 'en-US');
    expect(container.read(localeProvider).languageCode, 'en', reason: 'the mic chip never changes the interface');
    expect(find.text(en.speechLanguageChip('English')), findsOneWidget);
  });

  group('stored values', () {
    test('an unknown stored language falls back to Bangla', () async {
      final prefs = await _prefs({LocaleNotifier.prefsKey: 'fr', 'settings.speechLocale': 'xx-YY'});
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      expect(c.read(localeProvider).languageCode, 'bn');
      expect(c.read(speechLocaleProvider), 'bn-BD');
      await c.read(localeProvider.notifier).set('de');
      expect(c.read(localeProvider).languageCode, 'bn', reason: 'only bn/en are accepted');
    });

    test('toggle flips between Bangla and English', () async {
      final prefs = await _prefs();
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      await c.read(localeProvider.notifier).toggle();
      expect(c.read(localeProvider).languageCode, 'en');
      await c.read(localeProvider.notifier).toggle();
      expect(c.read(localeProvider).languageCode, 'bn');
    });
  });

  group('translations', () {
    Map<String, dynamic> arb(String lang) => jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

    test('every English string has a Bangla translation and the other way round', () {
      final enKeys = arb('en').keys.where((k) => !k.startsWith('@')).toSet();
      final bnKeys = arb('bn').keys.where((k) => !k.startsWith('@')).toSet();
      expect(bnKeys.difference(enKeys), isEmpty);
      expect(enKeys.difference(bnKeys), isEmpty);
    });

    test('no Bangla string is a copy of the English one (left untranslated)', () {
      final e = arb('en'), b = arb('bn');
      final same = [
        for (final k in e.keys)
          if (!k.startsWith('@') && e[k] == b[k]) k,
      ];
      expect(same, isEmpty);
    });

    test('Bangla strings are written in Bangla script', () {
      final b = arb('bn');
      // Strings that are only placeholders, numbers or brand names may be Latin.
      final latinOnly = [
        for (final e in b.entries)
          if (!e.key.startsWith('@') &&
              e.value is String &&
              !RegExp(r'[ঀ-৿]').hasMatch(e.value as String) &&
              (e.value as String).replaceAll(RegExp(r'\{[^}]*\}'), '').trim().length > 3)
            e.key,
      ];
      expect(latinOnly, isEmpty);
    });
  });
}
