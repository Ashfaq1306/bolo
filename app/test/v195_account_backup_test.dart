// v1.9.5: signing out without losing or leaking anything, backups that hold
// what they say, a restore that never deletes, and honest permission details.
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/startup.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/data/device_identity.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/assistant/tools/run_tool.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_phrases.dart';
import 'package:bolo_app/features/assistant/tools/tool_providers.dart';
import 'package:bolo_app/features/auth/account_session.dart';
import 'package:bolo_app/features/auth/auth_service.dart';
import 'package:bolo_app/features/backup/backup_screen.dart';
import 'package:bolo_app/features/backup/backup_service.dart';
import 'package:bolo_app/features/phone/phone_access_screen.dart';
import 'package:bolo_app/features/phone/phone_text.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/security/app_lock.dart';
import 'package:bolo_app/features/settings/account_card.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

final _now = DateTime.utc(2026, 12, 31, 4);

class _User extends Fake implements User {
  @override
  String get uid => 'u1';
  @override
  bool get isAnonymous => false;
  @override
  String? get email => 'someone@example.com';
}

class _Auth extends Fake implements AuthService {
  _Auth(this.log);
  final List<String> log;
  final _changes = StreamController<User?>.broadcast();
  bool fails = false;

  @override
  User? currentUser = _User();
  @override
  bool get isAnonymous => currentUser?.isAnonymous ?? true;
  @override
  Stream<User?> get userChanges async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  Future<void> signOut() async {
    log.add('signOut');
    if (fails) throw StateError('no');
    currentUser = null;
    _changes.add(null);
  }
}

class _Alarms extends NoopReminderScheduler {
  _Alarms(this.log);
  final List<String> log;
  @override
  Future<void> cancel(int notificationId) async => log.add('cancel $notificationId');
  @override
  Future<void> resync({required List<Reminder> reminders, required List<TaskItem> tasks}) async => log.add('resync ${reminders.length}');
}

Future<(ProviderContainer, _Auth, List<String>)> _account({Future<void> Function()? saved, bool unlocked = true}) async {
  SharedPreferences.setMockInitialValues({LastOwner.prefsKey: LastOwner.account});
  final log = <String>[];
  final auth = _Auth(log);
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    authServiceProvider.overrideWithValue(auth),
    initialUserProvider.overrideWithValue(auth.currentUser),
    unlockCheckProvider.overrideWithValue(() async => unlocked),
    deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
    cloudWritesSavedProvider.overrideWithValue(saved ?? () async {}),
    reminderSchedulerProvider.overrideWithValue(_Alarms(log)),
    recordsRepositoryProvider.overrideWithValue(
        FakeRecordsRepository()..reminders['r'] = Reminder(id: 'r', title: 'secret', remindAt: _now.add(const Duration(hours: 3)))),
  ]);
  addTearDown(c.dispose);
  return (c, auth, log);
}

Widget _app(ProviderContainer c, Widget child, {String lang = 'en'}) => UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: BoloTheme.dark(),
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  group('signing out', () {
    test('saves first, then silences the account\'s alarms, then signs out', () async {
      final order = <String>[];
      final (c, _, log) = await _account(saved: () async => order.add('saved'));
      expect(await c.read(accountSessionProvider).signOut(), SignOutResult.done);
      expect(order, ['saved']);
      final id = Reminder(id: 'r', title: '', remindAt: _now).notificationId;
      expect(log, ['cancel $id', 'cancel ${LocalReminderScheduler.dailySummaryId}', 'signOut']);
      final prefs = c.read(sharedPreferencesProvider);
      expect(prefs.getString(LastOwner.prefsKey), LastOwner.guest);
      expect(c.read(accountLostProvider), isFalse, reason: 'the user did it');
    });

    test('offline with unsaved changes: nothing happens', () async {
      final (c, auth, log) = await _account(saved: () async => throw TimeoutException('offline'));
      expect(await c.read(accountSessionProvider).signOut(), SignOutResult.unsaved);
      expect(log, isEmpty);
      expect(auth.currentUser, isNotNull);
    });

    test('a failure leaves the user signed in, with the alarms set again', () async {
      final (c, auth, log) = await _account();
      auth.fails = true;
      expect(await c.read(accountSessionProvider).signOut(), SignOutResult.failed);
      expect(log.last, 'resync 1');
      expect(c.read(sharedPreferencesProvider).getString(LastOwner.prefsKey), LastOwner.account);
    });

    test('not while locked; two taps are one; a guest has nothing to sign out of', () async {
      final (locked, _, log) = await _account(unlocked: false);
      expect(await locked.read(accountSessionProvider).signOut(), SignOutResult.locked);
      expect(log, isEmpty);
      final (c, _, twice) = await _account();
      final s = c.read(accountSessionProvider);
      await Future.wait([s.signOut(), s.signOut()]);
      expect(twice.where((e) => e == 'signOut'), hasLength(1));
      await pumpEventQueue();
      expect(await s.signOut(), SignOutResult.noAccount);
    });

    test('an account that disappears by itself is noticed; signing in clears it', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await LastOwner.save(prefs, registered: false);
      expect(prefs.getBool(LastOwner.lostKey), isNull, reason: 'a guest lost nothing');
      await LastOwner.save(prefs, registered: true);
      await LastOwner.save(prefs, registered: false);
      expect(prefs.getBool(LastOwner.lostKey), isTrue);
      await LastOwner.save(prefs, registered: false);
      expect(prefs.getBool(LastOwner.lostKey), isTrue, reason: 'until the user has seen it');
      await LastOwner.save(prefs, registered: true);
      expect(prefs.getBool(LastOwner.lostKey), isNull);
    });

    testWidgets('signing out is not offered while nobody can sign in again (v1.9.6)', (tester) async {
      final (c, _, _) = await _account();
      await tester.pumpWidget(_app(c, const Scaffold(body: SingleChildScrollView(child: AccountCard()))));
      await tester.pumpAndSettle();
      expect(find.text('someone@example.com'), findsOneWidget);
      expect(find.byKey(const ValueKey('signOut')), findsNothing);
      expect(find.byKey(const ValueKey('accountBackup')), findsOneWidget);
      expect(find.byKey(const ValueKey('aboutDeleting')), findsOneWidget);
    });

    testWidgets('the card: consequences must be ticked before signing out', (tester) async {
      final (c, _, log) = await _account();
      await tester.pumpWidget(_app(c, const Scaffold(body: SingleChildScrollView(child: AccountCard(canSignOut: true)))));
      await tester.pumpAndSettle();
      expect(find.text('someone@example.com'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('signOut')));
      await tester.pumpAndSettle();
      expect(find.textContaining('no sign-in screen'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('signOutConfirm')));
      await tester.tap(find.byKey(const ValueKey('signOutConfirm')));
      await tester.pumpAndSettle();
      expect(log, isEmpty, reason: 'not ticked yet');
      await tester.ensureVisible(find.byKey(const ValueKey('signOutUnderstood')));
      await tester.tap(find.byKey(const ValueKey('signOutUnderstood')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('signOutConfirm')));
      await tester.pumpAndSettle();
      expect(log.last, 'signOut');
      expect(find.text('You are signed out. Nothing was deleted.'), findsOneWidget);
      expect(find.byKey(const ValueKey('signOut')), findsNothing);
      expect(find.text('Guest (no account)'), findsOneWidget);
    });

    testWidgets('deleting an account is explained, never pretended', (tester) async {
      final (c, _, log) = await _account();
      await tester.pumpWidget(_app(c, const Scaffold(body: SingleChildScrollView(child: AccountCard()))));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('aboutDeleting')));
      await tester.pumpAndSettle();
      expect(find.textContaining("can't delete an account yet"), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });

    for (final lang in ['bn', 'en']) {
      testWidgets('card and dialogs fit a small phone with large text ($lang)', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final (c, _, _) = await _account();
        await tester.pumpWidget(_app(c, const Scaffold(body: SingleChildScrollView(child: AccountCard(canSignOut: true))), lang: lang));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('signOut')));
        await tester.tap(find.byKey(const ValueKey('signOut')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('backup', () {
    late BoloDatabase db;
    setUp(() => db = BoloDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    DriftRecordsRepository repo(BoloDatabase d, String owner, {DateTime? at}) =>
        DriftRecordsRepository(d, ownerScope: owner, deviceId: 'd', clock: () => at ?? _now);
    Future<Map<String, Object?>> row(String id) async =>
        (await db.customSelect('SELECT * FROM expenses WHERE id = ?', variables: [Variable<String>(id)]).getSingle()).data;

    Future<void> note(String id, String owner) => db.into(db.notes).insert(
        NotesCompanion.insert(id: id, ownerScope: owner, createdAt: 1, updatedAt: 1, lastDeviceId: 'd', body: 'text $id'));

    test('an account\'s backup has the account\'s notes, not the guest\'s', () async {
      SharedPreferences.setMockInitialValues({});
      final identity = await DeviceIdentity.load(db);
      await note('mine', DeviceIdentity.accountScope('u1'));
      await note('guest', identity.guestScope);
      for (final (uid, id) in [('u1', 'mine'), (null, 'guest')]) {
        final c = ProviderContainer(overrides: [
          databaseProvider.overrideWithValue(db),
          deviceIdentityProvider.overrideWithValue(identity),
          registeredUidProvider.overrideWithValue(uid),
        ]);
        addTearDown(c.dispose);
        final notes = ((await c.read(backupServiceProvider).export())['tables'] as Map)['notes'] as List;
        expect([for (final n in notes) (n as Map)['id']], [id]);
      }
    });

    test('a record deleted in a newer backup is not deleted here', () async {
      await repo(db, 'device:a').saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
      final service = BackupService(db, ownerScope: 'device:a');
      final backup = await service.export();
      final r = ((backup['tables'] as Map)['expenses'] as List).single as Map<String, Object?>;
      r['deleted_at'] = r['updated_at'] = (r['updated_at'] as int) + 1000;
      final done = await service.restore(backup);
      expect((done.added, done.updated, done.kept), (0, 0, 1));
      expect((await row('e1'))['deleted_at'], isNull);
    });

    test('deleted here after the backup: stays deleted, and is counted as that', () async {
      final mine = repo(db, 'device:a');
      await mine.saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
      final service = BackupService(db, ownerScope: 'device:a');
      final backup = await service.export();
      await repo(db, 'device:a', at: _now.add(const Duration(hours: 1))).delete('expenses', 'e1');
      final done = await service.restore(backup);
      expect((done.kept, done.deletedHere), (0, 1));
    });

    test('another owner\'s record is never taken over', () async {
      await repo(db, 'account:u1').saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
      final backup = await BackupService(db, ownerScope: 'account:u1').export();
      (((backup['tables'] as Map)['expenses'] as List).single as Map)['updated_at'] = 9999999999999;
      final done = await BackupService(db, ownerScope: 'device:a').restore(backup);
      expect((done.added, done.updated, done.otherOwner), (0, 0, 1));
      expect((await row('e1'))['owner_scope'], 'account:u1');
    });

    test('asking what would happen writes nothing', () async {
      await repo(db, 'device:a').saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
      final backup = await BackupService(db, ownerScope: 'device:a').export();
      final other = BoloDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final service = BackupService(other, ownerScope: 'device:b');
      expect((await service.restore(backup, dryRun: true)).added, 1);
      expect((await other.customSelect('SELECT COUNT(*) AS n FROM expenses').getSingle()).data['n'], 0);
      expect((await service.restore(backup)).added, 1);
    });

    test('into an account: only what an account keeps on the phone', () async {
      await repo(db, 'device:a').saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
      await note('n1', 'device:a');
      final backup = await BackupService(db, ownerScope: 'device:a').export();
      final other = BoloDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final done = await BackupService(other, ownerScope: 'account:u1', kinds: BackupService.accountTables).restore(backup);
      expect((done.added, done.inAccount), (1, 1));
    });

    test('a damaged value stops the whole restore before anything is written', () async {
      final mine = repo(db, 'device:a');
      await mine.saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
      await mine.saveExpense(Expense(id: 'e2', amountPoisha: 200, spentAt: _now));
      final service = BackupService(db, ownerScope: 'device:a');
      for (final damage in <void Function(Map<String, Object?>)>[
        (r) => r['amount_minor'] = 'many',
        (r) => r['amount_minor'] = 1.5,
        (r) => r['category'] = 7,
        (r) => r['note'] = null,
        (r) => r.remove('spent_at'),
        (r) => r.remove('id'),
        (r) => r.remove('updated_at'),
      ]) {
        final backup = await service.export();
        final rows = (backup['tables'] as Map)['expenses'] as List;
        (rows.first as Map<String, Object?>)
          ..['amount_minor'] = 555
          ..['updated_at'] = 9999999999999;
        damage(rows.last as Map<String, Object?>);
        await expectLater(service.restore(backup), throwsFormatException);
        expect([(await row('e1'))['amount_minor'], (await row('e2'))['amount_minor']], [100, 200]);
      }
    });

    testWidgets('the restore question names what will be replaced; cancelling changes nothing', (tester) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      late Uint8List file;
      late DeviceIdentity identity;
      await tester.runAsync(() async {
        identity = await DeviceIdentity.load(db);
        await repo(db, identity.guestScope).saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: _now));
        final backup = await BackupService(db, ownerScope: identity.guestScope, clock: () => _now).export();
        (((backup['tables'] as Map)['expenses'] as List).single as Map<String, Object?>)
          ..['amount_minor'] = 999
          ..['updated_at'] = 9999999999999;
        file = BackupService.encode(backup);
      });
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        databaseProvider.overrideWithValue(db),
        deviceIdentityProvider.overrideWithValue(identity),
        registeredUidProvider.overrideWithValue(null),
        toolBridgeProvider.overrideWithValue(FakeToolBridge({'openBackupFile': (_) => file, 'isEncryptedBackup': (_) => false})),
      ]);
      addTearDown(c.dispose);
      await tester.pumpWidget(_app(c, const BackupScreen()));
      await tester.ensureVisible(find.byKey(const ValueKey('restoreBackup')));
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('restoreBackup')));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('restoreOverwrites')), findsOneWidget);
      expect(find.textContaining('1 on this phone will be replaced'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.text('Cancel'));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Restore cancelled.'), findsOneWidget);
      expect((await tester.runAsync(() => row('e1')))!['amount_minor'], 100);
    });
  });

  group('messages', () {
    test('the question shows the number, and it is not read aloud', () {
      final q = const ToolPhrases('en').confirmMessage('Rahim', 'sms', 'call me\n01999999999', '+880 1712-345678');
      expect(q, endsWith('?\n+880 1712-345678'));
      expect(withoutNumberLine(q), 'Send "call me\n01999999999" to Rahim on SMS?');
      final bn = const ToolPhrases('bn').confirmMessage('রহিম', 'whatsapp', 'আসছি', '01712345678');
      expect(bn, endsWith('\n০১৭১২৩৪৫৬৭৮'));
      expect(withoutNumberLine(bn), isNot(contains('০১৭')));
    });
  });

  group('permissions', () {
    test('everything private has details in both languages', () {
      for (final id in ['microphone', 'contacts', 'location', 'calendar', 'sms', 'call_log', 'accessibility', 'notification_access']) {
        for (final lang in ['bn', 'en']) {
          final f = PhoneText.of(lang).facts(id)!;
          expect([f.when, f.kept, f.leaves, f.without].every((s) => s.isNotEmpty), isTrue, reason: id);
        }
      }
      expect(PhoneText.of('en').facts('microphone')!.leaves, contains('may send the sound to its maker'));
      expect(PhoneText.of('en').intro, isNot(contains('nothing is uploaded')));
    });

    testWidgets('details open, and an allowed one can be turned off', (tester) async {
      tester.view.physicalSize = const Size(320, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final bridge = FakeToolBridge({'accessStatus': (_) => {'microphone': true, 'telephony': true}});
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        deviceBridgeProvider.overrideWithValue(FakeDeviceBridge()),
        toolBridgeProvider.overrideWithValue(bridge),
      ]);
      addTearDown(c.dispose);
      await tester.pumpWidget(_app(c, const PhoneAccessScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('What leaves the phone'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('details_microphone')));
      await tester.pumpAndSettle();
      expect(find.textContaining('What leaves the phone', findRichText: true), findsOneWidget);
      expect(find.byKey(const ValueKey('turnOff_sms')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('turnOff_microphone')));
      expect(bridge.calls.last, 'openAccess:name=app_details');
      expect(tester.takeException(), isNull);
    });
  });
}
