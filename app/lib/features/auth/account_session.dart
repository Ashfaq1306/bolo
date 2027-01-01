import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/startup.dart';
import '../reminders/reminder_scheduler.dart';
import '../security/app_lock.dart';

/// Signing out of an old registered account (v1.9.5, docs/47).
///
/// Nothing is deleted: not in the account, not on the phone. Afterwards Bolo
/// is a guest again and can't read the account.
enum SignOutResult {
  done,

  /// There is no account to sign out of.
  noAccount,

  /// The phone or Bolo is locked.
  locked,

  /// Changes are still waiting to reach the account (offline): signing out
  /// now would strand them, so nothing was done.
  unsaved,

  /// It didn't work. The user is still signed in and nothing changed.
  failed,
}

/// Finishes when every change made on this phone has reached the account.
final cloudWritesSavedProvider = Provider<Future<void> Function()>((ref) => FirebaseFirestore.instance.waitForPendingWrites);

const signOutSaveLimit = Duration(seconds: 10);
const _stepLimit = Duration(seconds: 8);

class AccountSession {
  AccountSession(this._ref);
  final Ref _ref;
  Future<SignOutResult>? _running;

  /// Two taps are one sign-out.
  Future<SignOutResult> signOut() => _running ??= _signOut().whenComplete(() => _running = null);

  Future<SignOutResult> _signOut() async {
    // The session itself, as well: what the providers say can be a moment old.
    if (_ref.read(registeredUidProvider) == null || _ref.read(authServiceProvider).isAnonymous) return SignOutResult.noAccount;
    if (!await _ref.read(unlockCheckProvider)()) return SignOutResult.locked;
    try {
      await _ref.read(cloudWritesSavedProvider)().timeout(signOutSaveLimit);
    } catch (e) {
      debugPrint('Sign-out: changes not saved yet (${e.runtimeType})');
      return SignOutResult.unsaved;
    }

    // The account's alarms first: if Bolo is closed halfway it is still
    // signed in, and the next start sets them again. The other way round,
    // they would keep ringing with the account's texts.
    final scheduler = _ref.read(reminderSchedulerProvider);
    try {
      // Not through remindersProvider: nobody may be listening to it now
      // (another page is on top), and then it never answers.
      final records = _ref.read(recordsRepositoryProvider);
      final reminders = await records.watchPendingReminders().first.timeout(_stepLimit);
      final tasks = await records.watchOpenTasks().first.timeout(_stepLimit);
      for (final r in reminders) {
        await scheduler.cancel(r.notificationId);
      }
      for (final t in tasks) {
        await scheduler.cancel(t.notificationId);
      }
      await scheduler.cancel(LocalReminderScheduler.dailySummaryId);

      final auth = _ref.read(authServiceProvider);
      try {
        await auth.signOut().timeout(_stepLimit);
      } catch (_) {
        // Who is signed in now decides, not how the call ended.
      }
      if (!auth.isAnonymous) throw StateError('still signed in');
    } catch (e) {
      debugPrint('Sign-out failed: ${e.runtimeType}');
      await _setAlarmsAgain(scheduler);
      return SignOutResult.failed;
    }
    // Done on purpose, so there is nothing to warn about.
    final prefs = _ref.read(sharedPreferencesProvider);
    await LastOwner.save(prefs, registered: false);
    await prefs.remove(LastOwner.lostKey);
    _ref.invalidate(accountLostProvider);
    return SignOutResult.done;
  }

  Future<void> _setAlarmsAgain(ReminderScheduler scheduler) async {
    try {
      final records = _ref.read(recordsRepositoryProvider);
      await scheduler.resync(
        reminders: await records.watchPendingReminders().first.timeout(_stepLimit),
        tasks: await records.watchOpenTasks().first.timeout(_stepLimit),
      );
    } catch (_) {
      // The next start sets them again.
    }
  }
}

final accountSessionProvider = Provider<AccountSession>(AccountSession.new);

/// The account disappeared without a sign-out (see [LastOwner.lostKey]).
class AccountLost extends Notifier<bool> {
  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(LastOwner.lostKey) ?? false;

  Future<void> dismiss() async {
    await ref.read(sharedPreferencesProvider).remove(LastOwner.lostKey);
    state = false;
  }
}

final accountLostProvider = NotifierProvider<AccountLost, bool>(AccountLost.new);
