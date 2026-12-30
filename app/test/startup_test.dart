// Bolo must always leave the launch screen, whatever Firebase or the
// notification plugin does, and must not pay for it with the user's records.
import 'dart:async';

import 'package:bolo_app/app.dart';
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/startup.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/data/device_identity.dart';
import 'package:bolo_app/features/migration/guest_migration.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/update/app_updater.dart';
import 'package:drift/native.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _User extends Fake implements User {
  _User(this.uid, {required this.isAnonymous});
  @override
  final String uid;
  @override
  final bool isAnonymous;
}

/// A notification plugin whose start can hang or fail.
class _Plugin extends Fake implements FlutterLocalNotificationsPlugin {
  Future<bool?> Function() onStart = () async => true;
  int starts = 0;
  int scheduled = 0;

  @override
  dynamic noSuchMethod(Invocation i) {
    switch (i.memberName) {
      case #initialize:
        starts++;
        return onStart();
      case #zonedSchedule:
        scheduled++;
        return Future<void>.value();
      case #resolvePlatformSpecificImplementation:
        return null;
    }
    return super.noSuchMethod(i);
  }
}

class _Updater implements AppUpdater {
  int checks = 0;
  @override
  Future<AppUpdate?> check() async {
    checks++;
    return null;
  }

  @override
  Stream<AppUpdate?> get liveUpdates => const Stream.empty();
  @override
  Future<bool> openDownload(AppUpdate update) async => true;
}

const _short = Duration(milliseconds: 20);
Future<void> _never() => Completer<void>().future;
Future<void> _ok() async {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DhakaTime.ensureInitialized();

  late BoloDatabase db;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = BoloDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  group('a start-up step', () {
    test('that hangs or fails ends, and says so', () async {
      expect(await startStep('x', _never, limit: _short), isFalse);
      expect(await startStep('x', () async => throw StateError('x'), limit: _short), isFalse);
      expect(await startStep('x', () => throw StateError('at once'), limit: _short), isFalse);
      expect(await startStep('x', _ok, limit: _short), isTrue);
    });
  });

  group('restoring the session', () {
    Future<RestoredSession> restore({
      Future<void> Function() start = _ok,
      Stream<User?> Function()? changes,
      User? Function()? current,
    }) =>
        restoreSession(
          start: start,
          changes: changes ?? () => Stream.value(null),
          current: current ?? () => null,
          startLimit: _short,
          limit: _short,
        );

    test('Firebase hangs or fails: unknown, not "nobody"', () async {
      expect((await restore(start: _never)).known, isFalse);
      expect((await restore(start: () async => throw StateError('x'))).known, isFalse);
    });

    test('Firebase answers: known, with or without a user', () async {
      final nobody = await restore();
      expect(nobody.known, isTrue);
      expect(nobody.user, isNull);
      final user = _User('a', isAnonymous: false);
      expect((await restore(changes: () => Stream.value(user))).user, same(user));
    });

    test('no answer about the user: the current one if there is one, else unknown', () async {
      Stream<User?> silent() => StreamController<User?>().stream;
      final user = _User('a', isAnonymous: true);
      expect((await restore(changes: silent, current: () => user)).user, same(user));
      expect((await restore(changes: silent)).known, isFalse);
      expect((await restore(changes: silent, current: () => throw StateError('x'))).known, isFalse);
    });
  });

  group('old guest data is not left behind', () {
    test('a launch without Firebase does not use up the one-time check', () async {
      await rememberSession(const RestoredSession.unknown(), db: db, prefs: prefs);
      expect(await db.meta(MetaKeys.legacyChecked), isNull);
      expect(prefs.getString(LastOwner.prefsKey), isNull);

      // The next launch works and finds the owner of the old data.
      await rememberSession(RestoredSession.known(_User('old', isAnonymous: true)), db: db, prefs: prefs);
      expect(await db.meta(MetaKeys.legacyAnonUid), 'old');
    });

    test('no new session until it is known who was signed in', () async {
      var answer = const RestoredSession.unknown();
      var asked = 0;
      Future<bool> known({bool failed = false}) => ensureSessionKnown(
            db: db,
            prefs: prefs,
            firebaseFailed: failed,
            restore: () async {
              asked++;
              return answer;
            },
          );

      expect(await known(), isFalse);
      answer = RestoredSession.known(_User('old', isAnonymous: true));
      expect(await known(), isTrue);
      expect(await db.meta(MetaKeys.legacyAnonUid), 'old');
      expect(await known(), isTrue);
      expect(asked, 2, reason: 'a normal launch does not ask again');
      expect(await known(failed: true), isTrue);
      expect(asked, 3, reason: 'Firebase failed at launch: start it again');
    });

    test('the migration waits while Firebase is not running, and journals nothing', () async {
      await GuestMigration.rememberLegacyUser(db, anonymousUid: 'old');
      final migration = GuestMigration(db: db, identity: await DeviceIdentity.load(db), sourceFor: (_) => null);
      expect((await migration.run()).phase, MigrationPhase.cacheOnly);
      expect(await db.select(db.migrationRuns).get(), isEmpty);
    });
  });

  group('an account is not shown an empty guest workspace', () {
    test('asks only when an account may be involved', () async {
      const unknown = RestoredSession.unknown();
      expect(LastOwner.mustAsk(unknown, prefs), isTrue, reason: 'updated from a version that did not write it down');
      await LastOwner.save(prefs, registered: true);
      expect(LastOwner.mustAsk(unknown, prefs), isTrue);
      expect(LastOwner.mustAsk(RestoredSession.known(_User('a', isAnonymous: false)), prefs), isFalse);
      await LastOwner.save(prefs, registered: false);
      expect(LastOwner.mustAsk(unknown, prefs), isFalse, reason: 'guests go straight in');
    });

    test('the kind of owner is remembered, never the account', () async {
      await rememberSession(RestoredSession.known(_User('secret-uid', isAnonymous: false)), db: db, prefs: prefs);
      expect(prefs.getString(LastOwner.prefsKey), LastOwner.account);
      await rememberSession(RestoredSession.known(_User('anon', isAnonymous: true)), db: db, prefs: prefs);
      expect(prefs.getString(LastOwner.prefsKey), LastOwner.guest);
    });

    testWidgets('the screen offers both ways out, in both languages on a small phone', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final lang in ['en', 'bn']) {
        var continued = 0;
        final answer = Completer<bool>();
        await tester.pumpWidget(AccountUnavailableApp(
          key: ValueKey(lang),
          locale: Locale(lang),
          onRetry: () => answer.future,
          onContinue: () => continued++,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.byType(FilledButton));
        await tester.tap(find.byType(FilledButton));
        await tester.pump();
        expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull, reason: 'one attempt at a time');
        answer.complete(false);
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);

        await tester.ensureVisible(find.byType(TextButton));
        await tester.tap(find.byType(TextButton));
        expect(continued, 1);
      }
    });
  });

  testWidgets('the database error screen shows before Firebase is ready', (tester) async {
    final ready = Completer<void>();
    final updater = _Updater();
    await tester.pumpWidget(DatabaseErrorApp(locale: const Locale('en'), updater: updater, ready: ready.future));
    await tester.pumpAndSettle();
    expect(find.textContaining("couldn't open its data"), findsOneWidget);
    expect(updater.checks, 0);
    ready.complete();
    await tester.pumpAndSettle();
    expect(updater.checks, 1);
  });

  group('notifications', () {
    final reminder = Reminder(id: 'r', title: 'x', remindAt: DateTime.now().add(const Duration(days: 1)));

    test('a failed start is tried again before alarms are set', () async {
      final plugin = _Plugin()..onStart = () async => throw StateError('x');
      final scheduler = LocalReminderScheduler(plugin: plugin);
      expect(await startStep('notifications', scheduler.init, limit: _short), isFalse);
      plugin.onStart = () async => true;
      await scheduler.resync(reminders: [reminder], tasks: const []);
      expect(plugin.starts, 2);
      expect(plugin.scheduled, 1);
      await scheduler.resync(reminders: [reminder], tasks: const []);
      expect(plugin.starts, 2, reason: 'started once is enough');
    });

    test('a plugin that keeps failing never throws into the app', () async {
      final plugin = _Plugin()..onStart = () async => throw StateError('x');
      final scheduler = LocalReminderScheduler(plugin: plugin);
      await scheduler.resync(reminders: [reminder], tasks: const []);
      expect(await scheduler.requestPermissions(), isFalse);
    });
  });
}
