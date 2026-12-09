import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../core/widgets/bolo_card.dart';
import '../tools/run_tool.dart';
import '../tools/tool_catalog.dart';
import '../tools/tool_phrases.dart';
import '../tools/tool_phrases_v15.dart';
import '../tools/tool_providers.dart';
import '../tools/tool_types.dart';
import 'routines.dart';

/// Plan → Routines (v1.5): what each routine does, switch steps on or off,
/// pick the alarm time, timer length and brightness, or run one now.
class RoutinesScreen extends ConsumerStatefulWidget {
  const RoutinesScreen({super.key});

  @override
  ConsumerState<RoutinesScreen> createState() => _RoutinesScreenState();
}

class _RoutinesScreenState extends ConsumerState<RoutinesScreen> {
  bool _running = false;

  RoutineStore get _store => ref.read(routineStoreProvider);

  Future<void> _update(Routine r, int i, RoutineStep step) async {
    await _store.save(r.withStep(i, step));
    if (mounted) setState(() {});
  }

  Future<void> _run(String id, String lang) async {
    if (_running) return;
    setState(() => _running = true);
    try {
      final result = await ref.read(toolExecutorProvider).run(ToolCall(Tools.routine, {'name': id}, lang: lang), FlutterToolUi(context, ref));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message), duration: const Duration(seconds: 6)));
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final en = lang == 'en';
    String t(String bn, String e) => en ? e : bn;
    String n(int v) => en ? '$v' : toBanglaDigits('$v');
    final say = ToolPhrases(lang);
    final theme = Theme.of(context);

    String trigger(String id) => switch (id) {
          RoutineIds.night => t('বলুন: “ঘুমাতে যাচ্ছি”', 'Say: “I’m going to sleep”'),
          RoutineIds.morning => t('বলুন: “ঘুম থেকে উঠলাম” বা “সকালের রুটিন”', 'Say: “I just woke up” or “morning routine”'),
          RoutineIds.meeting => t('বলুন: “মিটিংয়ে আছি”, “ক্লাসে ঢুকছি”, “নামাজে যাচ্ছি”', 'Say: “I’m in a meeting”, “class e dhukchi”'),
          RoutineIds.focus => t('বলুন: “পড়তে বসছি” বা “ফোকাস মোড”', 'Say: “focus mode” or “I’m studying”'),
          _ => t('বলুন: “মিটিং শেষ” বা “ফোন আগের মতো করো”', 'Say: “meeting over” or “back to normal”'),
        };

    String stepTitle(RoutineStep s) => switch (s.kind) {
          StepKinds.ringer => t('রিংটোন', 'Ringer'),
          StepKinds.brightness => t('উজ্জ্বলতা', 'Brightness'),
          StepKinds.pauseMusic => t('গান/ভিডিও থামাও', 'Pause music/video'),
          StepKinds.torchOff => t('টর্চ বন্ধ', 'Torch off'),
          StepKinds.alarm => t('এলার্ম', 'Alarm'),
          StepKinds.timer => t('টাইমার', 'Timer'),
          _ => t('সকালের ব্রিফিং', 'Morning briefing'),
        };

    Widget? control(Routine r, int i, RoutineStep s) {
      switch (s.kind) {
        case StepKinds.ringer:
          return DropdownButton<String>(
            value: s.mode ?? 'normal',
            onChanged: s.on ? (v) => _update(r, i, s.copyWith(mode: v)) : null,
            items: [
              DropdownMenuItem(value: 'silent', child: Text(t('সাইলেন্ট', 'Silent'))),
              DropdownMenuItem(value: 'vibrate', child: Text(t('ভাইব্রেট', 'Vibrate'))),
              DropdownMenuItem(value: 'normal', child: Text(t('রিং', 'Ring'))),
            ],
          );
        case StepKinds.brightness:
          final v = s.value ?? 0;
          return DropdownButton<int>(
            value: const [0, 5, 10, 20, 30, 50, 70, 100].contains(v) ? v : 0,
            onChanged: s.on ? (x) => _update(r, i, s.copyWith(value: x)) : null,
            items: [
              for (final p in const [0, 5, 10, 20, 30, 50, 70, 100])
                DropdownMenuItem(value: p, child: Text(p == 0 ? t('অটো', 'Auto') : '${n(p)}%')),
            ],
          );
        case StepKinds.alarm:
          final m = s.value ?? 390;
          return TextButton(
            onPressed: () async {
              final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
              if (picked != null) await _update(r, i, s.copyWith(value: picked.hour * 60 + picked.minute, on: true));
            },
            child: Text(DhakaTime.formatTime(DhakaTime.at(2000, 1, 1, m ~/ 60, m % 60), lang)),
          );
        case StepKinds.timer:
          final v = s.value ?? 25;
          const choices = [5, 10, 15, 25, 30, 45, 60, 90, 120];
          return DropdownButton<int>(
            value: choices.contains(v) ? v : 25,
            onChanged: s.on ? (x) => _update(r, i, s.copyWith(value: x)) : null,
            items: [for (final c in choices) DropdownMenuItem(value: c, child: Text(t('${n(c)} মিনিট', '$c min')))],
          );
      }
      return null;
    }

    return Scaffold(
      appBar: AppBar(title: Text(t('রুটিন', 'Routines'))),
      body: ListView(key: const ValueKey('routinesList'), padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxxl), children: [
        Text(
          t('একটা কথা বললেই কয়েকটা কাজ একসাথে। কোন ধাপ চলবে তা আপনি ঠিক করুন। এলার্ম আর টাইমার ঘড়ি অ্যাপে বসে; সাইলেন্টের জন্য “বিরক্ত করবেন না” আর উজ্জ্বলতার জন্য “ফোনের অনুমতি” লাগে।',
              'Say a few words and several things happen at once. Choose which steps run. Alarms and timers go to the Clock app; silent needs “Do Not Disturb” access and brightness needs Phone access.'),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        for (final id in RoutineIds.all) ...[
          Builder(builder: (context) {
            final r = _store.load(id);
            return BoloCard(
              key: ValueKey('routine_$id'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(say.routineName(id), style: theme.textTheme.titleMedium)),
                  FilledButton.tonalIcon(
                    key: ValueKey('runRoutine_$id'),
                    onPressed: _running ? null : () => _run(id, lang),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(t('চালাও', 'Run')),
                  ),
                ]),
                Text(trigger(id), style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                for (var i = 0; i < r.steps.length; i++)
                  Row(children: [
                    Switch(
                      key: ValueKey('step_${id}_${r.steps[i].kind}'),
                      value: r.steps[i].on,
                      onChanged: (v) => _update(r, i, r.steps[i].copyWith(on: v)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(stepTitle(r.steps[i]))),
                    ?control(r, i, r.steps[i]),
                  ]),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () async {
                      await _store.reset(id);
                      if (mounted) setState(() {});
                    },
                    child: Text(t('শুরুর মতো করো', 'Reset')),
                  ),
                ),
              ]),
            );
          }),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }
}
