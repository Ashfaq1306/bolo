import 'dart:async';
import 'dart:math';

import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../../../core/money.dart';
import '../memory/contact_aliases.dart';
import '../online/online_answers.dart';
import '../online/weather.dart';
import '../profile/user_profile.dart';
import '../routines/routines.dart';
import '../timers/bolo_timers.dart';
import 'assistant_router.dart';
import 'conversions.dart';
import 'email_draft.dart';
import 'phone_tools.dart';
import 'records_period.dart';
import 'records_query.dart';
import 'tool_bridge.dart';
import 'tool_catalog.dart';
import 'tool_phrases.dart';
import 'tool_phrases_phone.dart';
import 'tool_phrases_v15.dart';
import 'tool_types.dart';

enum ContactKind { phone, email }

/// How a phone call ended (from the call sheet).
enum CallResult { called, dialer, cancelled, failed }

/// The parts of a tool run that need the screen or the user's voice.
/// The Flutter implementation is in run_tool.dart; tests use a fake.
abstract class ToolUi implements PhoneToolUi {
  /// Says [question] and waits for yes/no (tap or voice). False = no/cancel.
  @override
  Future<bool> confirm(String question, {required String lang});

  /// Finds who "[person]" is (memory → contacts → the user picks). Null = cancelled.
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false});

  /// Shows the email draft for editing. Null = cancelled.
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang});

  /// Shows a note's text for editing before it's saved. Null = cancelled.
  Future<String?> reviewNote(String text, {required String lang});

  /// Opens Plan → Notes. False when it couldn't be shown.
  Future<bool> openNotes();

  /// Opens a feature's own screen ('budgets', 'savings'); [args] pre-fill it.
  /// False when it couldn't be shown.
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}});

  /// The call sheet: search, confirm (voice or tap), call.
  Future<CallResult> placeCall(String person);
}

/// Runs validated tool calls and reports what really happened.
///
/// - One action at a time; the same call within [_duplicateWindow] is refused
///   (a repeated final speech result must not call or message twice).
/// - Each Android call has the tool's timeout. On timeout nothing is retried:
///   a call/message/email might have started.
class ToolExecutor {
  ToolExecutor({
    required this.bridge,
    required this.aliases,
    required this.unlockCheck,
    this.records,
    this.periodRecords,
    this.profile,
    this.online,
    this.saveNote,
    this.routines,
    this.timers,
    Random? random,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now,
        _random = random ?? Random();

  /// The user's name, city and online-answers consent (on this phone only).
  final UserProfileStore? profile;

  /// The user's routines (v1.5); the defaults when null.
  final RoutineStore? routines;

  /// Bolo's own timers (v1.9.4); null: only the Clock app's.
  final BoloTimers? timers;

  /// Weather and Wikipedia; used only after the user allowed online answers.
  final OnlineAnswers? online;
  final Random _random;

  /// Non-interactive, fail-closed "is the phone unlocked?" (unlock_gate.dart).
  /// Checked here, at execution, for every tool whose spec says
  /// `needsUnlock`, whoever proposed it (router, AI, a future caller).
  final Future<bool> Function() unlockCheck;

  final ToolBridge bridge;
  final ContactAliasStore aliases;

  /// Saves a note the user reviewed (and only that). Null in builds/tests
  /// without notes. Returns false when nothing was saved.
  final Future<bool> Function(String text)? saveNote;

  /// Read-only access to the user's records for [Tools.queryRecords]. The
  /// executor can only read through this; it never gets the repository.
  final RecordsReader? records;

  /// Expenses and income for one period (docs/20 Phase 2), read-only.
  /// Without it a period is answered from [records] when that covers it.
  final PeriodReader? periodRecords;
  final DateTime Function() _clock;

  static const _duplicateWindow = Duration(seconds: 4);
  String? _lastFingerprint;
  DateTime? _lastAt;

  /// Fills details Bolo can decide itself (e.g. SMS when WhatsApp isn't installed).
  Future<ToolCall> autofill(ToolCall call) async {
    if (call.id == Tools.sendMessage && call.str('channel') == null) {
      if (await bridge.invoke('whatsappInstalled') != true) return call.withArg('channel', 'sms');
    }
    return call;
  }

  /// A spending or income question for one named period (docs/20 Phase 2):
  /// answered for exactly that period, or declined, never another period.
  Future<ToolResult> _periodAnswer(ToolCall c, String what, String period, String? category, RecordsReader snapshotReader) async {
    final now = _clock();
    final range = periodRange(period, now);
    if (range == null) return ToolResult(ToolStatus.failed, periodDeclined(c.lang), verified: true);
    PeriodRecords data;
    final reader = periodRecords;
    if (reader != null) {
      data = await reader(range.from, range.to);
    } else {
      // The snapshot holds expenses since expensesSince(now) and this
      // month's income: enough for recent periods only.
      final incomeFrom = DhakaTime.startOfMonth(now);
      if (range.from.isBefore(expensesSince(now)) || (what == RecordQueries.incomeMonth && range.from.isBefore(incomeFrom))) {
        return ToolResult(ToolStatus.failed, periodDeclined(c.lang), verified: true);
      }
      final s = await snapshotReader();
      data = PeriodRecords(expenses: s.expenses, incomes: s.incomes);
    }
    return ToolResult(ToolStatus.done, answerPeriodQuery(what, range, data, now, c.lang, category: category), verified: true);
  }

  Future<ToolResult> run(ToolCall call, ToolUi ui) async {
    final say = ToolPhrases(call.lang);
    final spec = toolRegistry[call.id];
    if (spec == null) return ToolResult(ToolStatus.unsupported, say.notUnderstood);
    if (spec.needsUnlock) {
      var unlocked = false;
      try {
        unlocked = await unlockCheck();
      } catch (_) {
        unlocked = false; // uncertainty = locked
      }
      if (!unlocked) return ToolResult(ToolStatus.needsUser, say.needUnlock);
    }
    final now = _clock();
    if (_lastFingerprint == call.fingerprint && _lastAt != null && now.difference(_lastAt!) < _duplicateWindow) {
      return ToolResult(ToolStatus.cancelled, say.duplicate);
    }
    _lastFingerprint = call.fingerprint;
    _lastAt = now;
    // People-facing tools wait for the user (sheets), so only device calls get the timeout.
    // So do the ones that may ask for consent first; their network calls
    // have their own timeouts (online_answers.dart).
    final interactive = spec.risk == RiskLevel.communication ||
        const {Tools.rememberContact, Tools.userName, Tools.weather, Tools.lookup, Tools.briefing, Tools.addNote, Tools.routine, Tools.sequence}.contains(call.id) ||
        // They may show Android's permission dialog first, which waits for the user.
        phoneToolIds.contains(call.id);
    try {
      final run = _run(call, ui, say);
      return interactive ? await run : await run.timeout(spec.timeout);
    } on TimeoutException {
      return ToolResult(ToolStatus.failed, say.busy);
    }
  }

  Future<Map<Object?, Object?>> _map(String method, [Map<String, Object?> args = const {}]) async {
    final r = await bridge.invoke(method, args);
    return r is Map ? r : const {};
  }

  Future<String> _str(String method, [Map<String, Object?> args = const {}]) async =>
      (await bridge.invoke(method, args))?.toString() ?? 'failed';

  Future<ToolResult> _run(ToolCall c, ToolUi ui, ToolPhrases say) async {
    if (phoneToolIds.contains(c.id)) return PhoneTools(bridge, _clock).run(c, ui, say);
    switch (c.id) {
      case Tools.sensitiveRequest:
        return ToolResult(ToolStatus.unsupported, say.sensitive);

      case Tools.chat:
        final kind = c.str('kind')!;
        if (kind == 'planned') return ToolResult(ToolStatus.done, say.planned(c.str('feature')), verified: true);
        return ToolResult(kind == 'unclear' ? ToolStatus.failed : ToolStatus.done, say.chat(kind, _clock(), name: profile?.userName, goodNight: _goodNight.hasMatch(c.transcript.toLowerCase())), verified: true);

      case Tools.briefing:
        return _briefing(c, say);

      case Tools.weather:
        final gate = await _onlineGate(ui, say, c.lang);
        if (gate != null) return gate;
        var city = cityById(c.str('city')) ?? cityById(profile?.homeCity) ?? cities.first;
        // No city named and location allowed: the weather where the phone is
        // (rounded to about 10 km; never asks for the permission here).
        if (c.str('city') == null) {
          final phone = PhoneTools(bridge, _clock);
          if (await phone.has('location')) {
            final p = await phone.position(say, ask: false);
            if (p.pos != null) city = cityHere(p.pos!.lat, p.pos!.lon);
          }
        }
        try {
          final r = await online!.weather(city);
          return ToolResult(ToolStatus.done, describeWeather(r, city, day: c.str('day') ?? 'today', lang: c.lang), verified: true);
        } on OnlineError catch (e) {
          return ToolResult(ToolStatus.failed, e.failure == OnlineFailure.offline ? say.offline : say.onlineServer);
        }

      case Tools.lookup:
        final topic = c.str('topic')!;
        final gate = await _onlineGate(ui, say, c.lang);
        if (gate != null) return gate;
        try {
          final a = await online!.lookup(topic, lang: c.lang);
          if (a != null) return ToolResult(ToolStatus.done, say.wiki(a.text, a.lang), verified: true, lang: a.lang);
        } on OnlineError catch (e) {
          return ToolResult(ToolStatus.failed, e.failure == OnlineFailure.offline ? say.offline : say.onlineServer);
        }
        // Nothing clearly about it: offer a web search (asks first, like web_search).
        if (!await _unlocked()) return ToolResult(ToolStatus.needsUser, say.needUnlock);
        final words = c.transcript.trim().isEmpty ? topic : c.transcript.trim();
        final q = words.length > 200 ? words.substring(0, 200) : words;
        if (!await ui.confirm(say.wikiNotFound(q), lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.searchCancelled);
        final searched = await _str('webSearch', {'query': q});
        if (searched != 'search' && searched != 'web') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.search(q));

      case Tools.userName:
        final store = profile;
        if (store == null) return ToolResult(ToolStatus.unsupported, say.notUnderstood);
        switch (c.str('action')) {
          case 'get':
            final name = store.userName;
            return ToolResult(ToolStatus.done, name == null ? say.nameUnknown : say.nameIs(name), verified: true);
          case 'forget':
            await store.setUserName(null);
            return ToolResult(ToolStatus.done, say.nameForgotten, verified: true);
          default:
            final name = normalizeUserName(c.str('name') ?? '');
            if (name == null) return ToolResult(ToolStatus.failed, say.nameInvalid);
            // The recognizer may mishear a name: the user confirms it first.
            if (!await ui.confirm(say.confirmName(name), lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.cancelled);
            await store.setUserName(name);
            return ToolResult(ToolStatus.done, say.nameSaved(name), verified: true);
        }

      case Tools.fun:
        switch (c.str('kind')) {
          case 'coin':
            return ToolResult(ToolStatus.done, say.coin(_random.nextBool()), verified: true);
          case 'dice':
            return ToolResult(ToolStatus.done, say.dice(1 + _random.nextInt(6)), verified: true);
          default:
            var lo = c.integer('min') ?? 1, hi = c.integer('max') ?? 100;
            if (lo > hi) (lo, hi) = (hi, lo);
            return ToolResult(ToolStatus.done, say.randomNumber(lo + _random.nextInt(hi - lo + 1), lo, hi), verified: true);
        }

      case Tools.assistantReply:
        return ToolResult(ToolStatus.done, c.str('text')!);

      // ---- v1.5 ----
      case Tools.convert:
        final value = double.tryParse(c.str('value')!.replaceAll(',', ''));
        final from = unitById(c.str('from')), to = unitById(c.str('to'));
        final result = value == null ? null : convertUnits(value, c.str('from')!, c.str('to')!);
        if (result == null || from == null || to == null) return ToolResult(ToolStatus.failed, say.convertFailed);
        return ToolResult(ToolStatus.done, say.converted(c.str('value')!, from, result, to), verified: true);

      case Tools.numberWords:
        final value = int.tryParse(c.str('value')!);
        if (value == null) return ToolResult(ToolStatus.failed, say.notUnderstood);
        return ToolResult(ToolStatus.done, say.numberWords(value, taka: c.boolean('taka') ?? false), verified: true);

      case Tools.routine:
        return _routine(c, say);

      case Tools.sequence:
        return _sequence(c, ui, say);

      case Tools.findPhone:
        if (await _str('findPhone') != 'ringing') return ToolResult(ToolStatus.failed, say.findPhoneFailed);
        // The "Found it" screen stops it (and it stops by itself after 30 s).
        await ui.openPage('find_phone');
        return ToolResult(ToolStatus.handedOff, say.findPhoneRinging);

      case Tools.dataBackup:
        final restore = c.str('action') == 'restore';
        if (!await ui.openPage('backup', args: {'action': c.str('action')})) return ToolResult(ToolStatus.failed, say.notUnderstood);
        return ToolResult(ToolStatus.done, say.backupOpened(restore), verified: true);

      case Tools.queryRecords:
        final reader = records;
        if (reader == null) return ToolResult(ToolStatus.unsupported, say.notUnderstood);
        final what = c.str('what')!;
        final period = c.str('period'), category = c.str('category');
        if (periodQueries.contains(what) && (period != null || category != null)) return _periodAnswer(c, what, period ?? defaultPeriod(what), category, reader);
        final snapshot = await reader();
        return ToolResult(ToolStatus.done, answerRecordQuery(what, snapshot, _clock(), c.lang), verified: true);

      case Tools.showAlarms:
        final r = await _str('showAlarms');
        if (r != 'opened') return ToolResult(ToolStatus.unsupported, say.noClock);
        return ToolResult(ToolStatus.handedOff, say.alarmList(off: c.str('reason') != 'show'));

      case Tools.flashlight:
        final on = c.boolean('on') ?? true;
        final r = await _map('torch', {'on': on});
        switch (r['status']) {
          case 'unsupported':
            return ToolResult(ToolStatus.unsupported, say.noTorch);
          case 'done':
            // Read the state back from Android's torch callback.
            await Future<void>.delayed(const Duration(milliseconds: 350));
            final s = await _map('torchState');
            final verified = s['on'] == on;
            if (s['on'] != null && !verified) return ToolResult(ToolStatus.failed, say.torchBusy);
            return ToolResult(ToolStatus.done, say.torch(on), verified: verified);
          default:
            return ToolResult(ToolStatus.failed, say.torchBusy);
        }

      case Tools.volume:
        final r = await _map('volume', {'action': c.str('action'), 'percent': c.integer('percent')});
        if (r['status'] == 'needs_access') return ToolResult(ToolStatus.needsUser, say.volumeBlocked);
        if (r['status'] != 'done') return ToolResult(ToolStatus.failed, say.failed);
        return ToolResult(ToolStatus.done, say.volume((r['percent'] as num?)?.toInt() ?? 0), verified: true);

      case Tools.ringerMode:
        final mode = c.str('mode')!;
        final r = await _map('ringerMode', {'mode': mode});
        if (r['status'] == 'needs_access') {
          await bridge.invoke('openSettings', {'target': 'dnd_access'});
          return ToolResult(ToolStatus.needsUser, say.dndAccess);
        }
        if (r['status'] != 'done') return ToolResult(ToolStatus.failed, say.failed);
        return ToolResult(ToolStatus.done, say.ringer(mode), verified: true);

      case Tools.deviceStatus:
        final r = await _map('deviceStatus');
        if (r.isEmpty) return ToolResult(ToolStatus.failed, say.failed);
        if (c.str('what') == 'storage') {
          const gb = 1024 * 1024 * 1024;
          final free = ((r['storageFree'] as num?) ?? 0) / gb;
          final total = ((r['storageTotal'] as num?) ?? 0) / gb;
          return ToolResult(ToolStatus.done, say.storage(free, total), verified: true);
        }
        return ToolResult(
          ToolStatus.done,
          say.battery((r['battery'] as num?)?.toInt(), r['charging'] == true, r['full'] == true),
          verified: r['battery'] != null,
        );

      case Tools.timeDate:
        final now = _clock();
        final lang = c.lang;
        final text = switch (c.str('what')) {
          'time' => lang == 'en' ? "It's ${DhakaTime.formatTime(now, 'en')}." : 'এখন ${DhakaTime.formatTime(now, 'bn')}।',
          'day' => lang == 'en'
              ? 'Today is ${DhakaTime.formatDate(now, 'en').split(',').first}.'
              : 'আজ ${DhakaTime.formatDate(now, 'bn').split(',').first}।',
          'bangla_date' => say.banglaDate(now),
          _ => say.dateWithBangla(now),
        };
        return ToolResult(ToolStatus.done, text, verified: true);

      case Tools.calculate:
        final expr = c.str('expression')!;
        final v = evaluateExpression(expr);
        if (v == null) return ToolResult(ToolStatus.failed, say.calcFailed);
        final shown = expr.replaceAll('*', ' × ').replaceAll('/', ' ÷ ').replaceAll('+', ' + ').replaceAll(RegExp(r'(?<=\d)-'), ' − ').replaceAll('%', '% × ');
        final result = v == v.roundToDouble() && v.abs() < 1e15 ? v.toInt().toString() : v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '');
        return ToolResult(ToolStatus.done, say.calc(shown, result), verified: true);

      case Tools.setAlarm:
        final h = c.integer('hour')!, m = c.integer('minute')!;
        final r = await _str('setAlarm', {'hour': h, 'minute': m, 'label': c.str('label') ?? ''});
        if (r != 'handed_off') return ToolResult(ToolStatus.unsupported, say.noClock);
        final t = DhakaTime.at(2000, 1, 1, h, m);
        return ToolResult(ToolStatus.handedOff, say.alarm(DhakaTime.formatTime(t, c.lang)));

      case Tools.setTimer:
        final s = c.integer('seconds')!;
        if (!await _startTimer(s, c.str('label') ?? '', say)) return ToolResult(ToolStatus.unsupported, say.noClock);
        return ToolResult(ToolStatus.handedOff, say.timer(say.duration(s)));

      case Tools.timerControl:
        return _timerControl(c, say);

      case Tools.openSettings:
        final target = c.str('target')!;
        final r = await _str('openSettings', {'target': target});
        if (r != 'opened') return ToolResult(ToolStatus.failed, say.failed);
        return ToolResult(ToolStatus.handedOff, say.settings(target, c.str('state')));

      case Tools.navigate:
        final q = c.str('query')!;
        final r = await _str('navigate', {'query': q});
        if (r == 'no_app' || r == 'invalid' || r == 'failed') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.navigate(q));

      case Tools.webSearch:
        final q = c.str('query')!;
        // Consent first: nothing leaves the phone until the user says or taps
        // yes. No/cancel/closing/an unclear answer = no search (§ 14.12).
        // Only the query is sent: never history, records, aliases or memory.
        final question = c.boolean('implicit') == true ? say.searchConsentImplicit(q) : say.searchConsent(q);
        if (!await ui.confirm(question, lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.searchCancelled);
        final r = await _str('webSearch', {'query': q});
        if (r != 'search' && r != 'web') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.search(q));

      case Tools.mediaControl:
        final action = c.str('action')!;
        final r = await _map('mediaKey', {'action': action});
        if (r['status'] != 'sent') return ToolResult(ToolStatus.failed, say.failed);
        if (action == 'pause' && r['activeBefore'] == false) return ToolResult(ToolStatus.done, say.nothingPlaying, verified: true);
        if (action == 'pause' || action == 'play') {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          final active = await bridge.invoke('musicActive') == true;
          final ok = action == 'pause' ? !active : active;
          if (!ok) return ToolResult(ToolStatus.failed, say.mediaNoEffect);
          return ToolResult(ToolStatus.done, say.media(action, verified: true), verified: true);
        }
        return ToolResult(ToolStatus.handedOff, say.media(action, verified: false));

      case Tools.openCamera:
        final video = c.boolean('video') ?? false;
        final r = await _str('openCamera', {'video': video});
        if (r != 'opened') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.camera(video));

      case Tools.openApp:
        final name = c.str('name')!;
        // Android lists apps by their English names: "ইউটিউব" -> "youtube".
        final label = await bridge.invoke('openApp', {'name': appLookupName(name)});
        if (label is! String) return ToolResult(ToolStatus.unsupported, say.appNotFound(name));
        return ToolResult(ToolStatus.handedOff, say.opened(label));

      case Tools.playMedia:
        final q = c.str('query') ?? '';
        final how = await _str('playMedia', {'query': q, 'youtube': c.str('where') == 'youtube'});
        if (how == 'none' || how == 'failed') return ToolResult(ToolStatus.unsupported, say.playFailed);
        return ToolResult(ToolStatus.handedOff, say.play(q));

      case Tools.call:
        return switch (await ui.placeCall(c.str('person')!)) {
          CallResult.called => ToolResult(ToolStatus.handedOff, say.calling),
          CallResult.dialer => ToolResult(ToolStatus.handedOff, say.dialer),
          CallResult.cancelled => ToolResult(ToolStatus.cancelled, say.callCancelled),
          CallResult.failed => ToolResult(ToolStatus.failed, say.failed),
        };

      case Tools.sendMessage:
        return _sendMessage(c, ui, say);

      case Tools.sendEmail:
        final recipient = c.str('recipient')!;
        final contact = await ui.pickContact(recipient, kind: ContactKind.email, lang: c.lang);
        if (contact == null) return ToolResult(ToolStatus.cancelled, say.cancelled);
        final draft = composeEmailDraft(
          about: c.str('about')!,
          recipient: _isFamilyOrTitle(recipient) ? recipient : contact.name,
          lang: c.lang,
          to: contact.email ?? '',
        );
        final edited = await ui.reviewEmail(draft, lang: c.lang);
        if (edited == null) return ToolResult(ToolStatus.cancelled, say.cancelled);
        final r = await _str('composeEmail', {'to': edited.to, 'subject': edited.subject, 'body': edited.body});
        if (r != 'opened') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.emailReady);

      case Tools.saveContact:
        final r = await _str('insertContact', {'name': c.str('name') ?? '', 'phone': c.str('phone')!, 'email': ''});
        if (r != 'opened') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.contactForm);

      case Tools.addNote:
        final save = saveNote;
        if (save == null) return ToolResult(ToolStatus.unsupported, say.notUnderstood);
        // Bolo only proposes the text; the user's Save writes it.
        final reviewed = (await ui.reviewNote(c.str('text')!, lang: c.lang))?.trim();
        if (reviewed == null || reviewed.isEmpty) return ToolResult(ToolStatus.cancelled, say.noteNotSaved);
        if (!await save(reviewed)) return ToolResult(ToolStatus.failed, say.noteNotSaved);
        return ToolResult(ToolStatus.done, say.noteSaved, verified: true);

      case Tools.showBudgets:
        final shown = await ui.openPage('budgets', args: {'category': c.str('category'), 'amount': c.args['amount']});
        return shown ? ToolResult(ToolStatus.done, say.budgetsShown, verified: true) : ToolResult(ToolStatus.failed, say.notUnderstood);

      case Tools.showSavings:
        final shown = await ui.openPage('savings');
        return shown ? ToolResult(ToolStatus.done, say.savingsShown, verified: true) : ToolResult(ToolStatus.failed, say.notUnderstood);

      case Tools.showNotes:
        final shown = await ui.openNotes();
        return shown ? ToolResult(ToolStatus.done, say.notesShown, verified: true) : ToolResult(ToolStatus.failed, say.notUnderstood);

      case Tools.rememberContact:
        final alias = c.str('alias')!;
        final contact = await ui.pickContact(alias, kind: ContactKind.phone, lang: c.lang, choose: true);
        if (contact == null) return ToolResult(ToolStatus.cancelled, say.cancelled);
        await aliases.remember(alias, contact);
        return ToolResult(ToolStatus.done, say.remembered(alias, contact.name), verified: true);
    }
    return ToolResult(ToolStatus.unsupported, say.notUnderstood);
  }

  /// Runs a routine's switched-on steps in order and says what really
  /// changed. A step that needs a special access the user hasn't given is
  /// skipped with a note (no settings page opens in the middle of a routine);
  /// "silent" falls back to vibrate.
  Future<ToolResult> _routine(ToolCall c, ToolPhrases say) async {
    final id = c.str('name')!;
    final routine = routines?.load(id) ?? defaultRoutine(id);
    final steps = routine.active;
    if (steps.isEmpty) return ToolResult(ToolStatus.done, say.routineEmpty(id), verified: true);
    final done = <String>[];
    final problems = <String>[];
    String? briefing;
    for (final step in steps) {
      try {
        switch (step.kind) {
          case StepKinds.ringer:
            final mode = step.mode ?? 'normal';
            final r = await _map('ringerMode', {'mode': mode});
            if (r['status'] == 'done') {
              done.add(say.stepRinger(mode));
            } else if (r['status'] == 'needs_access' && mode == 'silent') {
              final v = await _map('ringerMode', {'mode': 'vibrate'});
              if (v['status'] == 'done') done.add(say.stepRinger('vibrate'));
              problems.add(say.silentFellBack);
            }
          case StepKinds.brightness:
            final auto = (step.value ?? 0) == 0;
            final r = await _map('brightness', auto ? {'action': 'auto'} : {'action': 'set', 'percent': step.value});
            if (r['status'] == 'done') {
              done.add(say.stepBrightness((r['percent'] as num?)?.toInt() ?? step.value, auto: r['auto'] == true || auto));
            } else if (r['status'] == 'needs_access') {
              problems.add(say.brightnessSkipped);
            }
          case StepKinds.pauseMusic:
            if (await bridge.invoke('musicActive') == true) {
              final r = await _map('mediaKey', {'action': 'pause'});
              if (r['status'] == 'sent') done.add(say.stepMusicPaused);
            }
          case StepKinds.torchOff:
            final s = await _map('torchState');
            if (s['on'] == true) {
              final r = await _map('torch', {'on': false});
              if (r['status'] == 'done') done.add(say.stepTorchOff);
            }
          case StepKinds.alarm:
            final m = step.value ?? 390;
            final r = await _str('setAlarm', {'hour': m ~/ 60, 'minute': m % 60, 'label': 'Bolo'});
            if (r == 'handed_off') {
              done.add(say.stepAlarm(m));
            } else {
              problems.add(say.noClockApp);
            }
          case StepKinds.timer:
            final m = step.value ?? 25;
            if (await _startTimer(m * 60, say.routineName(id), say)) {
              done.add(say.stepTimer(m));
            } else {
              problems.add(say.noClockApp);
            }
          case StepKinds.briefing:
            briefing = (await _briefing(c, say)).message;
        }
      } catch (_) {
        // One step failing never stops the others.
      }
    }
    final text = say.routineDone(id, done, problems);
    return ToolResult(ToolStatus.done, briefing == null ? text : '$text $briefing', verified: true);
  }

  /// Several actions from one sentence: each step is routed again from the
  /// transcript and run through [run] (registry, unlock, confirmation and
  /// duplicate rules apply to each one), in the order said.
  Future<ToolResult> _sequence(ToolCall c, ToolUi ui, ToolPhrases say) async {
    final steps = sequenceSteps(c.transcript, _clock());
    if (steps == null) return ToolResult(ToolStatus.failed, say.notUnderstood);
    final messages = <String>[];
    var status = ToolStatus.done;
    var anyOk = false;
    for (final step in steps) {
      final r = await run(ToolCall(step.id, step.args, lang: c.lang, transcript: step.transcript), ui);
      messages.add(r.message);
      if (r.ok) anyOk = true;
      if (r.status == ToolStatus.handedOff) status = ToolStatus.handedOff;
      if (r.status == ToolStatus.needsUser && status == ToolStatus.done) status = ToolStatus.needsUser;
    }
    if (!anyOk && status == ToolStatus.done) status = ToolStatus.failed;
    return ToolResult(status, messages.join(' '), verified: status == ToolStatus.done);
  }

  /// Bolo's own timer when it is sure to ring, otherwise the Clock app's.
  Future<bool> _startTimer(int seconds, String label, ToolPhrases say) async {
    if (await timers?.start(seconds, title: say.timerOver, body: say.timerOverBody(say.duration(seconds))) == true) return true;
    if (await _str('setTimer', {'seconds': seconds, 'label': label}) != 'handed_off') return false;
    await timers?.usedClockApp(seconds);
    return true;
  }

  Future<ToolResult> _timerControl(ToolCall c, ToolPhrases say) async {
    final own = timers?.running ?? const <RunningTimer>[];
    final action = c.str('action');
    if (own.isEmpty) {
      if (timers != null && !timers!.inClockApp) return ToolResult(ToolStatus.done, say.noTimer, verified: true);
      if (await _str('showTimers') != 'opened') return ToolResult(ToolStatus.failed, say.noTimer);
      return ToolResult(ToolStatus.handedOff, say.timerInClock);
    }
    switch (action) {
      case 'off':
        final seconds = c.integer('seconds');
        final stopped = await timers!.stop(seconds: seconds);
        if (stopped.isEmpty) return ToolResult(ToolStatus.done, say.noTimerOf(say.duration(seconds!)), verified: true);
        return ToolResult(ToolStatus.done, say.timersStopped([for (final t in stopped) say.duration(t.seconds)]), verified: true);
      case 'pause':
        return ToolResult(ToolStatus.unsupported, say.timerNoPause);
      default:
        final left = own.first.left(_clock());
        if (left.inSeconds < 1) return ToolResult(ToolStatus.done, say.timerOver, verified: true);
        return ToolResult(ToolStatus.done, say.timerLeft(say.duration(left.inSeconds), own.length - 1), verified: true);
    }
  }

  static final _goodNight = RegExp(r'good ?night|(shuvo|subho|shubho) (ratri|rat)|শুভ রাত্রি|শুভ রাত');

  /// Fail-closed: any doubt counts as locked.
  Future<bool> _unlocked() async {
    try {
      return await unlockCheck();
    } catch (_) {
      return false;
    }
  }

  /// Null when Bolo may go online; otherwise the answer to give instead.
  /// The first time, the user is asked (consent is a setting, so only the
  /// unlocked phone's owner can give it; Settings can take it back).
  Future<ToolResult?> _onlineGate(ToolUi ui, ToolPhrases say, String lang) async {
    final store = profile;
    if (store == null || online == null) return ToolResult(ToolStatus.unsupported, say.notUnderstood);
    if (store.onlineAnswers) return null;
    if (!await _unlocked()) return ToolResult(ToolStatus.needsUser, say.needUnlock);
    if (!await ui.confirm(say.onlineConsent, lang: lang)) return ToolResult(ToolStatus.cancelled, say.onlineDeclined);
    await store.setOnlineAnswers(true);
    return null;
  }

  /// "Good morning": greeting, date, weather (if allowed), today's plan and
  /// yesterday's spending (only when unlocked), and the battery when low.
  Future<ToolResult> _briefing(ToolCall c, ToolPhrases say) async {
    final now = _clock();
    final lang = c.lang;
    final parts = <String>['${say.partOfDayGreeting(now)}${profile?.userName == null ? '' : ', ${profile!.userName}'}!', say.dateWithBangla(now)];
    final store = profile;
    if (store != null && store.onlineAnswers && online != null) {
      final city = cityById(store.homeCity) ?? cities.first;
      try {
        final r = await online!.weather(city).timeout(const Duration(seconds: 8));
        parts.add(describeWeather(r, city, day: 'today', lang: lang).replaceAll(RegExp(r'\s*\((Source|সূত্র): Open-Meteo\)'), ''));
      } catch (_) {
        // No weather today: the rest of the briefing still helps.
      }
    }
    final reader = records;
    if (reader != null) {
      if (await _unlocked()) {
        try {
          final s = await reader();
          parts.add(answerRecordQuery(RecordQueries.todayPlan, s, now, lang));
          final from = DhakaTime.startOfDay(now).subtract(const Duration(days: 1));
          final to = DhakaTime.startOfDay(now);
          final spent = s.expenses.where((e) => !e.spentAt.isBefore(from) && e.spentAt.isBefore(to)).fold(0, (a, e) => a + e.amountPoisha);
          if (spent > 0) parts.add(say.spentYesterday(Money.format(spent, languageCode: lang)));
        } catch (_) {
          // Records unavailable: skip that part rather than guess.
        }
        parts.addAll(await _briefingPhone(now, say));
      } else {
        parts.add(say.unlockForPlan);
      }
    }
    try {
      final b = await _map('deviceStatus');
      final level = (b['battery'] as num?)?.toInt();
      if (level != null && level <= 25 && b['charging'] != true) parts.add(say.lowBattery(level));
    } catch (_) {}
    parts.add(say.briefingEnd);
    return ToolResult(ToolStatus.done, parts.join(' '), verified: true);
  }

  /// Today's calendar events and missed calls, only if the user already
  /// allowed them (the briefing never asks for a permission).
  Future<List<String>> _briefingPhone(DateTime now, ToolPhrases say) async {
    final out = <String>[];
    final phone = PhoneTools(bridge, _clock);
    try {
      if (await phone.has('calendar')) {
        final start = DhakaTime.startOfDay(now);
        final r = await _map('calendarEvents', {
          'from': now.millisecondsSinceEpoch,
          'to': start.add(const Duration(days: 1)).millisecondsSinceEpoch,
        });
        final events = (r['events'] as List? ?? const []).whereType<Map>().toList();
        if (events.isNotEmpty) {
          final e = events.first;
          final at = e['allDay'] == true ? '' : ' ${DhakaTime.formatTime(DateTime.fromMillisecondsSinceEpoch((e['begin'] as num).toInt()), say.lang)}';
          out.add(say.briefingCalendar(events.length, '${e['title'] ?? ''}$at'.trim()));
        }
      }
      if (await phone.has('call_log')) {
        final r = await _map('callLog', {'limit': 10, 'missed': true});
        final since = now.subtract(const Duration(hours: 24)).millisecondsSinceEpoch;
        final missed = (r['calls'] as List? ?? const []).whereType<Map>().where((x) => ((x['date'] as num?) ?? 0) >= since).length;
        if (missed > 0) out.add(say.briefingMissed(missed));
      }
    } catch (_) {
      // The phone parts are extras; the briefing works without them.
    }
    return out;
  }

  Future<ToolResult> _sendMessage(ToolCall c, ToolUi ui, ToolPhrases say) async {
    final contact = await ui.pickContact(c.str('person')!, kind: ContactKind.phone, lang: c.lang);
    if (contact == null) return ToolResult(ToolStatus.cancelled, say.cancelled);
    final phone = contact.phone;
    if (phone == null || phone.replaceAll(RegExp(r'\D'), '').length < 3) return ToolResult(ToolStatus.failed, say.noNumber);
    var channel = c.str('channel') ?? 'sms';
    var note = '';
    if (channel == 'whatsapp' && await bridge.invoke('whatsappInstalled') != true) {
      channel = 'sms';
      note = '${say.noWhatsapp} ';
    }
    final text = c.str('text')!;
    if (!await ui.confirm('$note${say.confirmMessage(contact.name, channel, text, phone)}', lang: c.lang)) {
      return ToolResult(ToolStatus.cancelled, say.cancelled);
    }
    final r = channel == 'whatsapp'
        ? await _str('composeWhatsapp', {'number': whatsappDigits(phone), 'body': text})
        : await _str('composeSms', {'number': phone, 'body': text});
    if (r != 'opened') return ToolResult(ToolStatus.failed, say.failed);
    // The user just confirmed these words and this person: press Send for them
    // (SendRules.kt checks both on the screen first). Never tried twice.
    final sent = await _str('pressSend', {'channel': channel, 'text': text, 'name': contact.name, 'number': phone});
    return switch (sent) {
      'sent' => ToolResult(ToolStatus.handedOff, say.messageSent(contact.name, channel), verified: true),
      // The user was quicker than Bolo.
      'already_sent' => ToolResult(ToolStatus.handedOff, say.messageAlreadySent(contact.name, channel), verified: true),
      'unsure' => ToolResult(ToolStatus.handedOff, say.messageUnsure(channel)),
      // Sent by the user, deleted or changed: "ready, tap Send" may be untrue.
      'no_text' => ToolResult(ToolStatus.handedOff, say.messageNotInBox(channel)),
      'needs_access' => ToolResult(ToolStatus.handedOff, '${say.messageReady(channel)} ${say.sendNeedsAccess}'),
      _ => ToolResult(ToolStatus.handedOff, say.messageReady(channel)),
    };
  }

  bool _isFamilyOrTitle(String word) =>
      RegExp(r'^(sir|madam|maam|professor|teacher|স্যার|স্যার|ম্যাডাম|ম্যাম)$', caseSensitive: false).hasMatch(word.trim());
}

/// For the confirmation and memory screens: "01712345678" -> "০১৭১২৩৪৫৬৭৮" in Bangla.
String phoneForDisplay(String phone, String lang) => localDigits(phone, lang);
