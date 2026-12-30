// v1.8 visual identity: the new violet app icon in every launcher size, the
// obsidian/plum dark theme with no blue-heavy surfaces, the light theme's
// lavender surfaces, and Bolo's character in the icon's colours.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/settings/settings_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:bolo_app/features/voice/bolo_character.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ui.Image> _decode(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

void main() {
  // v1.9.1: the founder asked for a new icon; brand_icon_test.dart checks the drawing.
  group('Launcher icon', () {
    const res = 'android/app/src/main/res';
    const sizes = {'mdpi': (48, 108), 'hdpi': (72, 162), 'xhdpi': (96, 216), 'xxhdpi': (144, 324), 'xxxhdpi': (192, 432)};

    test('every density has a legacy icon and an adaptive foreground of the right size', () async {
      for (final MapEntry(key: d, value: (legacy, fg)) in sizes.entries) {
        final a = await _decode('$res/mipmap-$d/ic_launcher.png');
        final b = await _decode('$res/mipmap-$d/ic_launcher_foreground.png');
        expect((a.width, a.height), (legacy, legacy), reason: d);
        expect((b.width, b.height), (fg, fg), reason: d);
      }
      final store = await _decode('assets/icon/bolo_icon_512.png');
      expect((store.width, store.height), (512, 512));
    });

    testWidgets('the icons are violet, not the old blue', (tester) async {
      // (1.5 until v1.9.2: the founder's new robot has a cooler, lavender helmet.)
      // Average colour of the adaptive foreground. Violet has more red than
      // green; the v1.7 blue icon (background #011A62) had more green than red.
      final img = await tester.runAsync(() => _decode('$res/mipmap-xxxhdpi/ic_launcher_foreground.png'));
      final data = (await tester.runAsync(() => img!.toByteData()))!;
      var r = 0, g = 0, b = 0;
      final n = data.lengthInBytes ~/ 4;
      for (var i = 0; i < data.lengthInBytes; i += 4) {
        r += data.getUint8(i);
        g += data.getUint8(i + 1);
        b += data.getUint8(i + 2);
      }
      expect(r / n, greaterThan(1.3 * g / n), reason: 'avg R ${r ~/ n}, G ${g ~/ n}, B ${b ~/ n}');
      expect(b / n, greaterThan(r / n), reason: 'still a deep violet, not pink');
    });

    test('the adaptive icon background matches the icon and the splash', () {
      final xml = File('$res/values/ic_launcher_background.xml').readAsStringSync();
      expect(xml, contains('#0C0230'));
      expect(BoloColors.iconBackground, const Color(0xFF0C0230));
      expect(File('$res/values-v31/styles.xml').readAsStringSync(), contains('@color/bolo_icon_background'));
    });
  });

  group('Dark theme: obsidian and plum, violet only as an accent', () {
    final s = BoloTheme.dark().colorScheme;
    final surfaces = [s.surface, s.surfaceContainerLowest, s.surfaceContainerLow, s.surfaceContainer, s.surfaceContainerHigh];

    test('surfaces are near-black (comfortable for long use)', () {
      for (final c in surfaces) {
        expect(c.computeLuminance(), lessThan(0.02), reason: '$c');
      }
    });

    test('no surface is blue-heavy: red keeps up with blue, hue is violet not blue', () {
      for (final c in [...surfaces, s.surfaceContainerHighest]) {
        final hsv = HSVColor.fromColor(c);
        expect(hsv.hue, inInclusiveRange(250, 300), reason: '$c hue ${hsv.hue}');
      }
    });

    test('the brand ribbon goes magenta → violet → indigo', () {
      expect(BoloGradients.ribbon.colors, [BoloColors.magenta, BoloColors.violet, BoloColors.iris]);
    });
  });

  // Changed on 2026-12-29 by the founder's brief (docs/32 § 32.2): the page is
  // warm ivory (it was lavender) and cards are warm paper (they were white).
  group('Light theme: warm ivory page, lavender secondary surfaces', () {
    final s = BoloTheme.light().colorScheme;
    test('the page is warm, the secondary surfaces carry a lavender tint', () {
      for (final c in [s.surface, s.surfaceContainerLowest]) {
        final hsv = HSVColor.fromColor(c);
        expect(hsv.hue, inInclusiveRange(25, 60), reason: '$c');
        expect(hsv.saturation, inInclusiveRange(0.005, 0.06), reason: 'soft, not yellow: $c');
      }
      for (final c in [s.surfaceContainer, s.surfaceContainerHigh]) {
        final hsv = HSVColor.fromColor(c);
        expect(hsv.hue, inInclusiveRange(250, 300), reason: '$c');
        expect(hsv.saturation, greaterThan(0.01), reason: '$c');
      }
      expect(s.surfaceContainerLowest.computeLuminance(), greaterThan(s.surface.computeLuminance()), reason: 'cards are lighter than the page');
    });
  });

  group('Bolo in the v1.8 icon\'s colours', () {
    test('the microphone shows only while listening (the v1.8 icon has none)', () {
      for (final e in FaceExpression.values) {
        expect(CharacterPose.target(e, 0, 0.5, null).mic > 0, e == FaceExpression.listening, reason: '$e');
      }
    });

    for (final dark in [true, false]) {
      testWidgets('every state paints at Home size and as a badge · ${dark ? 'dark' : 'light'}', (tester) async {
        for (final e in FaceExpression.values) {
          for (final badge in [false, true]) {
            await tester.pumpWidget(MaterialApp(
              theme: dark ? BoloTheme.dark() : BoloTheme.light(),
              home: Center(child: BoloCharacter(key: ValueKey('$e$badge'), expression: e, size: badge ? 32 : 240, badge: badge, animate: false)),
            ));
            await tester.pump();
            expect(tester.takeException(), isNull, reason: '$e badge=$badge');
          }
        }
      });
    }
  });

  group('First run', () {
    for (final lang in ['bn', 'en']) {
      for (final dark in [true, false]) {
        testWidgets('Bolo introduces itself, one privacy line, both languages · $lang · ${dark ? 'dark' : 'light'}', (tester) async {
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          SharedPreferences.setMockInitialValues({'settings.locale': lang});
          final sp = await SharedPreferences.getInstance();
          await tester.pumpWidget(ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(sp)],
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
              builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: c!),
              home: Builder(builder: (context) => TextButton(onPressed: () => showLanguageOnboarding(context), child: const Text('go'))),
            ),
          ));
          await tester.tap(find.text('go'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final l = lookupAppLocalizations(Locale(lang));
          expect(find.byKey(const ValueKey('onboardingBolo')), findsOneWidget);
          expect(find.text(l.onboardingWelcome), findsOneWidget);
          expect(find.text(l.onboardingPrivacy), findsOneWidget);
          // v1.9: the full-screen welcome headline and Get started.
          expect(find.byKey(const ValueKey('welcomeHeadline')), findsOneWidget);
          expect(find.text(l.welcomeGetStarted), findsOneWidget);
          await tester.ensureVisible(find.byKey(const ValueKey('languageOnboardingContinue')));
          await tester.tap(find.byKey(const ValueKey('languageOnboardingContinue')));
          await tester.pumpAndSettle();
          expect(find.text(l.onboardingWelcome), findsNothing);
        });
      }
    }
  });
}
