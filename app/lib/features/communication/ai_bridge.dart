import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Talks to the native AI keyboard / reply assistant ("bolo/ai" channel, AiChannel.kt).
/// Native code owns these settings: the keyboard and the notification listener run
/// without Flutter. The pairing token is write-only (never read back).
class AiBridge {
  const AiBridge([this._channel = const MethodChannel('bolo/ai')]);

  final MethodChannel _channel;

  Future<Map<String, dynamic>> _map(String method, [Object? args]) async {
    try {
      final raw = await _channel.invokeMethod<Object?>(method, args);
      return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    } on PlatformException {
      return {'ok': false, 'error': 'platform'};
    } on MissingPluginException {
      return {'ok': false, 'error': 'unsupported'};
    }
  }

  Future<void> _void(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on PlatformException {
      // Settings screens can be missing on some phones; nothing else to do.
    } on MissingPluginException {
      // Not on Android.
    }
  }

  Future<Map<String, dynamic>> settings() => _map('getSettings');
  Future<Map<String, dynamic>> status() => _map('status');
  Future<Map<String, dynamic>> update(Map<String, Object?> values) => _map('update', values);
  Future<Map<String, dynamic>> pair(String url, String? token) => _map('pair', {'url': url, 'token': token});
  Future<Map<String, dynamic>> test() => _map('testServer');
  Future<Map<String, dynamic>> setStopped(bool stopped) => _map('setStopped', {'stopped': stopped});
  Future<void> openKeyboardSettings() => _void('openKeyboardSettings');
  Future<void> showKeyboardPicker() => _void('showKeyboardPicker');
  Future<void> openNotificationAccess() => _void('openNotificationAccess');

  Future<List<MemoryChat>> memory() async {
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('memorySummary') ?? const [];
      return [for (final m in raw.whereType<Map>()) MemoryChat.fromMap(Map<String, dynamic>.from(m))];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<void> deleteMemory([String? key]) async {
    try {
      await _channel.invokeMethod<bool>('deleteMemory', {'key': key});
    } on PlatformException {
      // Reported by the empty list on the next refresh.
    } on MissingPluginException {
      // Not on Android.
    }
  }
}

final aiBridgeProvider = Provider<AiBridge>((ref) => const AiBridge());

/// One remembered chat (titles and counts only; message text stays native).
class MemoryChat {
  const MemoryChat({required this.key, required this.title, required this.count, required this.isGroup, required this.last});

  factory MemoryChat.fromMap(Map<String, dynamic> m) => MemoryChat(
        key: m['key'] as String? ?? '',
        title: m['title'] as String? ?? '',
        count: (m['count'] as num?)?.toInt() ?? 0,
        isGroup: m['isGroup'] == true,
        last: (m['last'] as num?)?.toInt() ?? 0,
      );

  final String key;
  final String title;
  final int count;
  final bool isGroup;
  final int last;
}

/// The user's own writing profile.
class WritingProfile {
  const WritingProfile({this.name = '', this.style = '', this.personality = '', this.instructions = ''});

  factory WritingProfile.fromJson(String? raw) {
    final m = _decodeMap(raw);
    return WritingProfile(
      name: m['name'] as String? ?? '',
      style: m['style'] as String? ?? '',
      personality: m['personality'] as String? ?? '',
      instructions: m['instructions'] as String? ?? '',
    );
  }

  final String name, style, personality, instructions;

  String toJson() => jsonEncode({
        'name': name.trim(),
        'style': style.trim(),
        'personality': personality.trim(),
        'instructions': instructions.trim(),
      });
}

/// How to write to one person, or that they are excluded from reply help.
class ContactPref {
  const ContactPref({
    required this.name,
    this.relationship = '',
    this.tone = '',
    this.language = '',
    this.notes = '',
    this.excluded = false,
  });

  factory ContactPref.fromMap(Map<String, dynamic> m) => ContactPref(
        name: m['name'] as String? ?? '',
        relationship: m['relationship'] as String? ?? '',
        tone: m['tone'] as String? ?? '',
        language: m['language'] as String? ?? '',
        notes: m['notes'] as String? ?? '',
        excluded: m['excluded'] == true,
      );

  final String name, relationship, tone, language, notes;
  final bool excluded;

  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        if (relationship.trim().isNotEmpty) 'relationship': relationship.trim(),
        if (tone.trim().isNotEmpty) 'tone': tone.trim(),
        if (language.isNotEmpty) 'language': language,
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (excluded) 'excluded': true,
      };

  static List<ContactPref> listFromJson(String? raw) {
    try {
      final list = jsonDecode(raw ?? '[]');
      if (list is! List) return const [];
      return [
        for (final m in list.whereType<Map>()) ContactPref.fromMap(Map<String, dynamic>.from(m)),
      ].where((c) => c.name.trim().isNotEmpty).toList();
    } on FormatException {
      return const [];
    }
  }

  static String listToJson(List<ContactPref> list) => jsonEncode([for (final c in list) c.toMap()]);
}

Map<String, dynamic> _decodeMap(String? raw) {
  try {
    final m = jsonDecode(raw ?? '{}');
    return m is Map ? Map<String, dynamic>.from(m) : <String, dynamic>{};
  } on FormatException {
    return <String, dynamic>{};
  }
}
