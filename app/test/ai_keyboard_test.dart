import 'dart:convert';

import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/communication/ai_bridge.dart';
import 'package:bolo_app/features/communication/ai_keyboard_screen.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An in-memory stand-in for AiChannel.kt.
class FakeNative {
  final calls = <MethodCall>[];
  final settings = <String, Object?>{
    'serverUrl': '',
    'hasToken': false,
    'stopped': false,
    'voiceLanguage': 'auto',
    'outputScript': 'native',
    'voiceMode': 'dictate',
    'translateTarget': 'en',
    'smartPunctuation': false,
    'onDeviceFallback': true,
    'replyAssist': false,
    'memoryEnabled': true,
    'memoryRetentionDays': 7,
    'privateApps': <String>['com.bKash.customerapp'],
    'profile': '{}',
    'contacts': '[]',
  };
  var memory = <Map<String, Object?>>[
    {'key': 'com.whatsapp|ammu', 'title': 'Ammu', 'count': 4, 'isGroup': false, 'last': 1},
  ];
  Map<String, Object?> health = {'ok': false, 'error': 'unreachable'};
  String? token;

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    final args = (call.arguments as Map?)?.cast<String, Object?>() ?? {};
    switch (call.method) {
      case 'getSettings':
        return settings;
      case 'status':
        return {
          'keyboardEnabled': true,
          'keyboardSelected': false,
          'notificationAccess': false,
          'microphone': true,
          'serverConfigured': token != null,
          'stopped': settings['stopped'],
        };
      case 'update':
        if (args['forgetServer'] == true) {
          settings['serverUrl'] = '';
          token = null;
        }
        args.forEach((k, v) {
          if (k != 'forgetServer') settings[k] = v;
        });
        return settings;
      case 'pair':
        settings['serverUrl'] = args['url'];
        if (args['token'] != null) token = args['token'] as String;
        settings['hasToken'] = token != null;
        return health;
      case 'testServer':
        return health;
      case 'setStopped':
        settings['stopped'] = args['stopped'];
        return settings;
      case 'memorySummary':
        return memory;
      case 'deleteMemory':
        final key = args['key'];
        memory = key == null ? [] : memory.where((m) => m['key'] != key).toList();
        return true;
      default:
        return null;
    }
  }
}

void main() {
  late FakeNative native;
  late FakeDeviceBridge device;
  late SharedPreferences prefs;
  const channel = MethodChannel('bolo/ai');

  setUp(() async {
    native = FakeNative();
    device = FakeDeviceBridge();
    SharedPreferences.setMockInitialValues({'assistant.handsFree': true});
    prefs = await SharedPreferences.getInstance();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, native.handle);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> pump(WidgetTester tester, {String lang = 'en'}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        deviceBridgeProvider.overrideWithValue(device),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(
        theme: BoloTheme.dark(),
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AiKeyboardScreen(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
  Future<void> scrollTo(WidgetTester tester, Finder target, {double delta = 300}) async {
    await tester.scrollUntilVisible(target, delta, scrollable: list);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  Iterable<MethodCall> callsTo(String method) => native.calls.where((c) => c.method == method);

  testWidgets('shows setup steps and the unpaired state', (tester) async {
    await pump(tester);
    expect(find.text('AI keyboard & replies'), findsOneWidget);
    expect(find.text('Not paired yet'), findsOneWidget);
    expect(find.text('Turn on Bolo keyboard'), findsOneWidget);
    // Step 1 is done (no Open button), step 2 still needs the user.
    expect(find.widgetWithText(OutlinedButton, 'Open'), findsOneWidget);
  });

  testWidgets('pairing sends url and token, then explains an unreachable PC', (tester) async {
    await pump(tester);
    await tester.enterText(find.byKey(const Key('ai-url')), '192.168.0.10:8765');
    await tester.enterText(find.byKey(const Key('ai-token')), 'secret-token');
    await tester.tap(find.byKey(const Key('ai-pair')));
    await tester.pumpAndSettle();
    final pair = callsTo('pair').single;
    expect(pair.arguments, {'url': '192.168.0.10:8765', 'token': 'secret-token'});
    expect(find.textContaining("Can't reach the PC"), findsOneWidget);
    // The token field is cleared after pairing and the token is never shown.
    expect(find.text('secret-token'), findsNothing);
  });

  testWidgets('a healthy server shows the GPU and the model', (tester) async {
    native.health = {
      'ok': true, 'sttLoaded': true, 'sttDevice': 'cuda',
      'llmReachable': true, 'llmModel': 'qwen3.5:4b', 'llmModelAvailable': false,
    };
    await pump(tester);
    await tester.enterText(find.byKey(const Key('ai-url')), 'http://10.0.0.2:8765');
    await tester.enterText(find.byKey(const Key('ai-token')), 't');
    await tester.tap(find.byKey(const Key('ai-pair')));
    await tester.pumpAndSettle();
    final line = tester.widget<Text>(find.byKey(const Key('ai-server-line'))).data!;
    expect(line, contains('ready on CUDA'));
    expect(line, contains('ollama pull qwen3.5:4b'));
  });

  testWidgets('emergency stop turns everything off and can be undone', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('ai-stop')));
    await tester.pumpAndSettle();
    expect(callsTo('setStopped').single.arguments, {'stopped': true});
    expect(find.textContaining('AI is stopped'), findsOneWidget);
    // Reply help can't be switched on while stopped.
    await scrollTo(tester, find.byKey(const Key('ai-replies')));
    final replies = tester.widget<SwitchListTile>(find.byKey(const Key('ai-replies')));
    expect(replies.onChanged, isNull);
    await scrollTo(tester, find.byKey(const Key('ai-resume')), delta: -300);
    await tester.tap(find.byKey(const Key('ai-resume')));
    await tester.pumpAndSettle();
    expect(native.settings['stopped'], false);
    // Hands-free was on before the stop: it is on again, as its switch says.
    expect(device.calls, contains('wakeStart:bolo'));
  });

  testWidgets('adding an excluded contact saves it and forgets its memory', (tester) async {
    await pump(tester);
    await scrollTo(tester, find.byKey(const Key('ai-add-contact')));
    await tester.tap(find.byKey(const Key('ai-add-contact')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('ai-contact-name')), 'Ammu');
    await tester.tap(find.byKey(const Key('ai-contact-excluded')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-contact-save')));
    await tester.pumpAndSettle();
    final saved = jsonDecode(native.settings['contacts'] as String) as List;
    expect(saved, [
      {'name': 'Ammu', 'excluded': true},
    ]);
    expect(callsTo('deleteMemory').single.arguments, {'key': 'com.whatsapp|ammu'});
  });

  testWidgets('delete all memory', (tester) async {
    await pump(tester);
    await scrollTo(tester, find.byKey(const Key('ai-delete-memory')));
    expect(find.text('Ammu'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ai-delete-memory')));
    await tester.pumpAndSettle();
    expect(callsTo('deleteMemory').single.arguments, {'key': null});
    expect(find.text('Nothing remembered.'), findsOneWidget);
  });

  testWidgets('writing style is saved as JSON', (tester) async {
    await pump(tester);
    final style = find.widgetWithText(TextField, 'How you write (e.g. short and friendly, Banglish with friends)');
    await scrollTo(tester, style);
    await tester.enterText(style, 'short, warm');
    await scrollTo(tester, find.byKey(const Key('ai-save-style')));
    await tester.tap(find.byKey(const Key('ai-save-style')));
    await tester.pumpAndSettle();
    final profile = jsonDecode(native.settings['profile'] as String) as Map;
    expect(profile['style'], 'short, warm');
  });

  testWidgets('renders in Bangla', (tester) async {
    await pump(tester, lang: 'bn');
    expect(find.text('AI কিবোর্ড ও রিপ্লাই'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('contact list JSON round trip drops blanks and bad input', () {
    final list = ContactPref.listFromJson('[{"name":"Rahim","tone":"casual"},{"name":" "},42]');
    expect(list.single.tone, 'casual');
    expect(ContactPref.listFromJson('not json'), isEmpty);
    expect(jsonDecode(ContactPref.listToJson(list)), [
      {'name': 'Rahim', 'tone': 'casual'},
    ]);
    expect(WritingProfile.fromJson('{"style":"x"}').style, 'x');
    expect(WritingProfile.fromJson('broken').style, '');
  });

  test('bridge survives a missing native side', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    const bridge = AiBridge();
    expect((await bridge.settings())['error'], 'unsupported');
    expect(await bridge.memory(), isEmpty);
  });
}
