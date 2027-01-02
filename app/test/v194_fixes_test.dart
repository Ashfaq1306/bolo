// v1.9.4: Bolo must never do the opposite of what was said; its timers can be
// stopped; a confirmed message is sent.
import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/timers/bolo_timers.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/run_tool.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/command/transcript_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'assistant_tools_test.dart' show FakeUi;

final _start = DateTime.utc(2026, 12, 30, 9);

class _Notices implements TimerNotices {
  bool able = true;
  final live = <int>{};
  @override
  Future<bool> canRing() async => able;
  @override
  Future<bool> set(RunningTimer t, {required String title, required String body}) async => live.add(t.slot);
  @override
  Future<void> clear(RunningTimer t) async => live.remove(t.slot);
}

ToolCall? _route(String s) => routeCommand(prepareTranscript(s).text, _start);

void main() {
  setUpAll(DhakaTime.ensureInitialized);

  group('what was said', () {
    void all(String said, String tool, Map<String, Object?> args) {
      for (final s in said.split('|')) {
        test(s, () {
          final c = _route(s);
          expect(c?.id, tool);
          for (final a in args.entries) {
            expect(c!.args[a.key], a.value, reason: a.key);
          }
        });
      }
    }

    all('turn off the timer|turn off that timer|stop the timer|stop timer|cancel my timer|turn the timer off|please turn off the timer|timer off koro|timer bondho koro|timer ta bondho kore dao|টাইমার বন্ধ করো|টাইমার অফ করো|টাইমারটা বন্ধ করে দাও|টাইমার থামাও',
        Tools.timerControl, {'action': 'off'});
    all('turn off the 5 minute timer', Tools.timerControl, {'action': 'off', 'seconds': 300});
    all('timer koto baki|how much time is left on the timer|টাইমার আর কতক্ষণ বাকি|open the timer', Tools.timerControl, {'action': 'left'});
    all('pause the timer', Tools.timerControl, {'action': 'pause'});
    all('turn on a timer for 5 minutes|5 minute er timer dao|set a 5 minute timer to turn off the stove|5 minute er timer dao chula bondho korar jonno|৫ মিনিটের টাইমার চালু করো',
        Tools.setTimer, {'seconds': 300});
    all('start a timer|timer on koro', Tools.setTimer, {'seconds': null});

    all('turn off silent mode|turn off vibration|vibrate mode off|ভাইব্রেট বন্ধ করো|turn off vibrate mode|silent mode off koro', Tools.ringerMode, {'mode': 'normal'});
    all('turn on silent mode|phone silent koro', Tools.ringerMode, {'mode': 'silent'});
    all('vibrate mode on koro', Tools.ringerMode, {'mode': 'vibrate'});
    all('turn off focus mode|turn off night mode|night mode off|sleep mode off', Tools.routine, {'name': 'normal'});
    all('focus mode on', Tools.routine, {'name': 'focus'});
    all('turn off the music|music off|stop playing|gaan bondho koro', Tools.mediaControl, {'action': 'pause'});
    all('unmute|turn off mute|mute off koro|মিউট বন্ধ করো', Tools.volume, {'action': 'unmute'});
    all('mute|mute the phone', Tools.volume, {'action': 'mute'});

    all('cancel my reminder|delete my last reminder|reminder bondho koro|রিমাইন্ডার বন্ধ করো|reminder delete koro', Tools.chat, {'kind': 'reminder_off'});
    all("don't call Rahim|don't turn on the torch|don't set an alarm|alarm dio na|timer dio na|torch jalio na|অ্যালার্ম দিও না|don't send a message to Rahim|do not turn off the torch",
        Tools.chat, {'kind': 'action_negated'});

    all('send Rahim a message that I will be late', Tools.sendMessage, {'person': 'rahim', 'text': 'I will be late'});
    all("message to Rahim don't come today", Tools.sendMessage, {'person': 'rahim'});
    all('send hi to Rahim on whatsapp', Tools.sendMessage, {'person': 'rahim', 'text': 'hi', 'channel': 'whatsapp'});
    all('send message to mom on whatsapp I reached', Tools.sendMessage, {'person': 'mom', 'text': 'I reached', 'channel': 'whatsapp'});
    all('রহিমকে হোয়াটসঅ্যাপে মেসেজ দাও আমি আসছি', Tools.sendMessage, {'person': 'রহিম', 'text': 'আমি আসছি', 'channel': 'whatsapp'});
    all('send a message to Rahim|send a message to Rahim on whatsapp|rahim ke message dao|message pathao rahim ke', Tools.sendMessage, {'person': 'rahim', 'text': null});
    all('call Rahim on whatsapp|rahim ke call koro na', Tools.call, {'person': 'Rahim'});

    test('a reminder about something stays a reminder', () {
      for (final s in ['remind me to turn off the timer at 5', 'remind me to cancel the gym tomorrow at 5 pm', "remind me at 5 pm don't call Rahim"]) {
        final t = prepareTranscript(s).text;
        expect(routeCommand(t, _start), isNull, reason: s);
        expect(parseOnDevice(t, _start)['intent'], 'create_reminder', reason: s);
      }
    });
    test('"text Rahim turn off the timer" touches no timer', () {
      expect(_route('text Rahim turn off the timer')?.id, isNot(anyOf(Tools.setTimer, Tools.timerControl)));
    });
    test('stopping navigation never starts one', () => expect(_route('stop navigation')?.id, isNot(Tools.navigate)));
  });

  group('timers', () {
    late SharedPreferences prefs;
    late _Notices notices;
    late DateTime now;
    late FakeToolBridge bridge;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      notices = _Notices();
      now = _start;
      bridge = FakeToolBridge({'setTimer': (_) => 'handed_off', 'showTimers': (_) => 'opened'});
    });

    // A new executor every time, like after closing and opening Bolo.
    Future<ToolResult> say(String s) => ToolExecutor(
          bridge: bridge,
          aliases: ContactAliasStore(prefs),
          unlockCheck: () async => true,
          clock: () => now,
          timers: BoloTimers(prefs, notices, clock: () => now),
        ).run(_route(s)!, FakeUi());

    test('on, how long, off', () async {
      expect((await say('set a timer for 5 minutes')).ok, isTrue);
      expect(notices.live, hasLength(1));
      expect(bridge.calls, isEmpty, reason: 'not in the Clock app');
      now = now.add(const Duration(minutes: 2));
      expect((await say('how much time is left on the timer')).message, contains('3 minutes'));
      final off = await say('turn off the timer');
      expect((off.status, off.verified), (ToolStatus.done, true));
      expect(notices.live, isEmpty);
      expect((await say('turn off the timer')).message, contains('no timer running'));
    });

    test('a ringing timer can be stopped; an old one is forgotten', () async {
      await say('set a timer for 5 minutes');
      now = now.add(const Duration(minutes: 5, seconds: 20));
      expect((await say('stop the timer')).message, startsWith('Stopped'));
      expect(notices.live, isEmpty);
      await say('set a timer for 5 minutes');
      now = now.add(const Duration(hours: 1));
      expect((await say('stop the timer')).message, contains('no timer running'));
    });

    test('of two timers the named one stops; "the timer" stops both', () async {
      await say('set a timer for 5 minutes');
      await say('set a timer for 10 minutes');
      await say('turn off the 5 minute timer');
      expect(notices.live, hasLength(1));
      expect((await say('turn off the 5 minute timer')).message, contains('no 5 minutes timer'));
      expect(notices.live, hasLength(1));
      await say('set a timer for 7 minutes');
      expect((await say('timer off')).message, contains('2 timers'));
      expect(notices.live, isEmpty);
    });

    test('when Bolo could not ring, the Clock app is used and that is said', () async {
      notices.able = false;
      await say('set a timer for 5 minutes');
      expect(bridge.calls.single, startsWith('setTimer:seconds=300'));
      final off = await say('turn off the timer');
      expect(off.message, contains('Clock app'));
      expect(bridge.calls.last, 'showTimers');
    });
  });

  group('sending', () {
    Future<(ToolResult, FakeToolBridge)> send(String? status, {bool yes = true}) async {
      SharedPreferences.setMockInitialValues({});
      final b = FakeToolBridge({'whatsappInstalled': (_) => true, 'composeWhatsapp': (_) => 'opened', 'pressSend': (_) => status});
      final r = await ToolExecutor(bridge: b, aliases: ContactAliasStore(await SharedPreferences.getInstance()), unlockCheck: () async => true).run(
        const ToolCall(Tools.sendMessage, {'person': 'rahim', 'text': 'I am late', 'channel': 'whatsapp'}, lang: 'en'),
        FakeUi(contact: const ContactChoice(name: 'Rahim Bhai', phone: '01712345678'), confirmAnswer: yes),
      );
      return (r, b);
    }

    test('after "yes" it is sent, once, to the confirmed person with the confirmed words', () async {
      final (r, b) = await send('sent');
      expect(b.calls.where((c) => c.startsWith('pressSend')), ['pressSend:channel=whatsapp,text=I am late,name=Rahim Bhai,number=01712345678']);
      // v1.9.5: says what was seen, never that it was delivered.
      expect(r.message, 'I pressed Send. Your message to Rahim Bhai is now in the WhatsApp chat.');
    });
    test('after "no" nothing is opened or pressed', () async {
      final (r, b) = await send('sent', yes: false);
      expect(r.status, ToolStatus.cancelled);
      expect(b.calls.where((c) => c.startsWith('pressSend') || c.startsWith('compose')), isEmpty);
    });
    test('"sent" is said only when it was', () async {
      for (final s in ['unsure', 'needs_access', 'other_chat', 'no_text', 'stopped', null]) {
        expect((await send(s)).$1.message, isNot(contains('is now in')), reason: '$s');
      }
      expect((await send('needs_access')).$1.message, contains('Screen control'));
      expect((await send('other_chat')).$1.message, contains('Tap Send'));
    });
    test('the user pressed Send first: not "ready to send", and not "I pressed" (v1.9.6)', () async {
      final (r, b) = await send('already_sent');
      expect(r.message, 'Your message to Rahim Bhai is already in the WhatsApp chat. I didn\'t press Send.');
      expect(r.message, isNot(contains('deliver')));
      expect(b.calls.where((c) => c.startsWith('pressSend')), hasLength(1));
      final gone = (await send('no_text')).$1;
      expect(gone.message, allOf(contains('check there'), isNot(contains('is ready')), isNot(contains('Tap Send'))));
      expect(gone.verified, isFalse);
    });
  });

  test('yes and no are whole words', () {
    for (final s in ['হ্যাঁ', 'হ্যাঁ পাঠাও', 'yes', 'ok send', 'জি', 'pathao']) {
      expect(yesNo(s), isTrue, reason: s);
    }
    for (final s in ['না', 'হ্যাঁ না থাক', 'no', 'ok no wait', "don't send"]) {
      expect(yesNo(s), isFalse, reason: s);
    }
    for (final s in ['হাসান', 'হাত', 'জিনিস', 'what']) {
      expect(yesNo(s), isNull, reason: s);
    }
  });
}
