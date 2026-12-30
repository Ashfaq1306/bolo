// v1.9.2: the card tells the truth about saving, and its buttons stay in view.
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/command/command_saver.dart';
import 'package:bolo_app/features/command/confirmation_sheet.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

/// Writes the record, then reports an error once (a disk or service fault).
class _FlakyRepo extends FakeRecordsRepository {
  int failures = 1;
  @override
  Future<void> saveExpense(Expense e, {bool isNew = true}) async {
    await super.saveExpense(e, isNew: isNew);
    if (failures-- > 0) throw StateError('disk');
  }
}

class _NoAlarms extends NoopReminderScheduler {
  @override
  Future<bool> scheduleReminder(Reminder r) async => false;
}

final _now = DhakaTime.at(2026, 12, 30, 14, 15);
final _l = lookupAppLocalizations(const Locale('en'));

Future<void> _open(WidgetTester tester, ParsedCommand p, {required FakeRecordsRepository repo, ReminderScheduler? scheduler, Size size = const Size(400, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'settings.voiceReplies': false});
  final prefs = await SharedPreferences.getInstance();
  final s = scheduler ?? NoopReminderScheduler();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => _now),
      deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
      reminderSchedulerProvider.overrideWithValue(s),
      commandSaverProvider.overrideWithValue(CommandSaver(repo: repo, scheduler: s, now: () => _now, unlockCheck: () async => true)),
      openLedgerProvider.overrideWith((ref) => Stream.value(const <LedgerEntry>[])),
    ],
    child: MaterialApp(
      theme: BoloTheme.dark(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: Consumer(
          builder: (context, ref, _) => TextButton(onPressed: () => showProposalCard(context, ref, p), child: const Text('open')),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(DhakaTime.ensureInitialized);
  const expense = ParsedCommand(intent: CommandIntent.addExpense, title: 'lunch', amountPoisha: 25000, transcript: 'lunch 250', onDevice: true);
  const reminder = ParsedCommand(intent: CommandIntent.createReminder, title: 'rent', date: '2026-12-31', time: '10:00');

  testWidgets('says "not saved yet", and Confirm is in view on a short screen', (tester) async {
    await _open(tester, expense, repo: FakeRecordsRepository(), size: const Size(360, 420));
    expect(find.text(_l.cardNotSaved), findsOneWidget);
    expect(tester.getRect(find.text(_l.confirm)).bottom, lessThanOrEqualTo(420));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a save that reported an error can be repeated without a second record', (tester) async {
    final repo = _FlakyRepo();
    await _open(tester, expense, repo: repo);
    await tester.tap(find.text(_l.confirm));
    await tester.pumpAndSettle();
    expect(find.text(_l.saveUncertain), findsOneWidget, reason: 'neither "saved" nor "nothing happened"');
    expect(find.byType(ConfirmationSheet), findsOneWidget);
    await tester.tap(find.text(_l.confirm));
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmationSheet), findsNothing);
    expect(repo.expenses, hasLength(1));
  });

  testWidgets('a reminder whose alarm was refused says so', (tester) async {
    final repo = FakeRecordsRepository();
    await _open(tester, reminder, repo: repo, scheduler: _NoAlarms());
    await tester.tap(find.text(_l.save));
    await tester.pumpAndSettle();
    expect(repo.reminders, hasLength(1));
    expect(find.text(_l.savedNoAlarm), findsOneWidget);
    expect(find.text(_l.saved), findsNothing);
  });

  testWidgets('cancel saves nothing', (tester) async {
    final repo = FakeRecordsRepository();
    await _open(tester, expense, repo: repo);
    await tester.tap(find.text(_l.cancel));
    await tester.pumpAndSettle();
    expect(repo.expenses, isEmpty);
  });
}
