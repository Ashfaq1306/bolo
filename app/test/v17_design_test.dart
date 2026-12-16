// v1.7 design pass: Bolo drawn faithfully from the app icon, the tool tile
// grid on Plan / Finance / You, Bolo's replies grouped in the conversation,
// Bolo on the find-my-phone screen, and the indigo launch screen.
import 'dart:io';

import 'package:bolo_app/app.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/conversation/conversation_context.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/home/conversation_view.dart';
import 'package:bolo_app/features/phone/find_phone_screen.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:bolo_app/features/shell/feature_widgets.dart';
import 'package:bolo_app/features/voice/bolo_character.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.utc(2026, 11, 30, 4, 0);

class _Bridge implements ToolBridge {
  final calls = <String>[];
  bool ringing = true;
  @override
  Future<Object?> invoke(String method, [Map<String, Object?> args = const {}]) async {
    calls.add(method);
    return method == 'findPhoneRinging' ? ringing : null;
  }
}

Future<ProviderContainer> _pump(WidgetTester tester, Widget child,
    {String lang = 'bn', bool dark = true, double scale = 1, Size size = const Size(400, 800), bool reduceMotion = false, List overrides = const []}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'settings.locale': lang});
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
    clockProvider.overrideWithValue(() => _now),
    ...overrides.cast(),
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
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
        child: c!,
      ),
      home: Scaffold(body: child),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 50));
  return container;
}

void main() {
  group('Bolo, drawn from the app icon', () {
    for (final dark in [true, false]) {
      for (final size in [240.0, 120.0, 56.0, 30.0]) {
        for (final badge in [false, true]) {
          testWidgets('every state paints · ${dark ? 'dark' : 'light'} · $size${badge ? ' · badge' : ''}', (tester) async {
            for (final e in FaceExpression.values) {
              await tester.pumpWidget(MaterialApp(
                theme: dark ? BoloTheme.dark() : BoloTheme.light(),
                home: Center(child: BoloCharacter(key: ValueKey(e), expression: e, size: size, badge: badge, animate: false)),
              ));
              await tester.pump();
              expect(tester.takeException(), isNull, reason: '$e');
            }
          });
        }
      }
    }

    test('success sparks only in the success state; the icon\'s microphone lights only while listening', () {
      for (final e in FaceExpression.values) {
        final p = CharacterPose.target(e, 0, 0.5, null);
        expect(p.sparks > 0, e == FaceExpression.success, reason: '$e');
        expect(p.mic > 0, e == FaceExpression.listening, reason: '$e');
      }
    });
  });

  group('Tool tiles on Plan, Finance and You', () {
    for (final group in FeatureGroup.values.where((g) => toolsIn(g).isNotEmpty)) {
      testWidgets('${group.name}: an even grid, three across on a normal phone', (tester) async {
        await _pump(tester, SingleChildScrollView(child: FeatureTools(group)));
        expect(tester.takeException(), isNull);
        final tiles = toolsIn(group).map((f) => find.byKey(ValueKey('tool-${f.key}'))).toList();
        for (final t in tiles) {
          expect(t, findsOneWidget);
        }
        final rects = tiles.map(tester.getRect).toList();
        for (var i = 0; i < rects.length; i++) {
          // Same width everywhere; tiles in one row share top and height.
          expect(rects[i].width, moreOrLessEquals(rects[0].width, epsilon: 0.5));
          final rowStart = (i ~/ 3) * 3;
          expect(rects[i].top, moreOrLessEquals(rects[rowStart].top, epsilon: 0.5));
          expect(rects[i].height, moreOrLessEquals(rects[rowStart].height, epsilon: 0.5));
          if (i % 3 > 0) expect(rects[i].left, greaterThan(rects[i - 1].right));
        }
        for (final r in rects) {
          expect(r.height, greaterThanOrEqualTo(48), reason: 'touch target');
        }
      });

      testWidgets('${group.name}: two across on a small phone with 2× text, nothing overflows', (tester) async {
        await _pump(tester, SingleChildScrollView(child: FeatureTools(group)), size: const Size(320, 568), scale: 2, dark: false, lang: 'en');
        expect(tester.takeException(), isNull);
        final tools = toolsIn(group);
        if (tools.length >= 3) {
          final a = tester.getRect(find.byKey(ValueKey('tool-${tools[0].key}')));
          final c = tester.getRect(find.byKey(ValueKey('tool-${tools[2].key}')));
          expect(c.top, greaterThan(a.bottom), reason: 'third tile starts the second row');
        }
      });
    }
  });

  group('Conversation', () {
    testWidgets('Bolo\'s face shows once for a run of its replies', (tester) async {
      final c = await _pump(tester, SingleChildScrollView(child: ConversationView(onEdit: (_) {})));
      c.read(conversationProvider.notifier)
        ..user('আজকের আবহাওয়া কেমন?')
        ..assistant('ঢাকায় আজ ২৪°, রোদ।')
        ..assistant('সন্ধ্যায় হালকা বাতাস থাকবে।');
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(BoloCharacter), findsOneWidget);
      final first = tester.getRect(find.text('ঢাকায় আজ ২৪°, রোদ।'));
      final second = tester.getRect(find.text('সন্ধ্যায় হালকা বাতাস থাকবে।'));
      expect(second.left, moreOrLessEquals(first.left, epsilon: 0.5), reason: 'replies stay aligned without the face');
    });
  });

  group('Find my phone', () {
    testWidgets('Bolo calls out instead of a bell; "Found it" stops the ringing once', (tester) async {
      final bridge = _Bridge();
      await _pump(tester, const FindPhoneScreen(), overrides: [toolBridgeProvider.overrideWithValue(bridge)]);
      expect(find.byKey(const ValueKey('findPhoneBolo')), findsOneWidget);
      expect(find.byIcon(Icons.ring_volume_rounded), findsNothing);
      await tester.tap(find.byKey(const ValueKey('foundPhone')));
      await tester.pump();
      expect(bridge.calls.where((c) => c == 'findPhoneStop').length, 1);
    });

    testWidgets('reduced motion: a still picture while ringing', (tester) async {
      final bridge = _Bridge();
      await _pump(tester, const FindPhoneScreen(), reduceMotion: true, overrides: [toolBridgeProvider.overrideWithValue(bridge)]);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.tap(find.byKey(const ValueKey('foundPhone')));
      await tester.pump();
    });
  });

  // v1.8: obsidian replaced v1.7's indigo; the check (no white flash) is the same.
  test('the launch screen uses Bolo\'s obsidian (no white flash before the first frame)', () {
    final xml = File('android/app/src/main/res/values/colors_brand.xml').readAsStringSync();
    final hex = RegExp(r'<color name="bolo_obsidian">#([0-9A-Fa-f]{6})</color>').firstMatch(xml)!.group(1)!;
    expect(int.parse('FF$hex', radix: 16), BoloColors.obsidian.toARGB32());
    for (final f in ['drawable/launch_background.xml', 'drawable-v21/launch_background.xml', 'values-v31/styles.xml']) {
      expect(File('android/app/src/main/res/$f').readAsStringSync(), contains('@color/bolo_obsidian'), reason: f);
    }
  });

  test('status-bar icons follow Bolo\'s theme (dark icons on the light theme)', () {
    expect(systemBarsFor(Brightness.light).statusBarIconBrightness, Brightness.dark);
    expect(systemBarsFor(Brightness.dark).statusBarIconBrightness, Brightness.light);
    expect(systemBarsFor(Brightness.light).systemNavigationBarIconBrightness, Brightness.dark);
  });
}
