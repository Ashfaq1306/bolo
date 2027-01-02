// v1.9.6: dialogs with a text field, closed while the keyboard goes away.
// Found on an emulator: "Create a backup file" → password → OK broke the page,
// because the field's controller was thrown away while the dialog was still
// on screen (fading out).
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/data/device_identity.dart';
import 'package:bolo_app/features/assistant/profile/profile_card.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/backup/backup_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _open(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final db = BoloDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    databaseProvider.overrideWithValue(db),
    deviceIdentityProvider.overrideWithValue(const DeviceIdentity('d1')),
    registeredUidProvider.overrideWithValue(null),
    toolBridgeProvider.overrideWithValue(FakeToolBridge({})),
  ]);
  addTearDown(c.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      theme: BoloTheme.dark(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  ));
  await tester.pump();
}

/// Taps [button] with the keyboard open, which then slides away.
Future<void> _closeWithKeyboard(WidgetTester tester, Finder button) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  await tester.pumpAndSettle();
  await tester.tap(button);
  for (final left in [200.0, 100.0, 0.0]) {
    tester.view.viewInsets = FakeViewPadding(bottom: left);
    await tester.pump(const Duration(milliseconds: 30));
    expect(tester.takeException(), isNull, reason: 'keyboard at $left');
  }
  await tester.pump(const Duration(seconds: 1));
  expect(tester.takeException(), isNull);
}

void main() {
  const password = ValueKey('backupPassword'), again = ValueKey('backupPassword2'), ok = ValueKey('backupPasswordOk');

  testWidgets('a backup password: checked, then the dialog closes cleanly', (tester) async {
    await _open(tester, const BackupScreen());
    await tester.tap(find.byKey(const ValueKey('makeBackup')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(password), 'short');
    await tester.tap(find.byKey(ok));
    await tester.pump();
    expect(find.text('Use at least 6 characters.'), findsOneWidget);
    await tester.enterText(find.byKey(password), 'madeup77');
    await tester.enterText(find.byKey(again), 'madeup78');
    await tester.tap(find.byKey(ok));
    await tester.pump();
    expect(find.text('The passwords don’t match.'), findsOneWidget);
    await tester.enterText(find.byKey(again), 'madeup77');
    await _closeWithKeyboard(tester, find.byKey(ok));
    expect(find.byKey(password), findsNothing);
  });

  testWidgets('no backup password, and cancel, close cleanly too', (tester) async {
    await _open(tester, const BackupScreen());
    await tester.tap(find.byKey(const ValueKey('makeBackup')));
    await tester.pumpAndSettle();
    await _closeWithKeyboard(tester, find.text('Cancel'));
    expect(find.byKey(password), findsNothing);
  });

  testWidgets('changing the name closes cleanly', (tester) async {
    await _open(tester, const Scaffold(body: SingleChildScrollView(child: ProfileCard())));
    await tester.tap(find.byKey(const ValueKey('profileName')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mina');
    await _closeWithKeyboard(tester, find.text('Save'));
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('Mina'), findsOneWidget);
  });
}
