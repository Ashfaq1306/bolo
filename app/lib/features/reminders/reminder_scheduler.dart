import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/dhaka_time.dart';
import '../../core/startup.dart';
import '../records/models.dart';

/// Schedules on-device notifications. They fire without internet because the
/// Android system (AlarmManager) delivers them, not a server.
abstract class ReminderScheduler {
  Future<void> init();
  /// Asks for the notification permission (Android 13+) and refreshes
  /// whether exact alarms are allowed. Does NOT open any settings page.
  Future<bool> requestPermissions();

  /// Whether Android lets Bolo ring reminders at the exact minute.
  Future<bool> exactAlarmsAllowed();

  /// Opens Android's "Alarms & reminders" page for Bolo (Android 12+).
  /// The UI explains why first; call [requestPermissions] after returning.
  Future<void> openExactAlarmSettings();
  /// True when Android accepted the alarm (and nothing was wrong with it).
  /// False means it won't ring: the caller must say so (v1.9.2).
  Future<bool> scheduleReminder(Reminder reminder);
  Future<bool> scheduleTask(TaskItem task);
  Future<void> scheduleDailySummary({required int hour, required String title, required String body});
  Future<void> cancel(int notificationId);

  /// Re-creates alarms from the database (new phone, reinstall, lost alarms).
  Future<void> resync({required List<Reminder> reminders, required List<TaskItem> tasks});
}

class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _exactAllowed = false;
  bool _ready = false;

  /// Shown instead of a notification's text when the user hides it
  /// (`HideNotificationText`); null shows the text.
  String? Function()? hiddenText;

  /// Fixed id so the daily summary is replaced, not duplicated.
  static const int dailySummaryId = 1;

  static const _channel = AndroidNotificationDetails(
    'bolo_reminders',
    'Reminders',
    channelDescription: 'Bolo reminders and deadlines',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _summaryChannel = AndroidNotificationDetails(
    'bolo_summary',
    'Daily summary',
    channelDescription: 'Your evening summary from Bolo',
    importance: Importance.defaultImportance,
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> init() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_bolo'),
      ),
    );
    _ready = true;
    _exactAllowed = await _android?.canScheduleExactNotifications() ?? false;
  }

  /// The launch doesn't wait for a plugin that is slow or fails, so it is
  /// started again here if needed. Never throws and never waits for long.
  Future<void> _startAgainIfNeeded() async {
    if (!_ready) await startStep('notifications', init, limit: notificationStartLimit);
  }

  @override
  Future<bool> requestPermissions() async {
    await _startAgainIfNeeded();
    final granted = await _android?.requestNotificationsPermission() ?? false;
    _exactAllowed = await _android?.canScheduleExactNotifications() ?? false;
    return granted;
  }

  @override
  Future<bool> exactAlarmsAllowed() async {
    _exactAllowed = await _android?.canScheduleExactNotifications() ?? false;
    return _exactAllowed;
  }

  @override
  Future<void> openExactAlarmSettings() async {
    await _android?.requestExactAlarmsPermission();
    _exactAllowed = await _android?.canScheduleExactNotifications() ?? false;
  }

  /// Exact if Android allows it; otherwise inexact (may be a few minutes late).
  AndroidScheduleMode get _mode => _exactAllowed
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  Future<bool> _schedule(int id, String title, String body, DateTime at,
      {DateTimeComponents? repeat, AndroidNotificationDetails channel = _channel}) async {
    final when = tz.TZDateTime.from(at, DhakaTime.location);
    if (repeat == null && !when.isAfter(DateTime.now())) return false;
    await _startAgainIfNeeded();
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: when,
        notificationDetails: NotificationDetails(android: channel),
        androidScheduleMode: _mode,
        title: title,
        body: hiddenText?.call() ?? body,
        matchDateTimeComponents: repeat,
      );
      // Accepted, but silent when the user has Bolo's notifications off.
      return await _android?.areNotificationsEnabled() ?? true;
    } catch (e) {
      // The kind of error only: its message can hold the reminder's title.
      debugPrint('Scheduling notification failed: ${e.runtimeType}');
      return false;
    }
  }

  @override
  Future<bool> scheduleReminder(Reminder r) => _schedule(
        r.notificationId,
        'বলো · Reminder',
        r.title,
        r.remindAt,
        repeat: switch (r.repeat) {
          ReminderRepeat.none => null,
          ReminderRepeat.daily => DateTimeComponents.time,
          ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
        },
      );

  @override
  Future<bool> scheduleTask(TaskItem t) async {
    if (t.remindAt == null) return true;
    return _schedule(t.notificationId, 'বলো · Deadline', t.title, t.remindAt!);
  }

  @override
  Future<void> scheduleDailySummary({required int hour, required String title, required String body}) async {
    await cancel(dailySummaryId);
    if (hour < 0) return;
    final now = DhakaTime.toDhaka(DateTime.now());
    var at = DhakaTime.at(now.year, now.month, now.day, hour);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _schedule(dailySummaryId, title, body, at,
        repeat: DateTimeComponents.time, channel: _summaryChannel);
  }

  @override
  Future<void> cancel(int notificationId) async {
    try {
      await _plugin.cancel(id: notificationId);
    } catch (e) {
      debugPrint('Cancel notification failed: $e');
    }
  }

  @override
  Future<void> resync({required List<Reminder> reminders, required List<TaskItem> tasks}) async {
    await _startAgainIfNeeded();
    // The user may have allowed exact alarms since last time: re-schedule
    // everything in the best mode available now.
    _exactAllowed = await _android?.canScheduleExactNotifications() ?? false;
    for (final r in reminders) {
      if (!r.done) await scheduleReminder(r);
    }
    for (final t in tasks) {
      if (!t.done) await scheduleTask(t);
    }
  }
}

/// Used in tests and on platforms without notifications.
class NoopReminderScheduler implements ReminderScheduler {
  final scheduled = <int>[];
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermissions() async => true;
  @override
  Future<bool> exactAlarmsAllowed() async => true;
  @override
  Future<void> openExactAlarmSettings() async {}
  @override
  Future<bool> scheduleReminder(Reminder r) async {
    scheduled.add(r.notificationId);
    return true;
  }

  @override
  Future<bool> scheduleTask(TaskItem t) async {
    scheduled.add(t.notificationId);
    return true;
  }

  @override
  Future<void> scheduleDailySummary({required int hour, required String title, required String body}) async {}
  @override
  Future<void> cancel(int notificationId) async => scheduled.remove(notificationId);
  @override
  Future<void> resync({required List<Reminder> reminders, required List<TaskItem> tasks}) async {}
}
