// Bolo's own lock (v1.9.2) and the sound focus of spoken replies.
import 'dart:async';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/security/app_lock.dart';
import 'package:bolo_app/features/security/lock_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _now = DhakaTime.at(2026, 12, 30, 14);

class _SlowOwner extends FakeDeviceBridge {
  final answer = Completer<OwnerCheck>();
  @override
  Future<OwnerCheck> confirmOwner() {
    calls.add('confirmOwner');
    return answer.future;
  }
}

Future<ProviderContainer> _container(FakeDeviceBridge device, {bool on = true, LockAfter after = LockAfter.oneMinute}) async {
  _now = DhakaTime.at(2026, 12, 30, 14);
  SharedPreferences.setMockInitialValues({if (on) AppLockNotifier.enabledKey: true, AppLockNotifier.afterKey: after.name});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    clockProvider.overrideWithValue(() => _now),
    deviceBridgeProvider.overrideWithValue(device),
  ]);
  addTearDown(c.dispose);
  return c;
}

extension on ProviderContainer {
  AppLockNotifier get lock => read(appLockProvider.notifier);
  AppLock get state => read(appLockProvider);
}

void main() {
  setUpAll(DhakaTime.ensureInitialized);

  test('off by default: nothing is asked and nothing is hidden', () async {
    final device = FakeDeviceBridge();
    final c = await _container(device, on: false);
    expect(c.state.enabled || c.state.locked, isFalse);
    c.lock.left();
    _now = _now.add(const Duration(days: 1));
    c.lock.returned();
    expect(c.state.locked, isFalse);
    expect(await ensureOwner(c.read), isTrue);
    expect(device.calls, isEmpty);
  });

  test('a restart always starts locked; only the owner opens it', () async {
    final device = FakeDeviceBridge()..owner = OwnerCheck.cancelled;
    final c = await _container(device);
    expect(c.state.locked, isTrue);
    expect(await c.lock.unlock(), isFalse);
    expect(c.state.problem, isNull, reason: 'cancelling is no error');
    device.owner = OwnerCheck.failed;
    expect(await c.lock.unlock(), isFalse);
    expect(c.state.problem, OwnerCheck.failed);
    device.owner = OwnerCheck.confirmed;
    expect(await c.lock.unlock(), isTrue);
    expect(c.state.locked, isFalse);
  });

  test('an owner who removed the phone\'s screen lock is not shut out', () async {
    final c = await _container(FakeDeviceBridge()..owner = OwnerCheck.noScreenLock);
    expect(await c.lock.unlock(), isTrue);
  });

  test('locks after the chosen time, not before', () async {
    final c = await _container(FakeDeviceBridge());
    await c.lock.unlock();
    c.lock.left();
    _now = _now.add(const Duration(seconds: 59));
    c.lock.returned();
    expect(c.state.locked, isFalse);
    c.lock.left();
    _now = _now.add(const Duration(seconds: 60));
    c.lock.returned();
    expect(c.state.locked, isTrue);
  });

  test('setting the clock back does not keep Bolo open', () async {
    final c = await _container(FakeDeviceBridge());
    await c.lock.unlock();
    c.lock.left();
    _now = _now.subtract(const Duration(hours: 1));
    c.lock.returned();
    expect(c.state.locked, isTrue);
  });

  test('"right away" locks on leaving, but not because of Android\'s unlock screen', () async {
    final device = _SlowOwner();
    final c = await _container(device, after: LockAfter.now);
    final opened = c.lock.unlock();
    unawaited(c.lock.unlock()); // asked twice: Android's screen opens once
    c.lock.left(); // that screen covers Bolo
    device.answer.complete(OwnerCheck.confirmed);
    expect(await opened, isTrue);
    c.lock.returned();
    expect(c.state.locked, isFalse);
    expect(device.calls.where((x) => x == 'confirmOwner'), hasLength(1));
    c.lock.left();
    expect(c.state.locked, isTrue);
  });

  test('switching it on or off needs the owner', () async {
    final device = FakeDeviceBridge()..owner = OwnerCheck.noScreenLock;
    final c = await _container(device, on: false);
    expect(await c.lock.setEnabled(true), OwnerCheck.noScreenLock);
    expect(c.state.enabled, isFalse);
    device.owner = OwnerCheck.confirmed;
    expect(await c.lock.setEnabled(true), OwnerCheck.confirmed);
    expect((c.state.enabled, c.state.locked), (true, false));
    expect(c.read(sharedPreferencesProvider).getBool(AppLockNotifier.enabledKey), isTrue);
    expect(device.calls, contains('hideInRecents:true'));
    device.owner = OwnerCheck.cancelled;
    await c.lock.setEnabled(false);
    expect(c.state.enabled, isTrue);
  });

  test('while locked, nothing personal is shown, saved or done', () async {
    final device = FakeDeviceBridge()..owner = OwnerCheck.cancelled;
    final c = await _container(device);
    expect(await c.read(unlockCheckProvider)(), isFalse, reason: 'CommandSaver and ToolExecutor');
    expect(await ensureOwner(c.read), isFalse, reason: 'cards, answers and Money SMS');
    device.owner = OwnerCheck.confirmed;
    expect(await ensureOwner(c.read), isTrue);
    expect(await c.read(unlockCheckProvider)(), isTrue);
    device.locked = true;
    expect(await c.read(unlockCheckProvider)(), isFalse, reason: 'the phone\'s own lock still counts');
  });

  testWidgets('the lock covers pages and sheets, keeps them, and "back" closes nothing', (tester) async {
    final device = FakeDeviceBridge()..owner = OwnerCheck.cancelled;
    final c = await _container(device);
    var popped = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') popped++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: AppLockObserver(
        child: MaterialApp(
          theme: BoloTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          builder: (context, child) => AppLockCover(child: child!),
          home: const Scaffold(body: TextField(key: ValueKey('note'))),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lockScreen')), findsOneWidget);
    expect(find.byKey(const ValueKey('note')), findsNothing, reason: 'offstage');
    expect(device.calls.where((x) => x == 'confirmOwner'), hasLength(1), reason: 'asks once by itself, no loop');
    await tester.binding.handlePopRoute();
    expect(popped, 1);
    expect(c.state.locked, isTrue);

    device.owner = OwnerCheck.confirmed;
    await tester.tap(find.byKey(const ValueKey('lockOpen')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lockScreen')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('note')), 'half a note');

    device.owner = OwnerCheck.cancelled;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    _now = _now.add(const Duration(minutes: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lockScreen')), findsOneWidget);

    // Called by name: Home answers without personal data; the lock is back after it.
    c.read(wakeSessionProvider.notifier).begin(locked: true);
    await tester.pump();
    expect(find.byKey(const ValueKey('lockScreen')), findsNothing);
    expect(await c.read(unlockCheckProvider)(), isFalse);
    await c.read(wakeSessionProvider.notifier).end();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lockScreen')), findsOneWidget);

    device.owner = OwnerCheck.confirmed;
    await tester.tap(find.byKey(const ValueKey('lockOpen')));
    await tester.pumpAndSettle();
    expect(find.text('half a note'), findsOneWidget);
  });
}
