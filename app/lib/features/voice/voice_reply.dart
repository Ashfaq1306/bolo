import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// How one spoken reply ended.
enum VoiceOutcome {
  /// Played to the end.
  spoken,

  /// Stopped, or replaced by a newer reply. Whoever stopped it decides what
  /// happens next: the caller must not carry on (e.g. open the microphone).
  interrupted,

  /// Nothing was heard; see [VoiceReplyService.problem].
  failed,
}

/// Why the last reply could not be heard. The text is always on screen.
enum VoiceProblem {
  /// No speech engine on this phone has a voice for the language.
  noVoice,

  /// There is a voice, but the engine reported an error or stayed silent.
  playbackFailed,
}

/// Bolo talks back using the phone's own text-to-speech engine. Bolo sends the
/// text to no server and needs no permission. Bangla voice quality and
/// availability depend on the phone (Google TTS usually ships "bn-BD"/"bn-IN").
abstract class VoiceReplyService {
  /// True while Bolo is speaking (the face's mouth animates).
  ValueListenable<bool> get speaking;

  /// Why the last reply was silent; null when it was heard.
  ValueListenable<VoiceProblem?> get problem;

  /// Technical events for the Voice check report. Never what was said.
  List<String> get events;

  /// Whether a voice exists for this app language ('bn' or 'en').
  Future<bool> isAvailable(String languageCode);

  /// Completes when Bolo has finished talking, so the assistant can say
  /// "Yes?" and only then start listening (it must not hear itself).
  Future<VoiceOutcome> speak(String text, {required String languageCode});
  Future<void> stop();
}

/// One request to the engine: when it started and how it ended.
class _Utterance {
  final started = Completer<void>();

  /// null: finished. Otherwise a short technical reason.
  final ended = Completer<String?>();
  void end([String? error]) {
    if (!ended.isCompleted) ended.complete(error);
  }
}

class DeviceVoiceReplyService implements VoiceReplyService {
  DeviceVoiceReplyService({
    this.startTimeout = const Duration(seconds: 8),
    this.callTimeout = const Duration(seconds: 10),
    this.retryAfter = const Duration(seconds: 30),
    this.focus,
  }) {
    _tts.setStartHandler(() {
      final u = _current;
      if (u == null || u.started.isCompleted) return;
      _log('playback started');
      _speaking.value = true;
      u.started.complete();
    });
    // Android's callbacks don't say which reply they belong to. One that ends
    // before the current reply started is the previous reply's: ignored.
    _tts.setCompletionHandler(() {
      if (_current?.started.isCompleted ?? false) _current!.end();
    });
    _tts.setCancelHandler(() {
      if (_current?.started.isCompleted ?? false) _current!.end('cancelled');
    });
    _tts.setErrorHandler((e) => _current?.end('$e'));
  }

  /// Asks for the sound before a reply and gives it back after it. The
  /// plugin's own `focus: true` never gives it back after an engine error
  /// (flutter_tts 4.2.5), which would leave the user's music turned down.
  final Future<void> Function(bool on)? focus;
  bool _hasFocus = false;

  Future<void> _setFocus(bool on) async {
    if (focus == null || on == _hasFocus) return;
    _hasFocus = on;
    await _call('sound focus', () async => focus!(on));
  }

  /// How long an accepted reply may take to make its first sound.
  final Duration startTimeout;

  /// How long one engine call may take (the first waits for the engine to start).
  final Duration callTimeout;

  /// "No voice" is believed only this long: the user may install one.
  final Duration retryAfter;

  static const _googleEngine = 'com.google.android.tts';

  // Plugin note: `awaitSpeakCompletion` stays off. With it, flutter_tts 4.2.5
  // never completes speak() after an error, which froze the conversation.
  final _tts = FlutterTts();
  final _speaking = ValueNotifier(false);
  final _problem = ValueNotifier<VoiceProblem?>(null);
  final _events = <String>[];

  /// The engine in use; null: the phone's default one.
  String? _engine;

  /// What last worked for a language. The next reply uses it at once
  /// instead of asking every engine again (v1.9.3: replies came late).
  final _worked = <String, ({String? engine, String locale, Map<String, String>? voice})>{};

  /// A voice on the phone for a language, looked up while nobody waits.
  final _local = <String, Map<String, String>?>{};

  /// With a voice on the phone to fall back on, an engine gets only this long
  /// to make a sound (an online voice without internet stays silent).
  static const _impatient = Duration(seconds: 3);
  final _noVoiceAt = <String, DateTime>{};
  _Utterance? _current;

  /// Bumped by every speak() and stop(): older work sees it and gives up.
  int _turn = 0;

  /// Engine searches run one at a time.
  Future<void> _search = Future.value();
  bool _missing = false;

  @override
  ValueListenable<bool> get speaking => _speaking;
  @override
  ValueListenable<VoiceProblem?> get problem => _problem;
  @override
  List<String> get events => List.unmodifiable(_events);

  /// Events and codes only: never the reply, not even a part of it.
  void _log(String event) {
    debugPrint('Bolo voice: $event');
    final t = DateTime.now().toIso8601String().substring(11, 19);
    _events.add('$t $event');
    if (_events.length > 30) _events.removeAt(0);
  }

  /// One engine call; null when it failed (logged) or took too long.
  Future<Object?> _call(String name, Future<Object?> Function() run) async {
    try {
      return await run().timeout(callTimeout);
    } on MissingPluginException {
      _missing = true; // not Android
      return null;
    } on TimeoutException {
      _log('$name: no answer from the engine');
      return null;
    } catch (e) {
      _log('$name failed: ${e is PlatformException ? e.message ?? e.code : e.runtimeType}');
      return null;
    }
  }

  static bool _ok(Object? r) => r == true || r == 1;

  /// The language's best locale in the engine in use, or null.
  Future<String?> _findLocale(String languageCode) async {
    for (final c in languageCode == 'bn' ? const ['bn-BD', 'bn-IN', 'bn'] : const ['en-US', 'en-GB', 'en-IN']) {
      if (_ok(await _call('language check', () => _tts.isLanguageAvailable(c)))) return c;
      if (_missing) return null;
    }
    return null;
  }

  Future<bool> _start(String engine) async {
    _log('engine starting: $engine');
    final ok = _ok(await _call('engine start', () async {
      await _tts.setEngine(engine);
      return true;
    }));
    // A request the plugin had parked must not be spoken by the new engine.
    await _call('stop', _tts.stop);
    _log(ok ? 'engine ready: $engine' : 'engine did not start: $engine');
    if (ok) _engine = engine;
    return ok;
  }

  /// Engines to try: what worked last, the one in use, the phone's default,
  /// Google's (it has Bangla; some makers' own engines don't), then others.
  Future<List<String?>> _engines(String languageCode) async {
    final installed = [for (final e in (await _call('engine list', () => _tts.getEngines)) as List? ?? const []) '$e'];
    final byDefault = await _call('default engine', () => _tts.getDefaultEngine) as String?;
    return <String?>{
      if (_worked[languageCode] case final w?) w.engine,
      _engine ?? byDefault,
      if (installed.contains(byDefault)) byDefault,
      if (installed.contains(_googleEngine)) _googleEngine,
      ...installed,
    }.toList();
  }

  /// Makes [engine] ready and finds the language in it. An engine that is
  /// already in use but no longer answers (updated or killed by Android, or
  /// it failed to start) is started again once.
  Future<String?> _prepare(String? engine, String? byDefault, String languageCode) async {
    if (engine == null || engine == (_engine ?? byDefault)) {
      final found = await _findLocale(languageCode);
      if (found != null || engine == null || _missing) return found;
      // It answers for the other language: it works, it just lacks this one.
      if (await _findLocale(languageCode == 'bn' ? 'en' : 'bn') != null) return null;
    }
    return await _start(engine) ? _findLocale(languageCode) : null;
  }

  bool _knownMissing(String languageCode) {
    final at = _noVoiceAt[languageCode];
    return at != null && DateTime.now().difference(at) < retryAfter;
  }

  /// Runs [use] with each engine that has the language until it returns
  /// true. Returns whether any engine had the language.
  Future<bool> _withEngines(String languageCode, Future<bool> Function(String locale) use) async {
    if (_knownMissing(languageCode)) return false;
    final before = _search;
    final done = Completer<void>();
    _search = done.future;
    await before;
    try {
      var any = false;
      final byDefault = await _call('default engine', () => _tts.getDefaultEngine) as String?;
      if (_missing) return false;
      for (final engine in await _engines(languageCode)) {
        final locale = await _prepare(engine, byDefault, languageCode);
        if (locale == null) {
          _log('no $languageCode voice in ${engine ?? 'the default engine'}');
          continue;
        }
        any = true;
        if (await use(locale)) {
          // [use] may have found that only a certain voice works.
          final w = _worked[languageCode];
          if (w == null || w.engine != engine || w.locale != locale) _worked[languageCode] = (engine: engine, locale: locale, voice: _usedVoice);
          break;
        }
      }
      if (any) {
        _noVoiceAt.remove(languageCode);
      } else {
        _noVoiceAt[languageCode] = DateTime.now();
      }
      return any;
    } finally {
      done.complete();
    }
  }

  @override
  Future<bool> isAvailable(String languageCode) async {
    // Never switch engines under a reply that is being spoken.
    if (_speaking.value) return await _findLocale(languageCode) != null;
    // Also Bolo's warm-up: afterwards the first reply starts without a search.
    _usedVoice = null;
    final any = await _withEngines(languageCode, (_) async => true);
    if (any && !_local.containsKey(languageCode)) _local[languageCode] = await _localVoice(languageCode);
    return any;
  }

  @override
  Future<VoiceOutcome> speak(String text, {required String languageCode}) async {
    final turn = _turn + 1;
    try {
      return await _speak(text, languageCode);
    } finally {
      // A newer reply keeps the sound it has already asked for.
      if (turn == _turn) await _setFocus(false);
    }
  }

  Future<VoiceOutcome> _speak(String text, String languageCode) async {
    final turn = ++_turn;
    _interrupt();
    if (text.trim().isEmpty) return VoiceOutcome.spoken;
    _problem.value = null;
    _log('request: $languageCode, ${text.length} characters');
    await _call('stop', _tts.stop);

    VoiceOutcome? outcome;
    final known = _worked[languageCode];
    if (known != null && (known.engine == _engine || _engine == null)) {
      outcome = await _utter(text, known.locale, known.voice, turn, languageCode);
      if (outcome != VoiceOutcome.failed) return outcome;
      _worked.remove(languageCode); // it no longer works: search again
    }
    // Never read Bangla text with an English voice: it sounds like nonsense.
    final any = await _withEngines(languageCode, (locale) async {
      // First the engine's own choice of voice. If that stays silent (often an
      // online voice, or one that isn't downloaded), a voice on the phone.
      _usedVoice = null;
      outcome = await _utter(text, locale, null, turn, languageCode);
      if (outcome == VoiceOutcome.failed) {
        final voice = await _localVoice(languageCode);
        if (voice != null) {
          _usedVoice = voice;
          outcome = await _utter(text, voice['locale']!, voice, turn, languageCode);
        }
      }
      return outcome != VoiceOutcome.failed;
    });
    if (turn != _turn) return VoiceOutcome.interrupted;
    if (outcome != null && outcome != VoiceOutcome.failed) return outcome!;
    if (!_missing) {
      _problem.value = any ? VoiceProblem.playbackFailed : VoiceProblem.noVoice;
      _log('reply not spoken: ${_problem.value!.name}');
    }
    return VoiceOutcome.failed;
  }

  /// A voice for the language that is on the phone and needs no internet.
  Future<Map<String, String>?> _localVoice(String languageCode) async {
    final all = await _call('voice list', () => _tts.getVoices);
    if (all is! List) return null;
    const quality = ['very high', 'high', 'normal'];
    int rank(Map<Object?, Object?> v) {
      final i = quality.indexOf('${v['quality']}');
      return i < 0 ? quality.length : i;
    }

    final local = [
      for (final v in all.whereType<Map<Object?, Object?>>())
        if ('${v['locale']}'.toLowerCase().split(RegExp('[-_]')).first == languageCode &&
            v['network_required'] != '1' &&
            !'${v['features']}'.contains('notInstalled'))
          v,
    ]..sort((a, b) => rank(a).compareTo(rank(b)));
    return local.isEmpty ? null : {'name': '${local.first['name']}', 'locale': '${local.first['locale']}'};
  }

  /// The voice the last search ended with; null: the engine's own choice.
  Map<String, String>? _usedVoice;

  Future<VoiceOutcome> _utter(String text, String locale, Map<String, String>? voice, int turn, String languageCode) async {
    bool old() => turn != _turn;
    if (old()) return VoiceOutcome.interrupted;
    final asked = Stopwatch()..start();
    // Sent together: the engine takes them in this order.
    final setUp = await Future.wait([
      _call('set language', () => _tts.setLanguage(locale)),
      _call('set rate', () => _tts.setSpeechRate(0.5)),
      _call('set pitch', () => _tts.setPitch(1.18)), // a little higher: a cute robot voice
    ]);
    final set = _ok(setUp.first);
    if (old()) return VoiceOutcome.interrupted;
    if (!set) {
      _log('language refused: $locale');
      return VoiceOutcome.failed;
    }
    if (voice != null) await _call('set voice', () => _tts.setVoice(voice));
    if (old()) return VoiceOutcome.interrupted;

    await _setFocus(true);
    if (old()) return VoiceOutcome.interrupted;

    final u = _current = _Utterance();
    _log('speak: $locale, ${voice == null ? 'engine\'s voice' : 'voice on the phone'}');
    // Not awaited: when Android refuses, the plugin never answers.
    unawaited(_tts.speak(text).then((r) {
      if (!_ok(r)) u.end('rejected');
    }, onError: (Object e) => u.end('rejected: ${e.runtimeType}')));

    final patience = voice == null && _local[languageCode] != null && _impatient < startTimeout ? _impatient : startTimeout;
    var error = await Future.any<String?>([u.started.future.then((_) => null), u.ended.future])
        .timeout(patience, onTimeout: () => 'no sound after ${patience.inSeconds} s');
    if (error == null) {
      _log('first sound after ${asked.elapsedMilliseconds} ms');
      final clock = Stopwatch()..start();
      final limit = Duration(seconds: 15, milliseconds: 200 * text.length);
      error = await u.ended.future.timeout(limit, onTimeout: () => 'did not finish');
      _log('${error ?? 'playback completed'} after ${clock.elapsedMilliseconds} ms');
      if (identical(_current, u)) _finish();
      if (old() || error == 'cancelled') return VoiceOutcome.interrupted;
      if (error == null) return VoiceOutcome.spoken;
      // Part of it was heard: don't start again from the beginning.
      if (error == 'did not finish') await _call('stop', _tts.stop);
      _problem.value = VoiceProblem.playbackFailed;
      return VoiceOutcome.spoken;
    }
    if (identical(_current, u)) _finish();
    if (old()) return VoiceOutcome.interrupted;
    _log('playback failed: $error');
    await _call('stop', _tts.stop);
    return VoiceOutcome.failed;
  }

  void _finish() {
    _current = null;
    _speaking.value = false;
  }

  void _interrupt() {
    final u = _current;
    if (u == null) return;
    _log('interrupted');
    _finish();
    u.end('cancelled');
  }

  @override
  Future<void> stop() async {
    _turn++;
    _interrupt();
    await _call('stop', _tts.stop);
    await _setFocus(false);
  }

  void dispose() {
    _log('disposed');
    unawaited(stop());
  }
}

/// Silent implementation for tests.
class SilentVoiceReplyService implements VoiceReplyService {
  final spoken = <String>[];
  @override
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  @override
  final ValueNotifier<VoiceProblem?> problem = ValueNotifier(null);
  @override
  List<String> get events => const [];

  /// What the next replies end with.
  VoiceOutcome outcome = VoiceOutcome.spoken;
  @override
  Future<bool> isAvailable(String languageCode) async => true;
  @override
  Future<VoiceOutcome> speak(String text, {required String languageCode}) async {
    spoken.add(text);
    return outcome;
  }

  @override
  Future<void> stop() async {}
}
