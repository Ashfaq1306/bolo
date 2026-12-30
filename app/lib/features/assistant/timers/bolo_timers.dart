import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/dhaka_time.dart';

/// Bolo's own countdown timers (v1.9.4).
///
/// Android has no way for an app to stop a running timer in the Clock app, so
/// "turn off the timer" could never work there. A timer Bolo runs itself can
/// be stopped and asked about. It needs exact alarms and notifications (the
/// same as reminders); without them [start] refuses and the Clock app is used.
class BoloTimers {
  BoloTimers(this._prefs, this._notices, {DateTime Function() clock = DateTime.now}) : _now = clock;

  final SharedPreferences _prefs;
  final TimerNotices _notices;
  final DateTime Function() _now;

  static const prefsKey = 'assistant.timers';
  static const clockAppKey = 'assistant.clockTimerUntil';
  static const max = 5;

  /// A finished timer rings this long unless it is stopped.
  static const ringFor = Duration(minutes: 2);

  /// Running and ringing timers, the next to finish first.
  List<RunningTimer> get running {
    final now = _now();
    final out = <RunningTimer>[];
    try {
      for (final j in jsonDecode(_prefs.getString(prefsKey) ?? '[]') as List) {
        final t = RunningTimer(j['slot'] as int, j['seconds'] as int, DateTime.fromMillisecondsSinceEpoch(j['end'] as int));
        if (t.end.add(ringFor).isAfter(now)) out.add(t);
      }
    } catch (_) {
      // Unreadable: treated as none.
    }
    return out..sort((a, b) => a.end.compareTo(b.end));
  }

  Future<void> _save(List<RunningTimer> all) => _prefs.setString(
      prefsKey, jsonEncode([for (final t in all) {'slot': t.slot, 'seconds': t.seconds, 'end': t.end.millisecondsSinceEpoch}]));

  /// False when Bolo can't promise that it rings; nothing was started then.
  Future<bool> start(int seconds, {required String title, required String body}) async {
    final all = running;
    final slot = [for (var i = 0; i < max; i++) i].where((i) => all.every((t) => t.slot != i)).firstOrNull;
    if (slot == null || !await _notices.canRing()) return false;
    final t = RunningTimer(slot, seconds, _now().add(Duration(seconds: seconds)));
    if (!await _notices.set(t, title: title, body: body)) return false;
    await _save([...all, t]);
    return true;
  }

  /// Stops the timers of [seconds] length, or all of them. Returns the ones
  /// that were stopped.
  Future<List<RunningTimer>> stop({int? seconds}) async {
    final all = running;
    final stopped = [for (final t in all) if (seconds == null || t.seconds == seconds) t];
    for (final t in stopped) {
      await _notices.clear(t);
    }
    if (stopped.isNotEmpty) await _save([for (final t in all) if (!stopped.contains(t)) t]);
    return stopped;
  }

  /// Remembers that a timer was handed to the Clock app, where Bolo can't stop it.
  Future<void> usedClockApp(int seconds) =>
      _prefs.setInt(clockAppKey, _now().add(Duration(seconds: seconds) + ringFor).millisecondsSinceEpoch);

  bool get inClockApp => (_prefs.getInt(clockAppKey) ?? 0) > _now().millisecondsSinceEpoch;
}

class RunningTimer {
  const RunningTimer(this.slot, this.seconds, this.end);
  final int slot;
  final int seconds;
  final DateTime end;

  Duration left(DateTime now) => end.isAfter(now) ? end.difference(now) : Duration.zero;
}

/// The part that needs Android.
abstract class TimerNotices {
  /// Whether a timer would ring, and on time.
  Future<bool> canRing();
  Future<bool> set(RunningTimer t, {required String title, required String body});
  Future<void> clear(RunningTimer t);
}

class LocalTimerNotices implements TimerNotices {
  final _plugin = FlutterLocalNotificationsPlugin();

  // Two notifications per timer: counting down, then ringing.
  static int _ringId(RunningTimer t) => 7300 + t.slot * 2;
  static int _countId(RunningTimer t) => 7301 + t.slot * 2;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> canRing() async {
    try {
      return await _android?.areNotificationsEnabled() == true && await _android?.canScheduleExactNotifications() == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> set(RunningTimer t, {required String title, required String body}) async {
    try {
      await _plugin.zonedSchedule(
        id: _ringId(t),
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(t.end, DhakaTime.location),
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'bolo_timer_ring',
            'Timer finished',
            channelDescription: "Rings when one of Bolo's timers is over",
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            // The phone's alarm sound, at the alarm volume, until it is stopped.
            sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
            audioAttributesUsage: AudioAttributesUsage.alarm,
            additionalFlags: Int32List.fromList(const [4]), // FLAG_INSISTENT
            timeoutAfter: BoloTimers.ringFor.inMilliseconds,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Timer not set: ${e.runtimeType}');
      return false;
    }
    try {
      await _plugin.show(
        id: _countId(t),
        title: title,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'bolo_timer',
            'Running timers',
            channelDescription: "Bolo's timers while they count down",
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            autoCancel: false,
            onlyAlertOnce: true,
            when: t.end.millisecondsSinceEpoch,
            usesChronometer: true,
            chronometerCountDown: true,
            timeoutAfter: t.seconds * 1000,
          ),
        ),
      );
    } catch (_) {
      // Only the countdown is missing; it will still ring.
    }
    return true;
  }

  @override
  Future<void> clear(RunningTimer t) async {
    await _plugin.cancel(id: _countId(t));
    await _plugin.cancel(id: _ringId(t));
  }
}
