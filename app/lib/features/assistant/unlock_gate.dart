import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'assistant_settings.dart';
import 'device_bridge.dart';

/// Is the phone unlocked? (docs/14 § 14.11, F3/F5.)
///
/// **Fail closed:** any error, timeout or unknown answer counts as locked.
/// Personal data (records, contacts, answers about records) and actions in
/// someone's name are only shown or executed when this returns true.
///
/// "Unlocked" means Android's keyguard is not showing
/// (`KeyguardManager.isKeyguardLocked`). Bolo has no app lock of its own.
Future<bool> deviceUnlocked(DeviceBridge device, {Duration timeout = const Duration(seconds: 2)}) async {
  try {
    final locked = await device.isLocked().timeout(timeout);
    return !locked;
  } catch (_) {
    return false;
  }
}

/// Like [deviceUnlocked], but if the phone is locked it asks Android to show
/// the unlock screen and waits for the user. True only when the phone is
/// verifiably unlocked afterwards.
Future<bool> ensureUnlocked(DeviceBridge device, {Duration waitForUser = const Duration(minutes: 2)}) async {
  if (await deviceUnlocked(device)) return true;
  try {
    final ok = await device.requestUnlock().timeout(waitForUser);
    if (!ok) return false;
  } catch (_) {
    return false;
  }
  return deviceUnlocked(device);
}

/// The non-interactive check, for the execution layers (ToolExecutor,
/// CommandSaver). Overridden in tests.
final unlockCheckProvider = Provider<Future<bool> Function()>((ref) {
  final device = ref.watch(deviceBridgeProvider);
  return () => deviceUnlocked(device);
});

/// Thrown by an execution layer asked to act while the phone is locked.
class DeviceLocked implements Exception {
  const DeviceLocked();
  @override
  String toString() => 'The phone is locked.';
}
