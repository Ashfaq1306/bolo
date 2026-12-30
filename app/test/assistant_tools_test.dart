import 'dart:convert';
import 'dart:io';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 2026-11-30 10:00 in Dhaka.
final _now = DateTime.utc(2026, 11, 30, 4, 0);

class FakeUi implements ToolUi {
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async => false;

  // Plan v2 note tools (not used by these tests).
  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<bool> openNotes() async => false;

  FakeUi({this.contact, this.confirmAnswer = true, this.emailEdit});
  ContactChoice? contact;
  bool confirmAnswer;
  EmailDraft Function(EmailDraft)? emailEdit;
  final asked = <String>[];
  final picks = <String>[];
  EmailDraft? shownDraft;

  @override
  Future<bool> confirm(String question, {required String lang}) async {
    asked.add(question);
    return confirmAnswer;
  }

  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async {
    picks.add('$person/${kind.name}${choose ? '/choose' : ''}');
    return contact;
  }

  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async {
    shownDraft = draft;
    return emailEdit == null ? null : emailEdit!(draft);
  }

  @override
  Future<CallResult> placeCall(String person) async => CallResult.called;
}

/// Checks each case and prints the misses; returns the share that passed.
double scoreDataset(String name, List<Map<String, dynamic>> cases) {
  final failures = <String>[];
  for (final c in cases) {
    final text = c['text'] as String;
    final expected = c['expect'] as String;
    // The whole offline path, as in CaptureController.submit: the prepared
    // transcript, the router, then the record parser (both also on the
    // English reading of Bangla-script English), then (when that says
    // "unknown") the fallback that searches questions and answers "didn't
    // understand".
    final prepared = prepareTranscript(text);
    final english = prepared.englishReading;
    String recordIntent() {
      final i = parseOnDevice(prepared.text, _now)['intent'] as String;
      return i == 'unknown' && english != null ? parseOnDevice(english, _now)['intent'] as String : i;
    }

    var call = routeCommand(prepared.text, _now) ?? (english == null ? null : routeCommand(english, _now));
    if (call == null && recordIntent() == 'unknown') call = unknownFallback(prepared.text);
    String? problem;
    if (expected.startsWith('tool:')) {
      final id = expected.substring(5);
      if (call == null) {
        problem = 'no tool (record parser: ${recordIntent()})';
      } else if (call.id != id && !(id == Tools.webSearch && call.id == Tools.lookup)) {
        // (A lookup counts as the expected search: it tries Wikipedia first
        // and, when nothing clearly matches, offers the same web search.)
        problem = 'got ${call.id}';
      } else {
        // For a lookup standing in for a search, the search text is what
        // the user said (the transcript).
        final found = call;
        final asSearch = found.id != id;
        Object? arg(String key) => asSearch && key == 'query' ? found.transcript : found.args[key];
        for (final e in ((c['args'] as Map?) ?? const {}).entries) {
          if (asSearch && e.key == 'implicit') continue;
          final got = arg(e.key);
          final want = e.value;
          final same = want == null
              ? got == null
              : (want is String && got is String ? got.toLowerCase() == want.toLowerCase() : got == want);
          if (!same) problem = '${e.key}: got $got, want $want';
        }
        for (final e in ((c['contains'] as Map?) ?? const {}).entries) {
          final got = '${arg(e.key) ?? ''}'.toLowerCase();
          if (!got.contains('${e.value}'.toLowerCase())) problem = '${e.key}: "$got" lacks "${e.value}"';
        }
      }
    } else if (expected == 'no_record') {
      // Nothing may be recorded: a reply/search from the router, or "unknown".
      if (call == null && recordIntent() != 'unknown') problem = 'record parser: ${recordIntent()}';
    } else if (call != null) {
      problem = 'router took it as ${call.id}';
    } else {
      final intent = recordIntent();
      final want = expected == 'none' ? 'unknown' : expected.substring(7);
      if (intent != want) {
        problem = 'record parser: $intent';
      } else {
        // Debt sets also check the amount (taka) and the person.
        final parsed = () {
          final p = parseOnDevice(prepared.text, _now);
          return p['intent'] == 'unknown' && english != null ? parseOnDevice(english, _now) : p;
        }();
        final wantAmount = c['amount'] as num?;
        final gotAmount = parsed['amount'] as num?;
        if (wantAmount != null && gotAmount != wantAmount) problem = 'amount: got $gotAmount, want $wantAmount';
        final wantPerson = (c['person'] as String?)?.toLowerCase();
        final gotPerson = (parsed['person'] as String?)?.toLowerCase() ?? '';
        if (wantPerson != null && !gotPerson.contains(wantPerson)) problem = 'person: got "$gotPerson", want "$wantPerson"';
      }
    }
    if (problem != null) failures.add('  "$text" -> $problem');
  }
  final passed = cases.length - failures.length;
  // ignore: avoid_print
  print('$name: $passed / ${cases.length} correct (${(passed * 100 / cases.length).toStringAsFixed(1)}%)\n${failures.join('\n')}');
  return passed / cases.length;
}

/// First measured score of the current held-out set (regression guard, not
/// a target). Set 2 was written on 2026-12-01 after set 1 was folded into the
/// tuning set; see PROGRESS.md.
const heldOutFloor = 0.80; // set 2: 32 / 40 on 2026-12-01 (set 1 was 34 / 40 on 2026-11-30)

/// Held-out set 3 (2026-12-01): first measured score; set after the one
/// scoring run (PROGRESS.md). Not a target.
/// Held-out set 4 (debts): first measured score, set after the one run.
const heldOut4Floor = 1.0; // 54 / 54 on 2026-12-01 (bn 18/18, en 18/18, banglish 18/18); written by the rule author: an upper bound

/// The debt development set may be tuned on; this guards against regressions.
const debtDevFloor = 1.0; // 45 / 45 (tuned on)

const heldOut5Floor = 1.0; // 45 / 45 on 2026-12-01 (bn 15/15, en 15/15, banglish 15/15); same author as the rules: an upper bound
const heldOut6Floor = 1.0; // 36 / 36 on 2026-12-02 (bn 12/12, en 12/12, banglish 12/12); same author as the rules: an upper bound
const heldOut7Floor = 0.97; // 35 / 36 on 2026-12-02 (bn 12/12, en 11/12, banglish 12/12); miss: "Borrowed 5000 taka from Kamal" -> add_ledger (debt rules ask who owes whom; safe side). Same author: an upper bound
const heldOut8Floor = 1.0; // 36 / 36 on 2026-12-02 (bn 12/12, en 12/12, banglish 12/12); same author as the rules: an upper bound
const heldOut9Floor = 1.0; // 60 / 60 on 2026-12-04 (bn 20/20, en 20/20, banglish 20/20; negatives 12/12); same author as the rules: an upper bound
const heldOut10Floor = 0.98; // 65 / 66 on 2026-12-06 (bn 21/22, en 22/22, banglish 22/22; negatives 12/12); miss: "এখানে লেখো আমি পাঁচ মিনিটে আসছি" typed "5 মিনিটে" (the number reader ran first; capture now types the user's own words). Same author as the rules: an upper bound
const heldOut3Floor = 0.84; // 44 / 52 on 2026-12-01 (bn 16/18, en 13/16, banglish 15/18)

void main() {
  setUpAll(DhakaTime.ensureInitialized);

  group('command dataset (Bangla / Banglish / English)', () {
    List<Map<String, dynamic>> load(String file) =>
        ((jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>)['cases'] as List).cast<Map<String, dynamic>>();
    final cases = load('test/fixtures/assistant_commands.json');

    test('has at least 200 commands in all three styles', () {
      expect(cases.length, greaterThanOrEqualTo(200));
      final bangla = cases.where((c) => RegExp(r'[ঀ-৿]').hasMatch(c['text'] as String)).length;
      expect(bangla, greaterThanOrEqualTo(40));
    });

    test('tuning set: router + record parser (failures are printed)', () {
      expect(scoreDataset('Tuning set', cases), greaterThanOrEqualTo(0.95));
    });

    test('held-out set 4 (debts), per style and group: frozen, never tuned', () {
      final all = load('test/fixtures/assistant_commands_heldout4.json');
      final total = scoreDataset('Held-out set 4 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 4 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      for (final group in {for (final c in all) c['group'] as String}) {
        scoreDataset('Held-out set 4 <$group>', all.where((c) => c['group'] == group).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut4Floor));
    });

    test('debt development set (the parser is tuned on these)', () {
      final all = load('test/fixtures/debt_dev.json');
      final total = scoreDataset('Debt dev set (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Debt dev set [$style]', all.where((c) => c['lang'] == style).toList());
      }
      expect(total, greaterThanOrEqualTo(debtDevFloor));
    });

    test('held-out set 3, per style: written before it was run, never tuned', () {
      final all = load('test/fixtures/assistant_commands_heldout3.json');
      final total = scoreDataset('Held-out set 3 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 3 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      // Regression guard at the first measured score (PROGRESS.md), not a target.
      expect(total, greaterThanOrEqualTo(heldOut3Floor));
    });

    test('held-out set 5 (assistant features), per style: written before the features, scored once', () {
      final all = load('test/fixtures/assistant_commands_heldout5.json');
      final total = scoreDataset('Held-out set 5 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 5 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut5Floor));
    });

    test('held-out set 6 (Plan v2: plan the day, notes), per style and group: written before tuning, scored once', () {
      final all = load('test/fixtures/assistant_commands_heldout6.json');
      final total = scoreDataset('Held-out set 6 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 6 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      for (final group in {for (final c in all) c['group'] as String}) {
        scoreDataset('Held-out set 6 <$group>', all.where((c) => c['group'] == group).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut6Floor));
    });

    test('held-out set 7 (Finance v2: income, part-payments), per style and group: written before tuning, scored once', () {
      final all = load('test/fixtures/assistant_commands_heldout7.json');
      final total = scoreDataset('Held-out set 7 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 7 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      for (final group in {for (final c in all) c['group'] as String}) {
        scoreDataset('Held-out set 7 <$group>', all.where((c) => c['group'] == group).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut7Floor));
    });

    test('held-out set 9 (phone access and control), per style and group: written before tuning, scored once', () {
      final all = load('test/fixtures/assistant_commands_heldout9.json');
      final total = scoreDataset('Held-out set 9 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 9 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      for (final group in {for (final c in all) c['group'] as String}) {
        scoreDataset('Held-out set 9 <$group>', all.where((c) => c['group'] == group).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut9Floor));
    });

    test('held-out set 10 (v1.5: insights, conversions, routines, several actions, find phone, typing, backup), per style and group: written before the tools, scored once', () {
      final all = load('test/fixtures/assistant_commands_heldout10.json');
      final total = scoreDataset('Held-out set 10 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 10 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      for (final group in {for (final c in all) c['group'] as String}) {
        scoreDataset('Held-out set 10 <$group>', all.where((c) => c['group'] == group).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut10Floor));
    });

    test('held-out set 8 (budgets, savings goals), per style and group: written before tuning, scored once', () {
      final all = load('test/fixtures/assistant_commands_heldout8.json');
      final total = scoreDataset('Held-out set 8 (all)', all);
      for (final style in const ['bn', 'en', 'banglish']) {
        scoreDataset('Held-out set 8 [$style]', all.where((c) => c['lang'] == style).toList());
      }
      for (final group in {for (final c in all) c['group'] as String}) {
        scoreDataset('Held-out set 8 <$group>', all.where((c) => c['group'] == group).toList());
      }
      expect(total, greaterThanOrEqualTo(heldOut8Floor));
    });

    test('held-out set: phrasing the router was not tuned on', () {
      // Regression guard at the first measured score; see PROGRESS.md.
      expect(scoreDataset('Held-out set', load('test/fixtures/assistant_commands_heldout.json')), greaterThanOrEqualTo(heldOutFloor));
    });
  });

  group('tool registry (typed, validated tool calls)', () {
    test('rejects unknown tools, unknown arguments, wrong types and bad values', () {
      expect(() => toolRegistry.validate(const ToolCall('format_phone', {})), throwsA(isA<ToolValidationError>()));
      expect(() => toolRegistry.validate(const ToolCall(Tools.flashlight, {'on': 'yes'})), throwsA(isA<ToolValidationError>()));
      expect(() => toolRegistry.validate(const ToolCall(Tools.flashlight, {'on': true, 'brightness': 3})), throwsA(isA<ToolValidationError>()));
      expect(() => toolRegistry.validate(const ToolCall(Tools.volume, {'action': 'explode'})), throwsA(isA<ToolValidationError>()));
      expect(() => toolRegistry.validate(const ToolCall(Tools.setAlarm, {'hour': 25, 'minute': 0})), throwsA(isA<ToolValidationError>()));
      expect(() => toolRegistry.validate(const ToolCall(Tools.sendMessage, {'channel': 'telegram'})), throwsA(isA<ToolValidationError>()));
    });

    test('never executes sensitive requests', () {
      expect(() => toolRegistry.validate(const ToolCall(Tools.sensitiveRequest, {})), throwsA(isA<ToolValidationError>()));
    });

    test('reports the first missing detail for the conversation to ask', () {
      final c = toolRegistry.validate(const ToolCall(Tools.sendMessage, {'person': 'ammu'}));
      expect(toolRegistry.missingArg(c), 'text');
      expect(toolRegistry.missingArg(c.withArg('text', 'hi')), 'channel');
      expect(toolRegistry.missingArg(c.withArg('text', 'hi').withArg('channel', 'sms')), isNull);
    });

    test('communication tools need unlock and confirmation; device tools do not', () {
      for (final id in [Tools.call, Tools.sendMessage, Tools.sendEmail]) {
        expect(toolRegistry[id]!.risk, RiskLevel.communication);
        expect(toolRegistry[id]!.confirm, ConfirmPolicy.always);
        expect(toolRegistry[id]!.needsUnlock, isTrue);
      }
      expect(toolRegistry[Tools.flashlight]!.needsUnlock, isFalse);
    });
  });

  group('conversation slot filling', () {
    test('the message flow from the brief', () {
      final call = routeCommand('আম্মুকে একটা মেসেজ দাও', _now)!;
      expect(call.id, Tools.sendMessage);
      expect(call.lang, 'bn');
      final withText = fillSlot(call, 'text', 'আমি বাসায় আসছি', _now);
      expect(withText.str('text'), 'আমি বাসায় আসছি');
      final withChannel = fillSlot(withText, 'channel', 'WhatsApp-এ', _now);
      expect(withChannel.str('channel'), 'whatsapp');
      expect(fillSlot(withText, 'channel', 'এসএমএস', _now).str('channel'), 'sms');
    });

    test('alarm and timer answers are parsed; nonsense leaves the slot empty', () {
      final alarm = routeCommand('alarm set koro', _now)!;
      expect(fillSlot(alarm, 'hour', 'sokal 7 tay', _now).integer('hour'), 7);
      final timer = routeCommand('timer chalu koro', _now)!;
      expect(fillSlot(timer, 'seconds', '১০ মিনিট', _now).integer('seconds'), 600);
      expect(fillSlot(timer, 'seconds', 'kichu na', _now).integer('seconds'), isNull);
    });

    test('English commands get English replies, Banglish and Bangla get Bangla', () {
      expect(routeCommand('turn on the flashlight', _now)!.lang, 'en');
      expect(routeCommand('torch jalao', _now)!.lang, 'bn');
      expect(routeCommand('টর্চ জ্বালাও', _now)!.lang, 'bn');
    });

    test('after midnight, "kal sokal" means the morning that is coming', () {
      final lateNight = DateTime.utc(2026, 11, 30, 19, 27); // 01:27 Dhaka on 1 Dec
      final alarm = routeCommand('kal sokal 7 tay alarm dao', lateNight)!;
      expect(alarm.id, Tools.setAlarm);
      expect([alarm.args['hour'], alarm.args['minute']], [7, 0]);
      expect(parseOnDevice('kal 10 tay meeting mone koriye dio', lateNight)['date'], '2026-12-01');
      // In the daytime "kal" is still tomorrow, and money spent "kal" is yesterday.
      expect(parseOnDevice('kal 10 tay meeting mone koriye dio', _now)['date'], '2026-12-01');
      expect(parseOnDevice('kal 200 taka khoroch holo', lateNight)['date'], '2026-11-30');
    });

    test('unknown input: questions are searched, chit-chat is not an empty record card', () {
      // "X ki" is tried on Wikipedia first, which offers the same search.
      expect(unknownFallback('bangladesher rajdhani ki')?.id, Tools.lookup);
      expect(unknownFallback('ঢাকার জনসংখ্যা কত')?.id, Tools.webSearch);
      expect(unknownFallback('is it going to rain')?.id, Tools.webSearch);
      final huh = unknownFallback('office er presentation');
      expect(huh?.id, Tools.chat);
      expect(huh?.args['kind'], 'unclear');
      // Amounts or dates might be a record the parser missed: keep the card.
      expect(unknownFallback('lunch 350'), isNull);
      expect(unknownFallback('kal office'), isNull);
    });

    test('small talk only matches short, whole utterances', () {
      expect(smallTalkKind('hello'), 'greeting');
      expect(smallTalkKind('Hello Bolo!'), 'greeting');
      expect(smallTalkKind('আসসালামু আলাইকুম'), 'salam');
      expect(smallTalkKind('hello rahim ke call dao'), isNull);
      expect(smallTalkKind('thanks rahim ke 500 taka dilam'), isNull);
      expect(routeCommand('hello rahim ke call dao', _now)?.id, Tools.call);
    });
  });

  group('executor (what really happened)', () {
    late ContactAliasStore aliases;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      aliases = ContactAliasStore(await SharedPreferences.getInstance());
    });

    ToolExecutor executor(FakeToolBridge b) => ToolExecutor(bridge: b, aliases: aliases, unlockCheck: () async => true, clock: () => _now);

    test('flashlight is reported done only after Android confirms the state', () async {
      final b = FakeToolBridge({
        'torch': (_) => {'status': 'done'},
        'torchState': (_) => {'available': true, 'on': true},
      });
      final r = await executor(b).run(const ToolCall(Tools.flashlight, {'on': true}), FakeUi());
      expect(r.status, ToolStatus.done);
      expect(r.verified, isTrue);
      expect(b.calls, ['torch:on=true', 'torchState']);

      final stuck = FakeToolBridge({
        'torch': (_) => {'status': 'done'},
        'torchState': (_) => {'available': true, 'on': false},
      });
      final r2 = await executor(stuck).run(const ToolCall(Tools.flashlight, {'on': true}), FakeUi());
      expect(r2.status, ToolStatus.failed);
    });

    test('small talk is answered by Bolo itself; "didn\'t understand" counts as a failure', () async {
      final b = FakeToolBridge();
      final hi = await executor(b).run(const ToolCall(Tools.chat, {'kind': 'greeting'}, lang: 'bn'), FakeUi());
      expect(hi.status, ToolStatus.done);
      expect(hi.message, contains('বলো'));
      final huh = await executor(b).run(const ToolCall(Tools.chat, {'kind': 'unclear'}, lang: 'en'), FakeUi());
      expect(huh.status, ToolStatus.failed);
      expect(b.calls, isEmpty); // nothing on the phone changes
    });

    test('"alarm bondho koro" opens the alarm list (apps cannot delete alarms)', () async {
      final b = FakeToolBridge({'showAlarms': (_) => 'opened'});
      final r = await executor(b).run(const ToolCall(Tools.showAlarms, {'reason': 'off'}, lang: 'bn'), FakeUi());
      expect(r.status, ToolStatus.handedOff);
      expect(b.calls, ['showAlarms']);
      final none = await executor(FakeToolBridge({'showAlarms': (_) => 'no_app'}))
          .run(const ToolCall(Tools.showAlarms, {'reason': 'show'}), FakeUi());
      expect(none.status, ToolStatus.unsupported);
    });

    test('apps said in Bangla are looked up by their English names', () async {
      final b = FakeToolBridge({'openApp': (a) => a['name'] == 'youtube' ? 'YouTube' : null});
      final r = await executor(b).run(const ToolCall(Tools.openApp, {'name': 'ইউটিউব'}, lang: 'bn'), FakeUi());
      expect(b.calls, ['openApp:name=youtube']);
      expect(r.status, ToolStatus.handedOff);
      expect(r.message, contains('YouTube'));
      // Unknown names go through unchanged.
      final b2 = FakeToolBridge();
      await executor(b2).run(const ToolCall(Tools.openApp, {'name': 'Bolo Notes'}), FakeUi());
      expect(b2.calls, ['openApp:name=Bolo Notes']);
    });

    test('volume speaks the level Android reports afterwards', () async {
      final b = FakeToolBridge({'volume': (_) => {'status': 'done', 'percent': 60}});
      final r = await executor(b).run(const ToolCall(Tools.volume, {'action': 'up'}, lang: 'bn'), FakeUi());
      expect(r.message, contains('৬০'));
      expect(r.verified, isTrue);
    });

    test('silent without Do Not Disturb access opens that setting and says so', () async {
      final b = FakeToolBridge({'ringerMode': (_) => {'status': 'needs_access'}});
      final r = await executor(b).run(const ToolCall(Tools.ringerMode, {'mode': 'silent'}), FakeUi());
      expect(r.status, ToolStatus.needsUser);
      expect(b.calls, contains('openSettings:target=dnd_access'));
    });

    test('WhatsApp message: confirmed, prepared with the international number, Send pressed only after that (v1.9.4)', () async {
      final b = FakeToolBridge({'whatsappInstalled': (_) => true, 'composeWhatsapp': (_) => 'opened'});
      final ui = FakeUi(contact: const ContactChoice(name: 'Ammu', phone: '01712-345678'));
      final call = const ToolCall(Tools.sendMessage, {'person': 'আম্মু', 'text': 'আমি বাসায় আসছি', 'channel': 'whatsapp'});
      final r = await executor(b).run(call, ui);
      expect(ui.asked.single, contains('আমি বাসায় আসছি'));
      expect(ui.asked.single, contains('WhatsApp'));
      expect(b.calls.where((c) => c.startsWith('compose')), ['composeWhatsapp:number=8801712345678,body=আমি বাসায় আসছি']);
      expect(r.status, ToolStatus.handedOff); // the user taps Send in WhatsApp
    });

    test('saying no sends nothing', () async {
      final b = FakeToolBridge({'whatsappInstalled': (_) => true, 'composeWhatsapp': (_) => 'opened'});
      final ui = FakeUi(contact: const ContactChoice(name: 'Ammu', phone: '01712345678'), confirmAnswer: false);
      final r = await executor(b).run(const ToolCall(Tools.sendMessage, {'person': 'ammu', 'text': 'hi', 'channel': 'whatsapp'}), ui);
      expect(r.status, ToolStatus.cancelled);
      expect(b.calls.where((c) => c.startsWith('compose')), isEmpty);
    });

    test('no WhatsApp on the phone: SMS, and the confirmation says so', () async {
      final b = FakeToolBridge({'whatsappInstalled': (_) => false, 'composeSms': (_) => 'opened'});
      final ex = executor(b);
      final filled = await ex.autofill(const ToolCall(Tools.sendMessage, {'person': 'ammu', 'text': 'hi'}));
      expect(filled.str('channel'), 'sms');
      final ui = FakeUi(contact: const ContactChoice(name: 'Ammu', phone: '01712345678'));
      await ex.run(const ToolCall(Tools.sendMessage, {'person': 'ammu', 'text': 'hi', 'channel': 'whatsapp'}), ui);
      expect(ui.asked.single, contains('WhatsApp নেই'));
      expect(b.calls.where((c) => c.startsWith('compose')).single, startsWith('composeSms:number=01712345678'));
    });

    test('the same call twice within seconds runs once', () async {
      final b = FakeToolBridge({'setTimer': (_) => 'handed_off'});
      final ex = executor(b);
      const call = ToolCall(Tools.setTimer, {'seconds': 300});
      expect((await ex.run(call, FakeUi())).status, ToolStatus.handedOff);
      expect((await ex.run(call, FakeUi())).status, ToolStatus.cancelled);
      expect(b.calls.where((c) => c.startsWith('setTimer')).length, 1);
    });

    test('email: drafted, reviewed by the user, opened in the email app', () async {
      final b = FakeToolBridge({'composeEmail': (_) => 'opened'});
      final ui = FakeUi(
        contact: const ContactChoice(name: 'Dr. Karim', email: 'karim@uni.edu'),
        emailEdit: (d) => d.copyWith(subject: 'Makeup quiz request'),
      );
      final r = await executor(b).run(
        const ToolCall(Tools.sendEmail, {'recipient': 'professor', 'about': 'requesting a makeup quiz because I was sick yesterday'}, lang: 'en'),
        ui,
      );
      expect(ui.shownDraft!.body, contains('I am writing to request a makeup quiz because I was sick yesterday.'));
      expect(ui.shownDraft!.to, 'karim@uni.edu');
      expect(b.calls.single, contains('subject=Makeup quiz request'));
      expect(r.status, ToolStatus.handedOff);
    });

    test('sensitive requests are refused without touching the phone', () async {
      final b = FakeToolBridge();
      final r = await executor(b).run(const ToolCall(Tools.sensitiveRequest, {}), FakeUi());
      expect(r.status, ToolStatus.unsupported);
      expect(b.calls, isEmpty);
    });

    test('remember a contact for a word, then find it by a synonym', () async {
      final ui = FakeUi(contact: const ContactChoice(name: 'Amma', phone: '01700000000'));
      final r = await executor(FakeToolBridge()).run(const ToolCall(Tools.rememberContact, {'alias': 'mom'}), ui);
      expect(r.status, ToolStatus.done);
      expect(ui.picks.single, 'mom/phone/choose');
      expect(aliases.find('Mom')?.phone, '01700000000');
      expect(aliases.find('ammu')?.name, 'Amma'); // family synonym
      await aliases.forget('mom');
      expect(aliases.find('mom'), isNull);
    });

    test('calculator', () async {
      final r = await executor(FakeToolBridge()).run(const ToolCall(Tools.calculate, {'expression': '15%200'}, lang: 'en'), FakeUi());
      expect(r.message, endsWith('= 30'));
      expect(evaluateExpression('10/0'), isNull);
    });
  });

  test('WhatsApp numbers', () {
    expect(whatsappDigits('01712345678'), '8801712345678');
    expect(whatsappDigits('+880 1712-345678'), '8801712345678');
    expect(whatsappDigits('00447911123456'), '447911123456');
  });

  test('Bangla email draft', () {
    final d = composeEmailDraft(about: 'আজকে ক্লাস করতে পারব না', recipient: 'স্যার', lang: 'bn');
    expect(d.body, startsWith('সম্মানিত স্যার'));
    expect(d.body, contains('আজকে ক্লাস করতে পারব না।'));
    expect(d.subject, 'আজকে ক্লাস করতে পারব না');
  });
}
