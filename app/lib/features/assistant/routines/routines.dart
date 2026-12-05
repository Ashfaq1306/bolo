import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Routines (v1.5, Plan → Routines): several phone settings at once, said in
/// a few words ("ঘুমাতে যাচ্ছি", "class e dhukchi", "meeting sesh").
///
/// Each step is something Bolo can already do alone (ringer, brightness,
/// pause music, torch off, an alarm or timer in the Clock app, the
/// briefing). The user turns steps on or off and sets the alarm time, timer
/// length and brightness. Stored on this phone only (they are settings, not
/// records), under [RoutineStore.prefsKey].
abstract final class RoutineIds {
  static const night = 'night';
  static const morning = 'morning';
  static const meeting = 'meeting';
  static const focus = 'focus';
  static const normal = 'normal';
  static const all = [night, morning, meeting, focus, normal];
}

/// What a step does.
abstract final class StepKinds {
  /// [RoutineStep.mode]: silent | vibrate | normal.
  static const ringer = 'ringer';

  /// [RoutineStep.value]: percent 1–100, or 0 for automatic.
  static const brightness = 'brightness';
  static const pauseMusic = 'pause_music';
  static const torchOff = 'torch_off';

  /// [RoutineStep.value]: minutes after midnight (the next time it comes).
  static const alarm = 'alarm';

  /// [RoutineStep.value]: minutes.
  static const timer = 'timer';
  static const briefing = 'briefing';
  static const all = [ringer, brightness, pauseMusic, torchOff, alarm, timer, briefing];
}

class RoutineStep {
  const RoutineStep(this.kind, {this.on = true, this.mode, this.value});
  final String kind;
  final bool on;
  final String? mode;
  final int? value;

  RoutineStep copyWith({bool? on, String? mode, int? value}) => RoutineStep(kind, on: on ?? this.on, mode: mode ?? this.mode, value: value ?? this.value);

  Map<String, Object?> toJson() => {'kind': kind, 'on': on, if (mode != null) 'mode': mode, if (value != null) 'value': value};

  /// Null for anything unknown or out of range (a stored value is never trusted blindly).
  static RoutineStep? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = j['kind'];
    if (kind is! String || !StepKinds.all.contains(kind)) return null;
    final mode = j['mode'] is String ? j['mode'] as String : null;
    final value = j['value'] is int ? j['value'] as int : null;
    if (kind == StepKinds.ringer && !const {'silent', 'vibrate', 'normal'}.contains(mode)) return null;
    if (kind == StepKinds.brightness && (value == null || value < 0 || value > 100)) return null;
    if (kind == StepKinds.alarm && (value == null || value < 0 || value >= 24 * 60)) return null;
    if (kind == StepKinds.timer && (value == null || value < 1 || value > 24 * 60)) return null;
    return RoutineStep(kind, on: j['on'] != false, mode: mode, value: value);
  }
}

class Routine {
  const Routine(this.id, this.steps);
  final String id;
  final List<RoutineStep> steps;

  List<RoutineStep> get active => steps.where((s) => s.on).toList();

  Routine withStep(int index, RoutineStep step) => Routine(id, [...steps]..[index] = step);
}

/// The routines a new user starts with. An alarm is never set by default:
/// its step is there, switched off, until the user picks a time.
Routine defaultRoutine(String id) => switch (id) {
      RoutineIds.night => const Routine(RoutineIds.night, [
          RoutineStep(StepKinds.ringer, mode: 'silent'),
          RoutineStep(StepKinds.brightness, value: 5),
          RoutineStep(StepKinds.pauseMusic),
          RoutineStep(StepKinds.torchOff),
          RoutineStep(StepKinds.alarm, on: false, value: 6 * 60 + 30),
        ]),
      RoutineIds.morning => const Routine(RoutineIds.morning, [
          RoutineStep(StepKinds.ringer, mode: 'normal'),
          RoutineStep(StepKinds.brightness, value: 0),
          RoutineStep(StepKinds.briefing),
        ]),
      RoutineIds.meeting => const Routine(RoutineIds.meeting, [
          RoutineStep(StepKinds.ringer, mode: 'vibrate'),
          RoutineStep(StepKinds.pauseMusic),
          RoutineStep(StepKinds.timer, on: false, value: 60),
        ]),
      RoutineIds.focus => const Routine(RoutineIds.focus, [
          RoutineStep(StepKinds.ringer, mode: 'silent'),
          RoutineStep(StepKinds.pauseMusic),
          RoutineStep(StepKinds.timer, value: 25),
        ]),
      _ => const Routine(RoutineIds.normal, [
          RoutineStep(StepKinds.ringer, mode: 'normal'),
          RoutineStep(StepKinds.brightness, value: 0),
        ]),
    };

class RoutineStore {
  RoutineStore(this._prefs);
  final SharedPreferences _prefs;
  static const prefsKey = 'routines.v1';

  Map<String, Object?> _all() {
    try {
      final raw = _prefs.getString(prefsKey);
      final j = raw == null ? null : jsonDecode(raw);
      return j is Map<String, Object?> ? j : {};
    } catch (_) {
      return {};
    }
  }

  /// The user's version of [id], or the default. Steps the user's copy
  /// lacks (added in a later version) come from the default.
  Routine load(String id) {
    final base = defaultRoutine(id);
    final saved = _all()[id];
    if (saved is! List) return base;
    final steps = [for (final s in saved) ?RoutineStep.fromJson(s)];
    final kinds = steps.map((s) => s.kind).toSet();
    if (steps.isEmpty) return base;
    return Routine(id, [...steps, ...base.steps.where((s) => !kinds.contains(s.kind))]);
  }

  Future<void> save(Routine r) async {
    final all = _all()..[r.id] = [for (final s in r.steps) s.toJson()];
    await _prefs.setString(prefsKey, jsonEncode(all));
  }

  Future<void> reset(String id) async {
    final all = _all()..remove(id);
    await _prefs.setString(prefsKey, jsonEncode(all));
  }
}
