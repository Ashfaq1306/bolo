import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../security/app_lock.dart' show OwnerCheck;

/// Result of trying to place a call.
enum CallOutcome { called, dialer, invalid, failed }

/// Talks to the Android side (MainActivity.kt, "bolo/device" channel):
/// calls, music, apps, permissions, the wake word service, and the lock screen.
abstract class DeviceBridge {
  Future<bool> requestPermission(String name);
  Future<bool> hasPermission(String name);
  Future<CallOutcome> callNumber(String number);

  /// 'player' (a music app), 'youtube', or 'none'.
  Future<String> playMedia(String query);

  /// The opened app's name, or null if nothing matched.
  Future<String?> openApp(String name);

  Future<bool> isLocked();
  Future<bool> requestUnlock();
  /// Android's own fingerprint, face or PIN screen (app lock).
  Future<OwnerCheck> confirmOwner();

  /// Keeps Bolo's screen out of the recent-apps pictures.
  Future<void> hideInRecents(bool on);

  /// Asks Android to turn other sound down while Bolo speaks, and gives it back.
  Future<void> speechFocus(bool on);

  /// A call or another app took the sound over: Bolo should stop speaking.
  set onSpeechFocusLost(void Function()? handler);
  Future<void> endWakeSession();

  /// Whether Bolo was opened by the wake word (and over the lock screen).
  Future<({bool wake, bool locked})> consumeWake();

  Future<void> wakeStart({required String name, required String label, required double threshold});
  Future<void> wakeStop();
  Future<void> wakePause();
  Future<void> wakeResume();
  Future<bool> wakeRunning();

  /// True once after "Stop listening" was tapped on the hands-free
  /// notification: the setting must follow.
  Future<bool> consumeHandsFreeOff();

  /// The emergency stop is on: no microphone, no wake word.
  Future<bool> emergencyStopped();

  /// Whether the wake word listener is recording from the mic right now.
  Future<bool> wakeMicInUse();

  /// The phone's speech recognition setup, for the Voice check screen.
  Future<Map<String, Object?>> speechEnvironment();
  Future<bool> wakeKnowsName(String name);

  Future<bool> canAppearOverApps();
  Future<void> openAppearOverAppsSettings();
  Future<bool> canUseFullScreen();
  Future<void> openFullScreenSettings();

  /// Fires when the user says the wake word while Bolo is open
  /// (locked = it was shown over the lock screen).
  set onWake(void Function(bool locked)? handler);

  /// A tap on one of Bolo's background notifications ("money_sms",
  /// "hands_free") while Bolo is running.
  set onAction(void Function(String action)? handler);

  /// The notification tap that started Bolo, if any (once).
  Future<String?> consumeAction();
}

class ChannelDeviceBridge implements DeviceBridge {
  ChannelDeviceBridge() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWake') {
        final locked = (call.arguments as Map?)?['locked'] == true;
        _onWake?.call(locked);
      } else if (call.method == 'onAction' && call.arguments is String) {
        _onAction?.call(call.arguments as String);
      } else if (call.method == 'onSpeechFocusLost') {
        _onSpeechFocusLost?.call();
      }
    });
  }

  static const _channel = MethodChannel('bolo/device');
  void Function(bool locked)? _onWake;
  void Function(String action)? _onAction;
  void Function()? _onSpeechFocusLost;

  @override
  set onSpeechFocusLost(void Function()? handler) => _onSpeechFocusLost = handler;

  @override
  set onAction(void Function(String action)? handler) => _onAction = handler;

  @override
  Future<String?> consumeAction() => _call<String>('consumeAction');

  @override
  set onWake(void Function(bool locked)? handler) => _onWake = handler;

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // not Android (tests, other platforms)
    } on PlatformException catch (e) {
      debugPrint('bolo/device $method failed: ${e.message}');
      return null;
    }
  }

  @override
  Future<bool> requestPermission(String name) async => await _call<bool>('requestPermission', {'name': name}) ?? false;
  @override
  Future<bool> hasPermission(String name) async => await _call<bool>('hasPermission', {'name': name}) ?? false;

  @override
  Future<CallOutcome> callNumber(String number) async => switch (await _call<String>('callNumber', {'number': number})) {
        'called' => CallOutcome.called,
        'dialer' => CallOutcome.dialer,
        'invalid' => CallOutcome.invalid,
        _ => CallOutcome.failed,
      };

  @override
  Future<String> playMedia(String query) async => await _call<String>('playMedia', {'query': query}) ?? 'none';
  @override
  Future<String?> openApp(String name) => _call<String>('openApp', {'name': name});

  @override
  // Fail closed (docs/14 F3): if Android can't answer, treat the phone as locked.
  Future<bool> isLocked() async => await _call<bool>('isLocked') ?? true;
  @override
  Future<bool> requestUnlock() async => await _call<bool>('requestUnlock') ?? false;
  @override
  // Anything but a clear answer confirms nobody.
  Future<OwnerCheck> confirmOwner() async => switch (await _call<String>('confirmOwner')) {
        'confirmed' => OwnerCheck.confirmed,
        'cancelled' => OwnerCheck.cancelled,
        'no_screen_lock' => OwnerCheck.noScreenLock,
        _ => OwnerCheck.failed,
      };
  @override
  Future<void> hideInRecents(bool on) => _call<void>('hideInRecents', {'on': on});
  @override
  Future<void> speechFocus(bool on) => _call<void>('speechFocus', {'on': on});
  @override
  Future<void> endWakeSession() => _call<void>('endWakeSession');

  @override
  Future<({bool wake, bool locked})> consumeWake() async {
    final r = await _call<Map<Object?, Object?>>('consumeWake');
    return (wake: r?['wake'] == true, locked: r?['locked'] == true);
  }

  @override
  Future<void> wakeStart({required String name, required String label, required double threshold}) =>
      _call<bool>('wakeStart', {'name': name, 'label': label, 'threshold': threshold});
  @override
  Future<void> wakeStop() => _call<void>('wakeStop');
  @override
  Future<void> wakePause() => _call<void>('wakePause');
  @override
  Future<void> wakeResume() => _call<void>('wakeResume');
  @override
  Future<bool> wakeRunning() async => (await _call<Map<Object?, Object?>>('wakeStatus'))?['running'] == true;
  @override
  Future<bool> consumeHandsFreeOff() async => await _call<bool>('consumeHandsFreeOff') ?? false;
  @override
  Future<bool> emergencyStopped() async => await _call<bool>('emergencyStopped') ?? false;
  @override
  Future<bool> wakeMicInUse() async => (await _call<Map<Object?, Object?>>('wakeStatus'))?['listening'] == true;
  @override
  Future<Map<String, Object?>> speechEnvironment() async =>
      (await _call<Map<Object?, Object?>>('speechEnvironment'))?.map((k, v) => MapEntry('$k', v)) ?? const {};

  @override
  Future<bool> wakeKnowsName(String name) async => await _call<bool>('wakeKnowsName', {'name': name}) ?? false;

  @override
  Future<bool> canAppearOverApps() async => await _call<bool>('canAppearOverApps') ?? false;
  @override
  Future<void> openAppearOverAppsSettings() => _call<void>('openAppearOverAppsSettings');
  @override
  Future<bool> canUseFullScreen() async => await _call<bool>('canUseFullScreen') ?? false;
  @override
  Future<void> openFullScreenSettings() => _call<void>('openFullScreenSettings');
}

/// Does nothing; for tests.
class FakeDeviceBridge implements DeviceBridge {
  final calls = <String>[];
  bool locked = false;
  bool permissions = true;
  String? appToOpen;

  @override
  Future<bool> requestPermission(String name) async => permissions;
  @override
  Future<bool> hasPermission(String name) async => permissions;
  @override
  Future<CallOutcome> callNumber(String number) async {
    calls.add('call:$number');
    return permissions ? CallOutcome.called : CallOutcome.dialer;
  }

  @override
  Future<String> playMedia(String query) async {
    calls.add('play:$query');
    return 'player';
  }

  @override
  Future<String?> openApp(String name) async {
    calls.add('open:$name');
    return appToOpen;
  }

  @override
  Future<bool> isLocked() async => locked;
  @override
  Future<bool> requestUnlock() async => !locked;
  OwnerCheck owner = OwnerCheck.confirmed;
  @override
  Future<OwnerCheck> confirmOwner() async {
    calls.add('confirmOwner');
    return owner;
  }

  @override
  Future<void> hideInRecents(bool on) async => calls.add('hideInRecents:$on');
  @override
  Future<void> speechFocus(bool on) async => calls.add('speechFocus:$on');
  void Function()? speechFocusLost;
  @override
  set onSpeechFocusLost(void Function()? handler) => speechFocusLost = handler;
  @override
  Future<void> endWakeSession() async => calls.add('endWake');
  @override
  Future<({bool wake, bool locked})> consumeWake() async => (wake: false, locked: false);
  @override
  set onAction(void Function(String action)? handler) {}
  @override
  Future<String?> consumeAction() async => null;
  @override
  Future<void> wakeStart({required String name, required String label, required double threshold}) async =>
      calls.add('wakeStart:$name');
  @override
  Future<void> wakeStop() async => calls.add('wakeStop');
  @override
  Future<void> wakePause() async {
    calls.add('wakePause');
    wakeListening = false;
  }
  @override
  Future<void> wakeResume() async => calls.add('wakeResume');
  @override
  Future<bool> wakeRunning() async => wakeListening;
  bool wakeListening = false;
  bool handsFreeOff = false;
  bool stopped = false;
  @override
  Future<bool> consumeHandsFreeOff() async {
    final off = handsFreeOff;
    handsFreeOff = false;
    return off;
  }
  @override
  Future<bool> emergencyStopped() async => stopped;
  @override
  Future<bool> wakeMicInUse() async => wakeListening;
  @override
  Future<Map<String, Object?>> speechEnvironment() async => const {};
  @override
  Future<bool> wakeKnowsName(String name) async => name != 'tuntuni';
  @override
  Future<bool> canAppearOverApps() async => true;
  @override
  Future<void> openAppearOverAppsSettings() async {}
  @override
  Future<bool> canUseFullScreen() async => true;
  @override
  Future<void> openFullScreenSettings() async {}
  @override
  set onWake(void Function(bool locked)? handler) {}
}
