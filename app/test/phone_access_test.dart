// Phone access and control (v1.4): money SMS parsing, the phone tools'
// permission handling and safety rules, and the registry entries.
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/online/online_answers.dart';
import 'package:bolo_app/features/assistant/online/weather.dart';
import 'package:bolo_app/features/assistant/online/wiki.dart';
import 'package:bolo_app/features/assistant/profile/user_profile.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/phone_tools.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/parsed_command.dart';
import 'package:bolo_app/features/money/local_finance.dart';
import 'package:bolo_app/features/phone/money_sms.dart';
import 'package:bolo_app/features/phone/money_sms_screen.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/shell/feature_pages.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 2026-12-04 09:00 in Dhaka.
final _now = DateTime.utc(2026, 12, 4, 3);

class _Ui implements ToolUi {
  _Ui({this.yes = true});
  bool yes;
  final asked = <String>[];
  final pages = <String>[];

  @override
  Future<bool> confirm(String question, {required String lang}) async {
    asked.add(question);
    return yes;
  }

  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async {
    pages.add(page);
    return true;
  }

  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<bool> openNotes() async => false;
  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async => null;
  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async => null;
  @override
  Future<CallResult> placeCall(String person) async => CallResult.cancelled;
}

class _Online implements OnlineAnswers {
  final cities = <City>[];
  @override
  Future<WeatherReport> weather(City city) async {
    cities.add(city);
    return const WeatherReport(temp: 24, feelsLike: 24, humidity: 50, code: 0, days: [DayForecast(code: 0, max: 28, min: 19, rainChance: 0)]);
  }

  @override
  Future<WikiAnswer?> lookup(String topic, {required String lang}) async => null;
}

void main() {
  late SharedPreferences prefs;

  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  ToolExecutor executor(FakeToolBridge bridge, {bool unlocked = true, UserProfileStore? profile, OnlineAnswers? online}) => ToolExecutor(
        bridge: bridge,
        aliases: ContactAliasStore(prefs),
        unlockCheck: () async => unlocked,
        profile: profile,
        online: online,
        clock: () => _now,
      );

  ToolCall route(String text) => routeCommand(text, _now)!;

  group('money SMS', () {
    MoneySms? parse(String sender, String body) =>
        parseMoneySms(id: 1, sender: sender, body: body, date: DateTime.utc(2026, 12, 3, 4));

    test('bKash send money: an expense, the amount (not the fee or balance), number shortened', () {
      final m = parse('bKash', 'You have sent Tk500.00 to 01712345678 successfully. Ref 12. Fee Tk5.00. Balance Tk1,234.50. TrxID BKL7XYZ at 03/12/2026 10:00')!;
      expect(m.income, isFalse);
      expect(m.amountPoisha, 50000);
      expect(m.provider, 'bKash');
      expect(m.what, 'Send money');
      expect(m.counterparty, '…678');
    });

    test('bKash payment, cash out, recharge', () {
      final pay = parse('bKash', 'Payment Tk 250.00 to Daraz Bangladesh Ltd successful. Fee Tk 0.00. Balance Tk 984.50. TrxID ABC123')!;
      expect((pay.income, pay.amountPoisha, pay.what, pay.category), (false, 25000, 'Payment', ExpenseCategory.shopping));
      expect(pay.counterparty, 'Daraz Bangladesh Ltd');
      final out = parse('bKash', 'Cash Out Tk 1,000.00 to 01811111111 successful. Fee Tk 18.50. Balance Tk 2,000.00. TrxID QWE')!;
      expect((out.income, out.amountPoisha, out.what), (false, 100000, 'Cash out'));
      final top = parse('bKash', 'Recharge Tk 50.00 to 01712345678 successful. Balance Tk 934.50. TrxID RCH1')!;
      expect((top.amountPoisha, top.category), (5000, ExpenseCategory.mobileRecharge));
    });

    test('money received and cash in are income', () {
      final r = parse('bKash', 'You have received Tk 1,500.00 from 01999888777. Ref eid. Fee Tk 0.00. Balance Tk 3,500.00. TrxID RCV9')!;
      expect((r.income, r.amountPoisha, r.what, r.counterparty), (true, 150000, 'Received', '…777'));
      final n = parse('NAGAD', 'Money Received. Amount: Tk 700.00 Sender: 01612345678 Ref: N/A TxnID: 71A2B3 Balance: Tk 900.00')!;
      expect((n.income, n.amountPoisha, n.provider), (true, 70000, 'Nagad'));
      final cashIn = parse('bKash', 'Cash In Tk 2,000.00 from 01700000000 successful. Fee Tk 0.00. Balance Tk 2,450.00. TrxID CIN')!;
      expect((cashIn.income, cashIn.what), (true, 'Cash in'));
    });

    test('bank debit and credit', () {
      final d = parse('DBBL', 'Your A/C XXXX1234 has been debited by BDT 2,500.00 on 03-12-2026 for POS purchase at SHWAPNO. Avl Bal BDT 10,000.00')!;
      expect((d.income, d.amountPoisha, d.provider), (false, 250000, 'DBBL'));
      final c = parse('BRAC BANK', 'Dear Customer, your A/C ***5678 is credited with BDT 30,000.00 (Salary). Available balance BDT 45,500.00')!;
      expect((c.income, c.amountPoisha, c.incomeCategory), (true, 3000000, IncomeCategory.salary));
    });

    test('promotions, unknown senders and balance checks are not transactions', () {
      expect(parse('bKash', 'Get Tk 50 cashback on your next payment! Offer valid till 31 Dec. Dial *247#'), isNull);
      expect(parse('Karim', 'You have sent Tk 500 to me? TrxID 1'), isNull);
      expect(parse('NAGAD', 'Your balance is Tk 900.00'), isNull);
    });

    test('a transaction becomes a card the user still has to confirm', () {
      final m = parse('bKash', 'Payment Tk 250.00 to Daraz Bangladesh Ltd successful. TrxID ABC123')!;
      final p = moneySmsProposal(m);
      expect(p.intent, CommandIntent.addExpense);
      expect(p.amountPoisha, 25000);
      expect(p.date, '2026-12-03');
      expect(p.title, 'bKash payment, Daraz Bangladesh Ltd');
    });

    test('ids of added or ignored SMS are remembered (never the text)', () async {
      final handled = MoneySmsHandled(prefs);
      await handled.add(41);
      await handled.add(42);
      await handled.remove(41);
      expect(handled.ids, {42});
      expect(prefs.getKeys(), {'moneySms.handled'});
    });
  });

  group('phone tools', () {
    test('where am I: the nearest town from the approximate location; nothing is sent', () async {
      final bridge = FakeToolBridge({
        'hasPermission': (_) => true,
        'location': (_) => {'status': 'done', 'lat': 23.75, 'lon': 90.39},
      });
      final r = await executor(bridge).run(route('ami ekhon kothay achi'), _Ui());
      expect(r.status, ToolStatus.done);
      expect(r.message, contains('ঢাকা'));
      expect(bridge.calls, isNot(contains(startsWith('shareText'))));
    });

    test('a refused permission is said plainly and nothing is read', () async {
      final bridge = FakeToolBridge({'hasPermission': (_) => false, 'requestPermission': (_) => false});
      final r = await executor(bridge).run(route('who called me'), _Ui());
      expect(r.status, ToolStatus.needsUser);
      expect(r.message, contains('Phone access'));
      expect(bridge.calls, isNot(contains(startsWith('callLog'))));
    });

    test('personal phone data needs an unlocked phone', () async {
      final bridge = FakeToolBridge({'hasPermission': (_) => true});
      final r = await executor(bridge, unlocked: false).run(route('read my notifications'), _Ui());
      expect(r.status, ToolStatus.needsUser);
      expect(bridge.calls, isEmpty);
    });

    test('calendar: today\'s events, in time order, from the phone', () async {
      final bridge = FakeToolBridge({
        'hasPermission': (_) => true,
        'calendarEvents': (_) => {
              'status': 'done',
              'events': [
                {'title': 'Team meeting', 'begin': DateTime.utc(2026, 12, 4, 4).millisecondsSinceEpoch, 'allDay': false},
                {'title': 'Holiday', 'begin': DateTime.utc(2026, 12, 4).millisecondsSinceEpoch, 'allDay': true},
              ],
            },
      });
      final r = await executor(bridge).run(route("what's on my calendar today"), _Ui());
      expect(r.message, allOf(contains('Team meeting'), contains('10:00 AM'), contains('all day: Holiday')));
    });

    test('call back: asks first, then calls the last incoming number', () async {
      final calls = {
        'status': 'done',
        'calls': [
          {'number': '01712345678', 'name': '', 'type': 'outgoing', 'date': 3},
          {'number': '01898765432', 'name': 'Karim', 'type': 'missed', 'date': 2},
        ],
      };
      final bridge = FakeToolBridge({'hasPermission': (_) => true, 'callLog': (_) => calls, 'callNumber': (_) => 'called'});
      final ui = _Ui();
      final r = await executor(bridge).run(route('call back the last person who called me'), ui);
      expect(ui.asked.single, 'Call back Karim?');
      expect(bridge.calls, contains('callNumber:number=01898765432'));
      expect(r.status, ToolStatus.handedOff);

      final no = FakeToolBridge({'hasPermission': (_) => true, 'callLog': (_) => calls, 'callNumber': (_) => 'called'});
      final r2 = await executor(no).run(route('call back the last person who called me'), _Ui(yes: false));
      expect(r2.status, ToolStatus.cancelled);
      expect(no.calls, isNot(contains(startsWith('callNumber'))));
    });

    test('notifications without access: opens the Android page and says so', () async {
      final bridge = FakeToolBridge({'notificationsNow': (_) => {'status': 'needs_access'}});
      final r = await executor(bridge).run(route('read my notifications'), _Ui());
      expect(r.status, ToolStatus.needsUser);
      expect(bridge.calls, contains('openAccess:name=notification_access'));
    });

    test('notifications for one app ask Android for that app only', () async {
      final bridge = FakeToolBridge({
        'notificationsNow': (_) => {
              'status': 'done',
              'items': [
                {'app': 'WhatsApp', 'title': 'Karim', 'text': 'kothay tumi'},
              ],
            },
      });
      final r = await executor(bridge).run(route('whatsapp e kar message aschhe'), _Ui());
      expect(bridge.calls.single, contains('packages=[com.whatsapp, com.whatsapp.w4b]'));
      expect(r.message, contains('kothay tumi'));
    });

    test('SMS: the latest messages, and how many OTPs were skipped', () async {
      final bridge = FakeToolBridge({
        'hasPermission': (_) => true,
        'sms': (_) => {
              'status': 'done',
              'messages': [
                {'address': 'GP', 'body': 'Your pack is active', 'date': _now.millisecondsSinceEpoch},
              ],
              'skippedSensitive': 1,
            },
      });
      final r = await executor(bridge).run(route('read my latest text message'), _Ui());
      expect(r.message, allOf(contains('Your pack is active'), contains('skipped 1 OTP')));
    });

    test('money SMS opens the review screen; nothing is saved by the tool', () async {
      final bridge = FakeToolBridge({'hasPermission': (_) => true});
      final ui = _Ui();
      final r = await executor(bridge).run(route('check my bkash sms for expenses'), ui);
      expect(ui.pages, ['money_sms']);
      expect(r.status, ToolStatus.done);
    });

    test('tapping a button: asked first; Android-side refusals are explained', () async {
      // A risky label is refused before asking, and Android is never touched.
      final bridge = FakeToolBridge({'screenAction': (a) => {'status': 'done'}});
      final ui = _Ui();
      final r = await executor(bridge).run(route('tap on send'), ui);
      expect(ui.asked, isEmpty);
      expect(bridge.calls, isEmpty);
      expect(r.status, ToolStatus.unsupported);
      expect(r.message, contains("don't press"));
      // A harmless label whose button turns out to be risky: the phone refuses.
      final phone = FakeToolBridge({'screenAction': (a) => {'status': 'risky'}});
      final ui2 = _Ui();
      final r1 = await executor(phone).run(route('tap on next'), ui2);
      expect(ui2.asked.single, contains('next'));
      expect(r1.status, ToolStatus.unsupported);

      final no = FakeToolBridge({'screenAction': (a) => {'status': 'done'}});
      final r2 = await executor(no).run(route('tap on subscribe'), _Ui(yes: false));
      expect(r2.status, ToolStatus.cancelled);
      expect(no.calls, isEmpty);
    });

    test('screen control off: opens Accessibility settings', () async {
      final bridge = FakeToolBridge({'screenAction': (_) => {'status': 'needs_access'}});
      final r = await executor(bridge).run(route('take a screenshot'), _Ui());
      expect(r.status, ToolStatus.needsUser);
      expect(bridge.calls, contains('openAccess:name=accessibility'));
    });

    test('brightness: the level Android reports, or the settings page when not allowed', () async {
      final ok = FakeToolBridge({'brightness': (a) => {'status': 'done', 'percent': 30}});
      final r = await executor(ok).run(route('set brightness to 30 percent'), _Ui());
      expect(ok.calls.single, 'brightness:action=set,percent=30');
      expect(r.message, 'Brightness is now 30%.');
      final blocked = FakeToolBridge({'brightness': (_) => {'status': 'needs_access'}});
      await executor(blocked).run(route('brightness komao'), _Ui());
      expect(blocked.calls, contains('openAccess:name=write_settings'));
    });

    test('weather with no city uses the location (rounded), only if it was already allowed', () async {
      final store = UserProfileStore(prefs);
      await store.setOnlineAnswers(true);
      final online = _Online();
      final bridge = FakeToolBridge({
        'hasPermission': (_) => true,
        'location': (_) => {'status': 'done', 'lat': 24.8971, 'lon': 91.8712},
      });
      final r = await executor(bridge, profile: store, online: online).run(route('aaj weather kemon'), _Ui());
      expect(online.cities.single.lat, 24.9);
      expect(online.cities.single.lon, 91.9);
      expect(r.message, contains('সিলেট'));

      final noLoc = FakeToolBridge({'hasPermission': (_) => false});
      final online2 = _Online();
      await executor(noLoc, profile: store, online: online2).run(route('aaj weather kemon'), _Ui());
      expect(online2.cities.single.id, 'dhaka');
      expect(noLoc.calls, isNot(contains(startsWith('requestPermission'))));
    });

    test('nearest town and distance', () {
      expect(nearestCity(23.81, 90.41).city.id, 'dhaka');
      expect(nearestCity(22.34, 91.83).city.id, 'chattogram');
      expect(cityHere(10, 10).en, 'your area');
    });
  });

  test('screen text is read as sentences', () {
    expect(joinScreenLines('Welcome!\nInbox\n\n  Sign in '), 'Welcome! Inbox. Sign in.');
  });

  group('registry and privacy', () {
    test('the new capabilities are available, with a way in and their permissions listed', () {
      for (final id in [
        FeatureId.screenControl, FeatureId.locationHelp, FeatureId.phoneCalendar, FeatureId.callHistory,
        FeatureId.notificationReading, FeatureId.smsReading, FeatureId.brightnessControl,
      ]) {
        final f = featureById(id);
        expect(f.status, FeatureStatus.available, reason: id.name);
        expect(f.group, FeatureGroup.phone);
        expect(f.permissions, isNotEmpty, reason: id.name);
      }
      expect(featurePage(FeatureId.moneySms), isNotNull);
      expect(featurePage(FeatureId.phoneAccess), isNotNull);
    });

    test('answers from calls, SMS, notifications, calendar, location and the screen are private turns', () {
      for (final id in [Tools.callHistory, Tools.readSms, Tools.readNotifications, Tools.calendarEvents, Tools.whereAmI, Tools.screenControl]) {
        expect(privatePhoneTools, contains(id));
      }
    });

    test('a model may not propose reading the user\'s calls, SMS, notifications or screen', () {
      for (final id in [Tools.callHistory, Tools.readSms, Tools.readNotifications, Tools.screenControl, Tools.moneySms, Tools.shareLocation]) {
        expect(aiProposableTools, isNot(contains(id)), reason: id);
      }
    });

    test('every phone tool needs an unlocked phone, except brightness', () {
      for (final id in phoneToolIds) {
        expect(toolRegistry[id]!.needsUnlock, id != Tools.brightness, reason: id);
      }
    });
  });
}
