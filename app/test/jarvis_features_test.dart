import 'dart:convert';
import 'dart:math';

import 'package:bolo_app/core/bangla_calendar.dart';
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/online/online_answers.dart';
import 'package:bolo_app/features/assistant/online/weather.dart';
import 'package:bolo_app/features/assistant/online/wiki.dart';
import 'package:bolo_app/features/assistant/profile/user_profile.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 2026-12-01 07:30 in Dhaka.
final _morning = DateTime.utc(2026, 12, 1, 1, 30);

class _Ui implements ToolUi {
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async => false;

  // Plan v2 note tools (not used by these tests).
  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<bool> openNotes() async => false;

  _Ui({this.yes = true});
  bool yes;
  final asked = <String>[];
  @override
  Future<bool> confirm(String question, {required String lang}) async {
    asked.add(question);
    return yes;
  }

  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async => null;
  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async => null;
  @override
  Future<CallResult> placeCall(String person) async => CallResult.cancelled;
}

/// Records what would have been sent; never touches the network.
class _FakeOnline implements OnlineAnswers {
  _FakeOnline({this.answer, this.fail});
  WikiAnswer? answer;
  OnlineFailure? fail;
  final sent = <String>[];

  @override
  Future<WeatherReport> weather(City city) async {
    sent.add('weather:${city.id}');
    if (fail != null) throw OnlineError(fail!);
    return const WeatherReport(
      temp: 23.2,
      feelsLike: 23.8,
      humidity: 54,
      code: 0,
      days: [DayForecast(code: 2, max: 27.9, min: 19.2, rainChance: 0), DayForecast(code: 61, max: 26, min: 18, rainChance: 70)],
    );
  }

  @override
  Future<WikiAnswer?> lookup(String topic, {required String lang}) async {
    sent.add('lookup:$topic');
    if (fail != null) throw OnlineError(fail!);
    return answer;
  }
}

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('Bangla calendar (Bangladesh, revised 2019)', () {
    test('known dates', () {
      expect(BanglaDate.fromGregorian(2026, 4, 14), const BanglaDate(1433, 1, 1)); // পহেলা বৈশাখ
      expect(BanglaDate.fromGregorian(2026, 4, 13), const BanglaDate(1432, 12, 30)); // চৈত্র সংক্রান্তি
      expect(BanglaDate.fromGregorian(2026, 2, 21), const BanglaDate(1432, 11, 8)); // ৮ ফাল্গুন, Ekushey
      expect(BanglaDate.fromGregorian(2026, 12, 16), const BanglaDate(1433, 9, 1)); // ১ পৌষ, Victory Day
      expect(BanglaDate.fromGregorian(2026, 12, 1), const BanglaDate(1433, 8, 16)); // ১৬ অগ্রহায়ণ
      expect(BanglaDate.fromGregorian(2026, 3, 26), const BanglaDate(1432, 12, 12)); // ১২ চৈত্র
    });

    test('ফাল্গুন has 30 days when February is in a leap year', () {
      expect(BanglaDate.fromGregorian(2028, 3, 14), const BanglaDate(1434, 11, 30)); // 30 Falgun (Feb 2028 has 29 days)
      expect(BanglaDate.fromGregorian(2027, 3, 14), const BanglaDate(1433, 11, 29)); // 29 Falgun, the last day
      expect(BanglaDate.fromGregorian(2027, 3, 15), const BanglaDate(1433, 12, 1));
      expect(BanglaDate.fromGregorian(2028, 3, 15), const BanglaDate(1434, 12, 1));
      expect(BanglaDate.fromGregorian(2028, 4, 14), const BanglaDate(1435, 1, 1));
    });

    test('format and season', () {
      final d = BanglaDate.of(_morning);
      expect(d.format('bn'), '১৬ অগ্রহায়ণ ১৪৩৩');
      expect(d.format('en'), '16 Agrahayan 1433');
      expect(d.season('bn'), 'হেমন্তকাল');
    });
  });

  group('router: briefing, weather, name, fun, Bangla date, lookup', () {
    ToolCall? route(String text) => routeCommand(prepareTranscript(text).text, _morning);

    test('briefing', () {
      for (final t in ['good morning', 'Good morning Bolo!', 'shuvo shokal', 'শুভ সকাল', 'brief me', 'aajker update dao', 'আজকের আপডেট দাও']) {
        expect(route(t)?.id, Tools.briefing, reason: t);
      }
      // Other greetings stay small talk.
      expect(route('hello')?.id, Tools.chat);
      expect(route('good evening')?.id, Tools.chat);
    });

    test('weather: city and day', () {
      expect(route('dhakar weather kemon')?.args, {'city': 'dhaka', 'day': 'today'});
      expect(route('sylhete ki kal brishti hobe')?.args, {'city': 'sylhet', 'day': 'tomorrow'});
      expect(route('চট্টগ্রামে আজ কত ডিগ্রি')?.args, {'city': 'chattogram', 'day': 'today'});
      expect(route('weather in London')?.args['city'], 'london');
      expect(route('is it cold outside')?.id, Tools.weather);
      // Records and reminders that mention rain are not weather questions.
      expect(route('chhata 300 taka')?.id, isNot(Tools.weather));
      expect(route('brishti hole mone koriye dio chhata nite')?.id, isNot(Tools.weather));
      expect(route('ami thanda pani khabo'), isNull);
    });

    test('the user\'s name', () {
      expect(route('my name is Rafi Ahmed')?.args, {'action': 'set', 'name': 'Rafi Ahmed'});
      expect(route('আমার নাম রাফি')?.args, {'action': 'set', 'name': 'রাফি'});
      expect(route('amar nam ki')?.args, {'action': 'get'});
      expect(route('forget my name')?.args, {'action': 'forget'});
      // Not a name: a call, a time.
      expect(route('call me later')?.id, isNot(Tools.userName));
      expect(route('call ammu')?.id, Tools.call);
      expect(route('my name is 123'), isNot(predicate((ToolCall? c) => c?.id == Tools.userName)));
    });

    test('coin, dice, random number', () {
      expect(route('toss a coin')?.args, {'kind': 'coin'});
      expect(route('লুডুর ছক্কা ঘোরাও')?.args, {'kind': 'dice'});
      expect(route('random number between 5 and 9')?.args, {'kind': 'number', 'min': 5, 'max': 9});
      expect(route('pick a number')?.args, {'kind': 'number'});
    });

    test('Bangla date, and the normal date now includes it', () {
      expect(route('bangla tarikh koto')?.args, {'what': 'bangla_date'});
      expect(route('আজ বাংলা কত তারিখ')?.args, {'what': 'bangla_date'});
      expect(route('ajke koto tarikh')?.args, {'what': 'date'});
    });

    test('lookup: explicit questions are routed, loose ones only as a fallback', () {
      expect(route('who is Kazi Nazrul Islam')?.args, {'topic': 'Kazi Nazrul Islam'});
      expect(route('পদ্মা সেতু সম্পর্কে বলো')?.args, {'topic': 'পদ্মা সেতু'});
      expect(route('what is my name')?.id, Tools.userName);
      expect(route('what is the time')?.id, Tools.timeDate);
      expect(lookupTopic('sheikh mujibur rahman ke'), isNull);
      expect(lookupTopic('sheikh mujibur rahman ke', loose: true), 'sheikh mujibur rahman');
      expect(lookupTopic('what is your name'), isNull);
      expect(lookupTopic('what is 5 + 5'), isNull);
      expect(unknownFallback('রবীন্দ্রনাথ ঠাকুর কে')?.args, {'topic': 'রবীন্দ্রনাথ ঠাকুর'});
    });

    test('small talk: who made you, what are you doing, a story, good night', () {
      expect(route('who made you')?.args, {'kind': 'creator'});
      expect(route('ki koro')?.args, {'kind': 'doing'});
      expect(route('ekta golpo bolo')?.args, {'kind': 'story'});
      expect(route('good night')?.args, {'kind': 'bye'});
    });

    test('fixes from the v1.3 emulator run', () {
      // At 7 PM the next 8:00 is tomorrow morning: a Clock alarm.
      final wake = routeCommand('kal sokal 8 tay uthiye dio', DateTime.utc(2026, 12, 1, 13, 0));
      expect(wake?.id, Tools.setAlarm);
      expect(wake?.args['hour'], 8);
      expect(route('youtube e gaan chalao')?.args, {'query': 'bangla gaan', 'where': 'youtube'});
      expect(route('amar kaj gula dekhao')?.args, {'what': 'tasks'});
    });
  });

  group('weather and Wikipedia parsing', () {
    test('Open-Meteo response', () {
      final j = jsonDecode(
        '{"current":{"temperature_2m":23.2,"apparent_temperature":23.8,"relative_humidity_2m":54,"weather_code":0},'
        '"daily":{"weather_code":[2,61],"temperature_2m_max":[27.9,26],"temperature_2m_min":[19.2,18],"precipitation_probability_max":[0,70]}}',
      ) as Map<String, dynamic>;
      final r = parseOpenMeteo(j);
      final dhaka = cityById('dhaka')!;
      expect(describeWeather(r, dhaka, day: 'today', lang: 'bn'), 'ঢাকায় এখন ২৩°, আকাশ পরিষ্কার। আজ ১৯° থেকে ২৮°, বৃষ্টির সম্ভাবনা ০%। (সূত্র: Open-Meteo)');
      expect(describeWeather(r, dhaka, day: 'tomorrow', lang: 'en'), 'Tomorrow in Dhaka: rain, 18° to 26°, 70% chance of rain. (Source: Open-Meteo)');
      expect(() => parseOpenMeteo(const {'current': {}}), throwsFormatException);
    });

    test('a Wikipedia hit must really be about the question', () {
      const dhaka = WikiPage(title: 'ঢাকা', extract: 'ঢাকা বাংলাদেশের রাজধানী ও মহানগর বা বৃহত্তম শহর। প্রশাসনিকভাবে…', rank: 1);
      expect(pageAnswers('বাংলাদেশের রাজধানী', dhaka), isTrue, reason: 'the first sentence answers it');
      const river = WikiPage(title: 'Padma River', extract: 'The Padma is a major river in Bangladesh.', rank: 1);
      expect(pageAnswers('padma bridge', river), isFalse);
      const chittagong = WikiPage(title: 'Names of Chittagong', extract: 'The city known in English as Chittagong has had several names.', rank: 1);
      expect(pageAnswers('bangladesher rajdhani', chittagong), isFalse);
      const mujib = WikiPage(title: 'Sheikh Mujibur Rahman', extract: 'Sheikh Mujibur Rahman (17 March 1920 – 15 August 1975) was a Bangladeshi politician.', rank: 1);
      expect(pageAnswers('sheikh mujibur rahman', mujib), isTrue);
      expect(pageAnswers('mujib', mujib), isTrue);
      const disambig = WikiPage(title: 'Sundarbans (disambiguation)', extract: 'Sundarbans may refer to', disambiguation: true);
      expect(pageAnswers('sundarbans', disambig), isFalse);
    });

    test('summaries are short and read well aloud', () {
      expect(
        firstSentences('রবীন্দ্রনাথ ঠাকুর (৭ মে ১৮৬১ – ৭ আগস্ট ১৯৪১) ছিলেন বাঙালি কবি। তাকে সর্বশ্রেষ্ঠ সাহিত্যিক মনে করা হয়। তৃতীয় বাক্য।', 2),
        'রবীন্দ্রনাথ ঠাকুর ছিলেন বাঙালি কবি। তাকে সর্বশ্রেষ্ঠ সাহিত্যিক মনে করা হয়।',
      );
      expect(firstSentences('A' * 500, 2).length, lessThanOrEqualTo(361));
    });

    test('city names with Bangla and Banglish endings', () {
      expect(findCity('sylheter abohawa'), 'sylhet');
      expect(findCity('ঢাকায় বৃষ্টি'), 'dhaka');
      expect(findCity('chittagong e'), 'chattogram');
      expect(findCity('aaj brishti hobe'), isNull);
    });

    test('names', () {
      expect(normalizeUserName('  rafi   ahmed '), 'Rafi Ahmed');
      expect(normalizeUserName('রাফি'), 'রাফি');
      expect(normalizeUserName('a b c d'), isNull);
      expect(normalizeUserName('rafi123'), isNull);
    });
  });

  group('executor: consent before going online', () {
    late UserProfileStore profile;
    late ContactAliasStore aliases;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      profile = UserProfileStore(prefs);
      aliases = ContactAliasStore(prefs);
    });

    ToolExecutor executor(_FakeOnline online, {bool unlocked = true, FakeToolBridge? bridge, RecordsReader? records}) => ToolExecutor(
          bridge: bridge ?? FakeToolBridge(),
          aliases: aliases,
          unlockCheck: () async => unlocked,
          profile: profile,
          online: online,
          records: records,
          random: Random(1),
          clock: () => _morning,
        );

    test('no: nothing is sent and the setting stays off', () async {
      final online = _FakeOnline();
      final ui = _Ui(yes: false);
      final r = await executor(online).run(const ToolCall(Tools.weather, {'day': 'today'}), ui);
      expect(online.sent, isEmpty);
      expect(r.status, ToolStatus.cancelled);
      expect(r.message, contains('কিছুই পাঠানো হয়নি'));
      expect(ui.asked.single, contains('শুধু শহরের নাম যায়'));
      expect(profile.onlineAnswers, isFalse);
    });

    test('yes: allowed once, then not asked again; only the city is sent', () async {
      final online = _FakeOnline();
      final ui = _Ui();
      final r = await executor(online).run(const ToolCall(Tools.weather, {'city': 'sylhet', 'day': 'tomorrow'}), ui);
      expect(online.sent, ['weather:sylhet']);
      expect(r.status, ToolStatus.done);
      expect(r.message, contains('কাল সিলেটে বৃষ্টি'));
      expect(profile.onlineAnswers, isTrue);
      await executor(online).run(const ToolCall(Tools.weather, {}), ui);
      expect(ui.asked, hasLength(1), reason: 'consent is remembered');
      expect(online.sent.last, 'weather:dhaka', reason: 'the home city by default');
    });

    test('consent can only be given on an unlocked phone', () async {
      final online = _FakeOnline();
      final ui = _Ui();
      final r = await executor(online, unlocked: false).run(const ToolCall(Tools.lookup, {'topic': 'Padma Bridge'}, lang: 'en'), ui);
      expect(r.status, ToolStatus.needsUser);
      expect(ui.asked, isEmpty);
      expect(online.sent, isEmpty);
    });

    test('Wikipedia answer, spoken in its own language; offline is said honestly', () async {
      await profile.setOnlineAnswers(true);
      final online = _FakeOnline(answer: const WikiAnswer(title: 'Padma Bridge', text: 'The Padma Bridge is a road-rail bridge.', lang: 'en'));
      final r = await executor(online).run(const ToolCall(Tools.lookup, {'topic': 'padma bridge'}), _Ui());
      expect(online.sent, ['lookup:padma bridge'], reason: 'only the topic');
      expect(r.message, 'From Wikipedia: The Padma Bridge is a road-rail bridge.');
      expect(r.lang, 'en');
      final off = await executor(_FakeOnline(fail: OnlineFailure.offline)).run(const ToolCall(Tools.lookup, {'topic': 'x y'}), _Ui());
      expect(off.status, ToolStatus.failed);
      expect(off.message, contains('ইন্টারনেট পাচ্ছি না'));
    });

    test('nothing found on Wikipedia: the web search is offered (asked first)', () async {
      await profile.setOnlineAnswers(true);
      final bridge = FakeToolBridge({'webSearch': (_) => 'search'});
      final ui = _Ui(yes: false);
      final r = await executor(_FakeOnline(), bridge: bridge)
          .run(const ToolCall(Tools.lookup, {'topic': 'bangladesher rajdhani'}, transcript: 'bangladesher rajdhani ki'), ui);
      expect(ui.asked.single, contains('"bangladesher rajdhani ki" কি গুগলে খুঁজব'));
      expect(bridge.calls, isEmpty, reason: 'no → nothing sent');
      expect(r.status, ToolStatus.cancelled);
    });
  });

  group('executor: name, fun, briefing', () {
    late UserProfileStore profile;
    late ContactAliasStore aliases;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      profile = UserProfileStore(prefs);
      aliases = ContactAliasStore(prefs);
    });

    ToolExecutor executor({bool unlocked = true, RecordsReader? records, FakeToolBridge? bridge}) => ToolExecutor(
          bridge: bridge ?? FakeToolBridge(),
          aliases: aliases,
          unlockCheck: () async => unlocked,
          profile: profile,
          online: _FakeOnline(),
          records: records,
          random: Random(1),
          clock: () => _morning,
        );

    test('a name is saved only after the user confirms it, and used in greetings', () async {
      final no = await executor().run(const ToolCall(Tools.userName, {'action': 'set', 'name': 'Rafi'}, lang: 'en'), _Ui(yes: false));
      expect(no.status, ToolStatus.cancelled);
      expect(profile.userName, isNull);
      final ui = _Ui();
      await executor().run(const ToolCall(Tools.userName, {'action': 'set', 'name': 'Rafi'}, lang: 'en'), ui);
      expect(ui.asked.single, 'Shall I call you Rafi?');
      expect(profile.userName, 'Rafi');
      final get = await executor().run(const ToolCall(Tools.userName, {'action': 'get'}, lang: 'en'), _Ui());
      expect(get.message, 'Your name is Rafi.');
      final hi = await executor().run(const ToolCall(Tools.chat, {'kind': 'greeting'}, lang: 'en'), _Ui());
      expect(hi.message, startsWith('Good morning, Rafi!'));
    });

    test('coin, dice and numbers stay in range', () async {
      for (var i = 0; i < 20; i++) {
        final r = await executor().run(const ToolCall(Tools.fun, {'kind': 'number', 'min': 3, 'max': 5}, lang: 'en'), _Ui());
        final v = int.parse(RegExp(r': (\d+)\.$').firstMatch(r.message)!.group(1)!);
        expect(v, inInclusiveRange(3, 5));
      }
      final dice = await executor().run(const ToolCall(Tools.fun, {'kind': 'dice'}, lang: 'en'), _Ui());
      expect(dice.message, matches(RegExp(r'^I rolled a dice: [1-6]!$')));
    });

    test('briefing: records only when unlocked', () async {
      await profile.setUserName('Rafi');
      RecordsSnapshot snap() => RecordsSnapshot(
            tasks: [TaskItem(id: 't', title: 'Submit report', dueAt: _morning)],
            expenses: [Expense(id: 'e', amountPoisha: 25000, spentAt: _morning.subtract(const Duration(days: 1)))],
          );
      final open = await executor(records: () async => snap()).run(const ToolCall(Tools.briefing, {}, lang: 'en'), _Ui());
      expect(open.message, startsWith('Good morning, Rafi! Today is Tuesday, 1 December (16 Agrahayan 1433 in the Bangla calendar).'));
      expect(open.message, contains('Submit report'));
      expect(open.message, contains('Yesterday you spent'));
      final locked = await executor(unlocked: false, records: () async => snap()).run(const ToolCall(Tools.briefing, {}, lang: 'en'), _Ui());
      expect(locked.message, isNot(contains('Submit report')));
      expect(locked.message, isNot(contains('spent')));
      expect(locked.message, contains('Unlock the phone'));
    });

    test('briefing mentions a low battery, and weather only if allowed', () async {
      final bridge = FakeToolBridge({'deviceStatus': (_) => {'battery': 15, 'charging': false}});
      final r = await executor(bridge: bridge).run(const ToolCall(Tools.briefing, {}), _Ui());
      expect(r.message, contains('ব্যাটারি ১৫%'));
      expect(r.message, isNot(contains('ঢাকায় এখন')));
      await profile.setOnlineAnswers(true);
      final w = await executor(bridge: bridge).run(const ToolCall(Tools.briefing, {}), _Ui());
      expect(w.message, contains('ঢাকায় এখন ২৩°'));
      expect(w.message, isNot(contains('Open-Meteo')));
    });
  });
}
