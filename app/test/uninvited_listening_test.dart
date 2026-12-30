// Bolo's microphone must never open by itself (docs/37).
import 'dart:async';

import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/features/assistant/assistant_settings.dart';
import 'package:bolo_app/features/assistant/device_bridge.dart';
import 'package:bolo_app/features/command/capture_controller.dart';
import 'package:bolo_app/features/voice/speech_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Speech implements SpeechService {
  final _c = StreamController<SpeechState>.broadcast();
  Completer<bool>? gate;
  int inits = 0, starts = 0;
  @override
  Stream<SpeechState> get states => _c.stream;
  @override
  SpeechFailure? get initFailure => null;
  @override
  Future<bool> init() async {
    inits++;
    return gate == null ? true : gate!.future;
  }

  @override
  Future<void> start({required String localeId}) async => starts++;
  @override
  Future<void> cancel() async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late _Speech speech;
  late FakeDeviceBridge device;
  late ProviderContainer c;

  setUp(() async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SharedPreferences.setMockInitialValues({'assistant.handsFree': true});
    final prefs = await SharedPreferences.getInstance();
    speech = _Speech();
    device = FakeDeviceBridge();
    c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      speechServiceProvider.overrideWithValue(speech),
      deviceBridgeProvider.overrideWithValue(device),
      registeredUidProvider.overrideWithValue(null),
    ]);
  });
  tearDown(() {
    c.dispose();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  void leave() => binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

  test('a reply that ends after the user left does not open the microphone', () async {
    leave();
    await c.read(captureControllerProvider.notifier).toggleListening(followUp: true);
    expect(speech.starts, 0);
    expect(c.read(captureControllerProvider).phase, CapturePhase.idle);
  });

  test('leaving while the recognizer is being prepared: it never opens', () async {
    speech.gate = Completer<bool>();
    final starting = c.read(captureControllerProvider.notifier).toggleListening();
    await Future<void>.delayed(Duration.zero);
    expect(speech.inits, 1);
    leave();
    speech.gate!.complete(true);
    await starting;
    expect(speech.starts, 0);
    expect(c.read(captureControllerProvider).phase, CapturePhase.idle);
  });

  test('on screen it still listens, also behind a permission dialog', () async {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await c.read(captureControllerProvider.notifier).toggleListening();
    expect(speech.starts, 1);
  });

  test('the emergency stop keeps the microphone off and says so', () async {
    device.stopped = true;
    await c.read(captureControllerProvider.notifier).toggleListening();
    expect(speech.inits, 0);
    expect(speech.starts, 0);
    expect(c.read(captureControllerProvider).message, CaptureMessage.micStopped);
  });

  test('"Stop listening" on the notification stays off when Bolo is opened again', () async {
    device.handsFreeOff = true;
    await c.read(wakeSyncProvider)();
    expect(c.read(handsFreeProvider), isFalse);
    expect(device.calls.where((x) => x.startsWith('wakeStart')), isEmpty);
    // Switched on again later: it works, the old "Stop" is used up.
    await c.read(handsFreeProvider.notifier).set(true);
    await c.read(wakeSyncProvider)();
    expect(device.calls, contains('wakeStart:bolo'));
  });

  test('the call is never the bare name', () {
    expect(wakeCall('Bolo', 'en'), 'Hey Bolo');
    expect(wakeCall('বলো', 'bn'), 'হেই বলো');
    expect(wakeCall('Hey Mina', 'en'), 'Hey Mina');
  });
}
