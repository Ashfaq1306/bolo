import 'dart:math' as math;

import '../../../core/dhaka_time.dart';
import '../online/weather.dart';
import 'tool_bridge.dart';
import 'tool_catalog.dart';
import 'tool_phrases.dart';
import 'tool_phrases_phone.dart';
import 'tool_phrases_v15.dart';
import 'tool_types.dart';

/// The parts of the phone-access tools (v1.4) the executor needs from the
/// screen: yes/no and opening a page.
abstract class PhoneToolUi {
  Future<bool> confirm(String question, {required String lang});
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}});
}

/// Approximate position from Android (coarse permission).
typedef Position = ({double lat, double lon});

/// Distance in km between two points (haversine).
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// The nearest town Bolo knows (the weather list) and how far it is.
({City city, int km}) nearestCity(double lat, double lon) {
  var best = cities.first;
  var bestKm = double.infinity;
  for (final c in cities) {
    final d = distanceKm(lat, lon, c.lat, c.lon);
    if (d < bestKm) {
      bestKm = d;
      best = c;
    }
  }
  return (city: best, km: bestKm.round());
}

/// Weather "where I am": a pseudo-city at a rounded position (about 10 km),
/// named after the nearest town when it's close, else "your area". Only these
/// rounded coordinates are sent to Open-Meteo.
City cityHere(double lat, double lon) {
  final near = nearestCity(lat, lon);
  double round1(double v) => (v * 10).round() / 10;
  if (near.km <= 25) return City('here', near.city.bn, near.city.en, round1(lat), round1(lon));
  return City('here', 'আপনার এলাকা', 'your area', round1(lat), round1(lon));
}

/// Runs the phone-access tools. Every read happens only now, because the
/// user asked; results are spoken and shown once and never stored.
class PhoneTools {
  PhoneTools(this.bridge, this.clock);
  final ToolBridge bridge;
  final DateTime Function() clock;

  Future<Map<Object?, Object?>> _map(String method, [Map<String, Object?> args = const {}]) async {
    final r = await bridge.invoke(method, args);
    return r is Map ? r : const {};
  }

  Future<bool> has(String permission) async => await bridge.invoke('hasPermission', {'name': permission}) == true;

  /// Asks with Android's dialog if needed. False = refused.
  Future<bool> ensure(String permission) async {
    if (await has(permission)) return true;
    return await bridge.invoke('requestPermission', {'name': permission}) == true;
  }

  /// The phone's approximate position, or the reason there is none.
  Future<({Position? pos, ToolResult? error})> position(ToolPhrases say, {bool ask = true}) async {
    if (!(ask ? await ensure('location') : await has('location'))) {
      return (pos: null, error: ToolResult(ToolStatus.needsUser, say.permissionDenied('location')));
    }
    final r = await _map('location');
    switch (r['status']) {
      case 'done':
        return (pos: (lat: (r['lat'] as num).toDouble(), lon: (r['lon'] as num).toDouble()), error: null);
      case 'off':
        return (pos: null, error: ToolResult(ToolStatus.needsUser, say.locationOff));
      case 'needs_permission':
        return (pos: null, error: ToolResult(ToolStatus.needsUser, say.permissionDenied('location')));
      default:
        return (pos: null, error: ToolResult(ToolStatus.failed, say.locationUnavailable));
    }
  }

  Future<ToolResult> run(ToolCall c, PhoneToolUi ui, ToolPhrases say) async {
    switch (c.id) {
      case Tools.whereAmI:
        final p = await position(say);
        if (p.error != null) return p.error!;
        final near = nearestCity(p.pos!.lat, p.pos!.lon);
        if (near.km > 150) {
          return ToolResult(ToolStatus.done, say.whereAmIFar(p.pos!.lat, p.pos!.lon, near.city.name(c.lang), near.km), verified: true);
        }
        return ToolResult(ToolStatus.done, say.whereAmI(near.city.name(c.lang), near.km), verified: true);

      case Tools.shareLocation:
        if (!await ui.confirm(say.shareLocationConfirm, lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.cancelled);
        final p = await position(say);
        if (p.error != null) return p.error!;
        final link = 'https://maps.google.com/?q=${p.pos!.lat.toStringAsFixed(5)},${p.pos!.lon.toStringAsFixed(5)}';
        final r = await bridge.invoke('shareText', {'text': '${say.shareLocationText}: $link'});
        if (r != 'opened') return ToolResult(ToolStatus.unsupported, say.noApp);
        return ToolResult(ToolStatus.handedOff, say.shareLocationOpened);

      case Tools.calendarEvents:
        if (!await ensure('calendar')) return ToolResult(ToolStatus.needsUser, say.permissionDenied('calendar'));
        final day = c.str('day') ?? 'today';
        final now = clock();
        final start = DhakaTime.startOfDay(now);
        final (from, to) = switch (day) {
          'tomorrow' => (start.add(const Duration(days: 1)), start.add(const Duration(days: 2))),
          'week' => (now, start.add(const Duration(days: 7))),
          _ => (start, start.add(const Duration(days: 1))),
        };
        final r = await _map('calendarEvents', {'from': from.millisecondsSinceEpoch, 'to': to.millisecondsSinceEpoch});
        if (r['status'] != 'done') return ToolResult(ToolStatus.failed, say.failed);
        final events = [
          for (final e in (r['events'] as List? ?? const []))
            if (e is Map)
              (
                title: '${e['title'] ?? ''}'.trim(),
                begin: DateTime.fromMillisecondsSinceEpoch((e['begin'] as num?)?.toInt() ?? 0),
                allDay: e['allDay'] == true,
              ),
        ];
        if (events.isEmpty) return ToolResult(ToolStatus.done, say.calendarNone(day), verified: true);
        return ToolResult(ToolStatus.done, say.calendarEvents(day, events, week: day == 'week'), verified: true);

      case Tools.callHistory:
        if (!await ensure('call_log')) return ToolResult(ToolStatus.needsUser, say.permissionDenied('call_log'));
        final action = c.str('action') ?? 'list';
        final r = await _map('callLog', {'limit': action == 'call_back' ? 10 : 5, 'missed': action == 'missed'});
        if (r['status'] != 'done') return ToolResult(ToolStatus.failed, say.failed);
        final calls = [
          for (final x in (r['calls'] as List? ?? const []))
            if (x is Map)
              (
                who: '${x['name'] ?? ''}'.trim().isNotEmpty ? '${x['name']}'.trim() : _number('${x['number'] ?? ''}', say),
                number: '${x['number'] ?? ''}',
                type: '${x['type'] ?? ''}',
                when: DateTime.fromMillisecondsSinceEpoch((x['date'] as num?)?.toInt() ?? 0),
              ),
        ];
        if (action == 'call_back') {
          final last = calls.where((x) => x.type != 'outgoing' && x.number.replaceAll(RegExp(r'\D'), '').length >= 3).firstOrNull;
          if (last == null) return ToolResult(ToolStatus.done, say.noCallBack, verified: true);
          if (!await ui.confirm(say.callBackConfirm(last.who), lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.cancelled);
          await ensure('phone');
          final called = await bridge.invoke('callNumber', {'number': last.number});
          return switch (called) {
            'called' => ToolResult(ToolStatus.handedOff, say.callingBack(last.who)),
            'dialer' => ToolResult(ToolStatus.handedOff, say.dialerBack(last.who)),
            _ => ToolResult(ToolStatus.failed, say.failed),
          };
        }
        if (calls.isEmpty) return ToolResult(ToolStatus.done, action == 'missed' ? say.missedNone : say.callsNone, verified: true);
        return ToolResult(ToolStatus.done, say.calls([for (final x in calls) (who: x.who, type: x.type, when: x.when)], missed: action == 'missed'), verified: true);

      case Tools.readNotifications:
        final app = c.str('app');
        final r = await _map('notificationsNow', {'limit': 5, 'packages': ?notificationApps[app]});
        switch (r['status']) {
          case 'needs_access':
            await bridge.invoke('openAccess', {'name': 'notification_access'});
            return ToolResult(ToolStatus.needsUser, say.specialAccessOff('notification_access'));
          case 'not_connected':
            return ToolResult(ToolStatus.needsUser, say.notConnected);
          case 'done':
            break;
          default:
            return ToolResult(ToolStatus.failed, say.failed);
        }
        final items = [
          for (final i in (r['items'] as List? ?? const []))
            if (i is Map) (app: '${i['app'] ?? ''}', title: '${i['title'] ?? ''}', text: '${i['text'] ?? ''}'),
        ];
        if (items.isEmpty) {
          return ToolResult(ToolStatus.done, app == null ? say.notificationsNone : say.notificationsNoneFrom(_appName(app)), verified: true);
        }
        return ToolResult(ToolStatus.done, say.notifications(items), verified: true);

      case Tools.readSms:
        if (!await ensure('sms')) return ToolResult(ToolStatus.needsUser, say.permissionDenied('sms'));
        final r = await _map('sms', {'limit': 3, 'financial': false});
        if (r['status'] != 'done') return ToolResult(ToolStatus.failed, say.failed);
        final list = [
          for (final m in (r['messages'] as List? ?? const []))
            if (m is Map)
              (
                from: '${m['address'] ?? ''}',
                text: '${m['body'] ?? ''}'.replaceAll(RegExp(r'\s+'), ' ').trim(),
                when: DateTime.fromMillisecondsSinceEpoch((m['date'] as num?)?.toInt() ?? 0),
              ),
        ];
        final skipped = (r['skippedSensitive'] as num?)?.toInt() ?? 0;
        if (list.isEmpty) return ToolResult(ToolStatus.done, say.smsNone, verified: true);
        return ToolResult(ToolStatus.done, say.sms(list, skipped), verified: true);

      case Tools.moneySms:
        if (!await ensure('sms')) return ToolResult(ToolStatus.needsUser, say.permissionDenied('sms'));
        if (!await ui.openPage('money_sms')) return ToolResult(ToolStatus.failed, say.failed);
        return ToolResult(ToolStatus.done, say.moneySmsOpened, verified: true);

      case Tools.screenControl:
        final action = c.str('action')!;
        final label = c.str('label');
        if (action == 'type') return _type(c, ui, say);
        if (action == 'tap') {
          if (label == null) return ToolResult(ToolStatus.needsUser, say.askLabel);
          // Send, pay, confirm, delete, allow…: refused before even asking
          // (BoloAccessibilityService checks again on the phone).
          if (riskyTapLabel.hasMatch(label.toLowerCase())) return ToolResult(ToolStatus.unsupported, say.screenRisky);
          if (!await ui.confirm(say.tapConfirm(label), lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.cancelled);
        }
        final r = await _map('screenAction', {'action': action, 'label': ?label});
        return switch (r['status']) {
          'done' => action == 'read'
              ? ToolResult(ToolStatus.done, say.screenRead('${r['app'] ?? ''}', joinScreenLines('${r['text'] ?? ''}')), verified: true)
              : action == 'tap'
                  ? ToolResult(ToolStatus.done, say.tapped('${r['label'] ?? label}'), verified: true)
                  : ToolResult(ToolStatus.done, say.screenDone(action), verified: true),
          'needs_access' => await _openAccessibility(say),
          'not_connected' => ToolResult(ToolStatus.needsUser, say.notConnected),
          'empty' => ToolResult(ToolStatus.done, say.screenEmpty),
          'no_app' || 'bolo_in_front' || 'no_window' => ToolResult(ToolStatus.failed, say.screenNoApp),
          'private_app' => ToolResult(ToolStatus.unsupported, say.screenPrivate),
          'protected' => ToolResult(ToolStatus.unsupported, say.screenProtected),
          'risky' => ToolResult(ToolStatus.unsupported, say.screenRisky),
          'not_found' || 'not_clickable' => ToolResult(ToolStatus.failed, say.screenNotFound(label ?? '')),
          'not_scrollable' => ToolResult(ToolStatus.failed, say.screenNotScrollable),
          'edge' => ToolResult(ToolStatus.done, say.screenEdge),
          'unsupported' => ToolResult(ToolStatus.unsupported, say.screenUnsupported),
          _ => ToolResult(ToolStatus.failed, say.failed),
        };

      case Tools.brightness:
        final r = await _map('brightness', {'action': c.str('action'), 'percent': c.integer('percent')});
        switch (r['status']) {
          case 'needs_access':
            await bridge.invoke('openAccess', {'name': 'write_settings'});
            return ToolResult(ToolStatus.needsUser, say.specialAccessOff('write_settings'));
          case 'done':
            return ToolResult(ToolStatus.done, say.brightness((r['percent'] as num?)?.toInt(), auto: r['auto'] == true), verified: true);
          default:
            return ToolResult(ToolStatus.failed, say.failed);
        }

      case Tools.phoneAccess:
        if (!await ui.openPage('phone_access')) return ToolResult(ToolStatus.failed, say.failed);
        return ToolResult(ToolStatus.done, say.phoneAccessOpened, verified: true);
    }
    return ToolResult(ToolStatus.unsupported, say.notUnderstood);
  }

  /// v1.5: writes the user's words into the text box of the app in front.
  /// Asked first; refused for secret-looking text before asking; Android
  /// side refuses password/PIN/OTP boxes, private apps and Settings again.
  /// Never presses Send.
  Future<ToolResult> _type(ToolCall c, PhoneToolUi ui, ToolPhrases say) async {
    final text = c.str('text');
    if (text == null) return ToolResult(ToolStatus.needsUser, say.askTypeText);
    if (looksSecret(text)) return ToolResult(ToolStatus.unsupported, say.typeSensitive);
    if (!await ui.confirm(say.typeConfirm(text), lang: c.lang)) return ToolResult(ToolStatus.cancelled, say.cancelled);
    final r = await _map('screenAction', {'action': 'type', 'text': text});
    return switch (r['status']) {
      'done' => ToolResult(ToolStatus.handedOff, say.typed('${r['app'] ?? ''}')),
      'needs_access' => await _openAccessibility(say),
      'not_connected' => ToolResult(ToolStatus.needsUser, say.notConnected),
      'no_field' => ToolResult(ToolStatus.failed, say.typeNoField),
      'which_field' => ToolResult(ToolStatus.failed, say.typeWhichField),
      'secure_field' => ToolResult(ToolStatus.unsupported, say.typeSecure),
      'sensitive' => ToolResult(ToolStatus.unsupported, say.typeSensitive),
      'no_app' || 'bolo_in_front' || 'no_window' => ToolResult(ToolStatus.failed, say.screenNoApp),
      'private_app' => ToolResult(ToolStatus.unsupported, say.screenPrivate),
      'protected' => ToolResult(ToolStatus.unsupported, say.screenProtected),
      _ => ToolResult(ToolStatus.failed, say.failed),
    };
  }

  Future<ToolResult> _openAccessibility(ToolPhrases say) async {
    await bridge.invoke('openAccess', {'name': 'accessibility'});
    return ToolResult(ToolStatus.needsUser, say.specialAccessOff('accessibility'));
  }

  /// "01712345678" → "…678": numbers are read out shortened.
  static String _number(String n, ToolPhrases say) {
    final d = n.replaceAll(RegExp(r'\D'), '');
    if (d.length < 3) return say.unknownNumber;
    return say.n('…${d.substring(d.length - 3)}');
  }

  static String _appName(String app) => switch (app) {
        'whatsapp' => 'WhatsApp',
        'messenger' => 'Messenger',
        'facebook' => 'Facebook',
        'telegram' => 'Telegram',
        'imo' => 'imo',
        'viber' => 'Viber',
        'signal' => 'Signal',
        'gmail' => 'Gmail',
        'instagram' => 'Instagram',
        'messages' => 'Messages',
        _ => app,
      };
}

/// Buttons Bolo never presses (mirrors BoloAccessibilityService.riskyLabel).
final riskyTapLabel = RegExp(
  r'\b(send|pay|payment|buy|purchase|order|checkout|confirm|transfer|cash ?out|delete|remove|erase|uninstall|install|'
  r'submit|allow|accept|agree|grant|sign ?in|log ?in|login|password|pin|otp|unlock|reset)\b|'
  r'পাঠান|পাঠাও|পেমেন্ট|পে করুন|কিনুন|অর্ডার|নিশ্চিত|কনফার্ম|ট্রান্সফার|মুছুন|মুছে|ডিলিট|সাবমিট|অনুমতি|সম্মতি|লগ ?ইন|সাইন ?ইন|পাসওয়ার্ড|পিন',
);

/// Text Bolo won't type for the user (mirrors SensitiveText.kt's words):
/// passwords, PINs, one-time codes, card numbers.
bool looksSecret(String text) {
  final t = text.toLowerCase();
  if (RegExp(r'\b(otp|one[- ]time|verification code|security code|passcode|password|passwd|pin(?: code| number)?|cvv|cvc|card number|2fa)\b|ওটিপি|পাসওয়ার্ড|পাসওয়ার্ড|পিন নম্বর|পিন কোড|ভেরিফিকেশন কোড|গোপন কোড').hasMatch(t)) {
    return true;
  }
  final digits = t.replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^\d{13,19}$').hasMatch(digits);
}

/// Screen lines read as sentences: "Welcome!" stays, "Inbox" becomes "Inbox.".
String joinScreenLines(String text) => text
    .split('\n')
    .map((l) => l.trim())
    .where((l) => l.isNotEmpty)
    .map((l) => RegExp(r'[.!?।:;,…]$').hasMatch(l) ? l : '$l.')
    .join(' ');

/// Their answers come from the user's calls, messages, calendar, location or
/// screen: private conversation turns (hidden over the lock screen).
const privatePhoneTools = {
  Tools.whereAmI, Tools.calendarEvents, Tools.callHistory, Tools.readNotifications, Tools.readSms, Tools.screenControl,
};

/// The phone-access tools the executor hands to [PhoneTools].
const phoneToolIds = {
  Tools.whereAmI, Tools.shareLocation, Tools.calendarEvents, Tools.callHistory, Tools.readNotifications,
  Tools.readSms, Tools.moneySms, Tools.screenControl, Tools.brightness, Tools.phoneAccess,
};
