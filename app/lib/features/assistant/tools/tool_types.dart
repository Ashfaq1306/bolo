/// Bolo's tool layer: every phone action is a registered, typed tool.
///
/// Whoever proposes an action (the on-device router today, the AI later)
/// only produces a [ToolCall]. The [ToolRegistry] checks it against the
/// tool's [ToolSpec] (known tool, argument names and types, allowed values)
/// and rejects anything malformed. Risk, unlock and confirmation rules come
/// from the spec, never from the proposer. See BOLO_ARCHITECTURE.md.
library;

/// How much harm a mistaken action could do (docs/CAPABILITY_MATRIX.md).
enum RiskLevel {
  /// Reversible, private: flashlight, volume, battery, timer, open an app.
  low,

  /// Reaches another person or another app: call, SMS, WhatsApp, email.
  communication,

  /// Money, passwords, security, deleting data. Bolo never does these.
  sensitive,
}

/// When the user must say yes before the action runs.
enum ConfirmPolicy {
  none,

  /// Ask "…, ঠিক আছে?" and accept a tap or a spoken yes.
  always,
}

enum ArgType { string, integer, boolean }

class ArgSpec {
  const ArgSpec(this.type, {this.required = false, this.allowed, this.pattern, this.min, this.max, this.maxLength = 500});
  final ArgType type;
  final bool required;

  /// For strings: the only values accepted (an enum).
  final Set<String>? allowed;

  /// For strings: the whole value must match (e.g. `month:2026-11`).
  final String? pattern;
  final int? min;
  final int? max;
  final int maxLength;
}

class ToolSpec {
  const ToolSpec({
    required this.id,
    required this.description,
    required this.risk,
    this.args = const {},
    this.confirm = ConfirmPolicy.none,
    this.needsUnlock = false,
    this.permissions = const [],
    this.needsInternet = false,
    this.timeout = const Duration(seconds: 15),
  });

  final String id;
  final String description;
  final RiskLevel risk;
  final Map<String, ArgSpec> args;
  final ConfirmPolicy confirm;

  /// Over the lock screen the user must unlock first.
  final bool needsUnlock;

  /// Android permissions or special access the tool may ask for (shown in the
  /// capability matrix; requested only when the tool runs).
  final List<String> permissions;
  final bool needsInternet;
  final Duration timeout;
}

/// A proposed action. Arguments are untrusted until [ToolRegistry.validate].
class ToolCall {
  const ToolCall(this.id, this.args, {this.lang = 'bn', this.transcript = ''});
  final String id;
  final Map<String, Object?> args;

  /// The language the user spoke ('bn' or 'en'); Bolo answers in it.
  final String lang;
  final String transcript;

  String? str(String key) {
    final v = args[key];
    return v is String && v.trim().isNotEmpty ? v.trim() : null;
  }

  int? integer(String key) => args[key] is int ? args[key] as int : null;
  bool? boolean(String key) => args[key] is bool ? args[key] as bool : null;

  ToolCall withArg(String key, Object? value) =>
      ToolCall(id, {...args, key: value}, lang: lang, transcript: transcript);

  /// Identifies "the same action" for duplicate protection.
  String get fingerprint {
    final keys = args.keys.toList()..sort();
    return '$id|${keys.map((k) => '$k=${args[k]}').join('&')}';
  }

  @override
  String toString() => 'ToolCall($id, $args, $lang)';
}

enum ToolStatus {
  /// Android confirmed it (and Bolo re-read the state where possible).
  done,

  /// Another app received the job (Clock, Maps, WhatsApp, Gmail…). For
  /// messages the user still has to tap Send there.
  handedOff,

  /// Waiting for the user (unlock, a missing detail, a permission screen).
  needsUser,

  /// Android doesn't allow it, or no app on the phone can do it.
  unsupported,
  cancelled,
  failed,
}

class ToolResult {
  const ToolResult(this.status, this.message, {this.verified = false, this.lang});

  final ToolStatus status;

  /// What Bolo says and shows, in the user's language.
  final String message;

  /// The language of [message] when it isn't the request's (a Wikipedia
  /// article only found in English); the voice uses it.
  final String? lang;

  /// True when Bolo checked the result after acting (e.g. read the volume back).
  final bool verified;

  bool get ok => status == ToolStatus.done || status == ToolStatus.handedOff;

  @override
  String toString() => 'ToolResult($status, "$message", verified: $verified)';
}

class ToolValidationError implements Exception {
  ToolValidationError(this.reason);
  final String reason;
  @override
  String toString() => 'ToolValidationError($reason)';
}

class ToolRegistry {
  ToolRegistry(Iterable<ToolSpec> specs) : _specs = {for (final s in specs) s.id: s};
  final Map<String, ToolSpec> _specs;

  Iterable<ToolSpec> get all => _specs.values;
  ToolSpec? operator [](String id) => _specs[id];

  /// Returns a clean copy of [call] or throws [ToolValidationError]:
  /// unknown tool, unknown argument, wrong type, value out of range. Missing
  /// required arguments are allowed here: the conversation asks for them.
  ToolCall validate(ToolCall call) {
    final spec = _specs[call.id];
    if (spec == null) throw ToolValidationError('unknown tool ${call.id}');
    if (spec.risk == RiskLevel.sensitive) throw ToolValidationError('sensitive tools are never executed');
    final clean = <String, Object?>{};
    for (final e in call.args.entries) {
      final a = spec.args[e.key];
      if (a == null) throw ToolValidationError('unknown argument ${e.key} for ${call.id}');
      final v = e.value;
      if (v == null) continue;
      switch (a.type) {
        case ArgType.string:
          if (v is! String) throw ToolValidationError('${e.key} must be text');
          final s = v.trim();
          if (s.isEmpty) continue;
          if (s.length > a.maxLength) throw ToolValidationError('${e.key} too long');
          if (a.allowed != null && !a.allowed!.contains(s)) throw ToolValidationError('${e.key}=$s not allowed');
          if (a.pattern != null && !RegExp(a.pattern!).hasMatch(s)) throw ToolValidationError('${e.key}=$s not allowed');
          clean[e.key] = s;
        case ArgType.integer:
          if (v is! int) throw ToolValidationError('${e.key} must be a whole number');
          if ((a.min != null && v < a.min!) || (a.max != null && v > a.max!)) {
            throw ToolValidationError('${e.key} out of range');
          }
          clean[e.key] = v;
        case ArgType.boolean:
          if (v is! bool) throw ToolValidationError('${e.key} must be true/false');
          clean[e.key] = v;
      }
    }
    return ToolCall(call.id, clean, lang: call.lang == 'en' ? 'en' : 'bn', transcript: call.transcript);
  }

  /// The first required argument still missing, if any.
  String? missingArg(ToolCall call) {
    final spec = _specs[call.id];
    if (spec == null) return null;
    for (final e in spec.args.entries) {
      if (e.value.required && call.args[e.key] == null) return e.key;
    }
    return null;
  }
}
