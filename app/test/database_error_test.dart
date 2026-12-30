import 'package:bolo_app/app.dart';
import 'package:bolo_app/features/update/app_updater.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUpdater implements AppUpdater {
  _FakeUpdater(this.update);
  final AppUpdate? update;

  @override
  Future<AppUpdate?> check() async => update;
  @override
  Stream<AppUpdate?> get liveUpdates => const Stream.empty();
  @override
  Future<bool> openDownload(AppUpdate update) async => true;
}

const _update = AppUpdate(
  latestBuild: 4,
  latestName: '1.1.2',
  apkUrl: 'https://example.com/bolo.apk',
  notesBn: '',
  notesEn: 'Fix',
  mandatory: false,
);

void main() {
  // A release that breaks the database must not leave phones stuck on it.
  testWidgets('database error screen offers a newer version', (tester) async {
    await tester.pumpWidget(DatabaseErrorApp(locale: const Locale('en'), updater: _FakeUpdater(_update)));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    // The dialog can be dismissed, but the button stays on the screen.
    expect(find.widgetWithText(FilledButton, 'Update'), findsOneWidget);
  });

  testWidgets('it follows the theme the user chose', (tester) async {
    for (final (mode, b) in [(ThemeMode.light, Brightness.light), (ThemeMode.dark, Brightness.dark)]) {
      await tester.pumpWidget(DatabaseErrorApp(key: ValueKey(mode), locale: const Locale('en'), themeMode: mode, updater: _FakeUpdater(null)));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.byType(Scaffold))).brightness, b);
    }
  });

  testWidgets('database error screen without an update shows only the message', (tester) async {
    await tester.pumpWidget(DatabaseErrorApp(locale: const Locale('en'), updater: _FakeUpdater(null)));
    await tester.pumpAndSettle();

    expect(find.textContaining("couldn't open its data"), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}
