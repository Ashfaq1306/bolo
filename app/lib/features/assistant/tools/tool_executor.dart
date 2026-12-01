import 'dart:async';

import '../../../core/bangla_digits.dart';
import '../../../core/dhaka_time.dart';
import '../memory/contact_aliases.dart';
import 'assistant_router.dart';
import 'email_draft.dart';
import 'records_query.dart';
import 'tool_bridge.dart';
import 'tool_catalog.dart';
import 'tool_phrases.dart';
import 'tool_types.dart';

enum ContactKind { phone, email }

/// How a phone call ended (from the call sheet).
enum CallResult { called, dialer, cancelled, failed }

/// The parts of a tool run that need the screen or the user's voice.
/// The Flutter implementation is in run_tool.dart; tests use a fake.
abstract class ToolUi {
  /// Says [question] and waits for yes/no (tap or voice). False = no/cancel.
  Future<bool> confirm(String question, {required String lang});

  /// Finds who "[person]" is (memory → contacts → the user picks). Null = cancelled.
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false});

  /// Shows the email draft for editing. Null = cancelled.
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang});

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
  ToolExecutor({required this.bridge, required this.aliases, required this.unlockCheck, this.records, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Non-interactive, fail-closed "is the phone unlocked?" (unlock_gate.dart).
  /// Checked here, at execution, for every tool whose spec says
  /// `needsUnlock`, whoever proposed it (router, AI, a future caller).
  final Future<bool> Function() unlockCheck;

  final ToolBridge bridge;
  final ContactAliasStore aliases;

  /// Read-only access to the user's records for [Tools.queryRecords]. The
  /// executor can only read through this; it never gets the repository.
  final RecordsReader? records;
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
    final interactive = spec.risk == RiskLevel.communication || call.id == Tools.rememberContact;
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
    switch (c.id) {
      case Tools.sensitiveRequest:
        return ToolResult(ToolStatus.unsupported, say.sensitive);

      case Tools.chat:
        final kind = c.str('kind')!;
        return ToolResult(kind == 'unclear' ? ToolStatus.failed : ToolStatus.done, say.chat(kind, _clock()), verified: true);

      case Tools.assistantReply:
        return ToolResult(ToolStatus.done, c.str('text')!);

      case Tools.queryRecords:
        final reader = records;
        if (reader == null) return ToolResult(ToolStatus.unsupported, say.notUnderstood);
        final snapshot = await reader();
        return ToolResult(ToolStatus.done, answerRecordQuery(c.str('what')!, snapshot, _clock(), c.lang), verified: true);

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
          _ => lang == 'en' ? 'Today is ${DhakaTime.formatDate(now, 'en')}.' : 'আজ ${DhakaTime.formatDate(now, 'bn')}।',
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
        final r = await _str('setTimer', {'seconds': s, 'label': c.str('label') ?? ''});
        if (r != 'handed_off') return ToolResult(ToolStatus.unsupported, say.noClock);
        return ToolResult(ToolStatus.handedOff, say.timer(say.duration(s)));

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

      case Tools.rememberContact:
        final alias = c.str('alias')!;
        final contact = await ui.pickContact(alias, kind: ContactKind.phone, lang: c.lang, choose: true);
        if (contact == null) return ToolResult(ToolStatus.cancelled, say.cancelled);
        await aliases.remember(alias, contact);
        return ToolResult(ToolStatus.done, say.remembered(alias, contact.name), verified: true);
    }
    return ToolResult(ToolStatus.unsupported, say.notUnderstood);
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
    if (!await ui.confirm('$note${say.confirmMessage(contact.name, channel, text)}', lang: c.lang)) {
      return ToolResult(ToolStatus.cancelled, say.cancelled);
    }
    final r = channel == 'whatsapp'
        ? await _str('composeWhatsapp', {'number': whatsappDigits(phone), 'body': text})
        : await _str('composeSms', {'number': phone, 'body': text});
    if (r != 'opened') return ToolResult(ToolStatus.failed, say.failed);
    return ToolResult(ToolStatus.handedOff, say.messageReady(channel));
  }

  bool _isFamilyOrTitle(String word) =>
      RegExp(r'^(sir|madam|maam|professor|teacher|স্যার|স্যার|ম্যাডাম|ম্যাম)$', caseSensitive: false).hasMatch(word.trim());
}

/// For the confirmation and memory screens: "01712345678" -> "০১৭১২৩৪৫৬৭৮" in Bangla.
String phoneForDisplay(String phone, String lang) => localDigits(phone, lang);
