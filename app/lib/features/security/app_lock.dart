import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../core/providers.dart';
import '../assistant/assistant_settings.dart';
import '../assistant/unlock_gate.dart';

/// App lock (v1.9.2, docs/40): optional, off by default. Opening Bolo then
/// asks for the phone's own fingerprint, face, PIN or pattern. Bolo has no PIN
/// of its own, never sees the user's, and needs no permission for this.
///
/// It hides Bolo from someone holding the unlocked phone. It does not encrypt
/// the database.

/// How long Bolo may be away before it locks.
enum LockAfter {
  now(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5)),
  halfHour(Duration(minutes: 30));

  const LockAfter(this.time);
  final Duration time;
}

/// What Android answered when asked to confirm that it's the owner.
enum OwnerCheck {
  confirmed,
  cancelled,

  /// The phone has no PIN, pattern or password.
  noScreenLock,

  /// Android gave no usable answer: nobody was confirmed.
  failed,
}

@immutable
class AppLock {
  const AppLock({this.enabled = false, this.locked = false, this.after = LockAfter.oneMinute, this.asking = false, this.problem});
  final bool enabled;
  final bool locked;
  final LockAfter after;

  /// Android's own unlock screen is open.
  final bool asking;

  /// Why the last try to unlock didn't work, if it failed.
  final OwnerCheck? problem;

  AppLock copyWith({bool? enabled, bool? locked, LockAfter? after, bool? asking, OwnerCheck? problem}) => AppLock(
        enabled: enabled ?? this.enabled,
        locked: locked ?? this.locked,
        after: after ?? this.after,
        asking: asking ?? this.asking,
        problem: problem,
      );
}

class AppLockNotifier extends Notifier<AppLock> {
  static const enabledKey = 'app_lock_on';
  static const afterKey = 'app_lock_after';

  DateTime? _leftAt;

  /// Runs along with the clock, so setting the clock back doesn't keep Bolo open.
  Stopwatch? _away;
  Future<OwnerCheck>? _check;

  @override
  AppLock build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final on = prefs.getBool(enabledKey) ?? false;
    final after = LockAfter.values.asNameMap()[prefs.getString(afterKey)] ?? LockAfter.oneMinute;
    // Started again: always locked.
    return AppLock(enabled: on, locked: on, after: after);
  }

  /// Keeps Bolo out of the recent-apps pictures while the lock is on.
  Future<void> applyRecents() => ref.read(deviceBridgeProvider).hideInRecents(state.enabled);

  /// Bolo went to the background.
  void left() {
    // Android's unlock screen covers Bolo too: that isn't leaving.
    if (!state.enabled || state.locked || _check != null) return;
    if (state.after == LockAfter.now) {
      state = state.copyWith(locked: true);
      return;
    }
    _leftAt ??= ref.read(clockProvider)();
    _away ??= Stopwatch()..start();
  }

  /// Bolo is in front again (or was called by name): lock if it was away too long.
  void returned() {
    final leftAt = _leftAt;
    final away = _away?.elapsed ?? Duration.zero;
    _leftAt = null;
    _away = null;
    if (leftAt == null || !state.enabled || state.locked) return;
    final byClock = ref.read(clockProvider)().difference(leftAt);
    if (byClock.isNegative || byClock >= state.after.time || away >= state.after.time) state = state.copyWith(locked: true);
  }

  /// One question at a time: Android's screen opens once, however many ask.
  Future<OwnerCheck> _confirm() => _check ??= () async {
        state = state.copyWith(asking: true);
        OwnerCheck answer;
        try {
          answer = await ref.read(deviceBridgeProvider).confirmOwner();
        } catch (_) {
          answer = OwnerCheck.failed;
        } finally {
          _check = null;
        }
        if (ref.mounted) state = state.copyWith(asking: false);
        return answer;
      }();

  /// True when Bolo is open now. Only a confirmed owner opens it, or a phone
  /// whose screen lock was removed (that needs the owner's PIN in Android, and
  /// staying shut would lock the owner out of their own records for good).
  Future<bool> unlock() async {
    if (!state.locked) return true;
    final answer = await _confirm();
    if (!ref.mounted) return false;
    final open = answer == OwnerCheck.confirmed || answer == OwnerCheck.noScreenLock;
    state = state.copyWith(locked: !open, problem: open || answer == OwnerCheck.cancelled ? null : answer);
    return open;
  }

  /// Switching it on or off is confirmed by the owner first.
  Future<OwnerCheck> setEnabled(bool on) async {
    final answer = await _confirm();
    if (!ref.mounted) return answer;
    final allowed = answer == OwnerCheck.confirmed || (!on && answer == OwnerCheck.noScreenLock);
    if (!allowed) return answer;
    await ref.read(sharedPreferencesProvider).setBool(enabledKey, on);
    state = AppLock(enabled: on, after: state.after);
    await applyRecents();
    return OwnerCheck.confirmed;
  }

  Future<void> setAfter(LockAfter after) async {
    state = state.copyWith(after: after);
    await ref.read(sharedPreferencesProvider).setString(afterKey, after.name);
  }
}

final appLockProvider = NotifierProvider<AppLockNotifier, AppLock>(AppLockNotifier.new);

/// Before personal data is shown or something is done in the user's name:
/// the phone is unlocked, and so is Bolo. Asks for each when needed; false
/// unless both are certain.
Future<bool> ensureOwner(T Function<T>(ProviderListenable<T>) read) async =>
    await ensureUnlocked(read(deviceBridgeProvider)) && await read(appLockProvider.notifier).unlock();

/// The same check without asking, for the execution layers (ToolExecutor,
/// CommandSaver). Overridden in tests.
final unlockCheckProvider = Provider<Future<bool> Function()>((ref) {
  final device = ref.watch(deviceBridgeProvider);
  return () async => await deviceUnlocked(device) && !ref.read(appLockProvider).locked;
});
