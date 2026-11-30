import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A contact the user chose for a word ("আম্মু" -> Mother, 017…).
class ContactChoice {
  const ContactChoice({required this.name, this.phone, this.email});
  final String name;
  final String? phone;
  final String? email;

  Map<String, Object?> toJson() => {'name': name, 'phone': ?phone, 'email': ?email};
  static ContactChoice? fromJson(Object? j) {
    if (j is! Map || j['name'] is! String) return null;
    return ContactChoice(
      name: j['name'] as String,
      phone: j['phone'] is String ? j['phone'] as String : null,
      email: j['email'] is String ? j['email'] as String : null,
    );
  }
}

/// Family words people say instead of a contact name.
const familyWords = <String, List<String>>{
  'mom': ['ammu', 'amma', 'ma', 'maa', 'mom', 'mother', 'mummy', 'আম্মু', 'আম্মা', 'মা', 'মাকে'],
  'dad': ['abbu', 'abba', 'baba', 'dad', 'father', 'papa', 'আব্বু', 'আব্বা', 'বাবা'],
};

String normalizeAlias(String word) => word.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// The user's own memory of who "Mom", "boss" or "স্যার" is.
///
/// Stored only on this phone (app-private SharedPreferences), never uploaded.
/// The user sees, edits and deletes it in Settings → Memory.
class ContactAliasStore {
  ContactAliasStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'assistant.contactAliases';

  Map<String, ContactChoice> all() {
    try {
      final raw = jsonDecode(_prefs.getString(_key) ?? '{}');
      if (raw is! Map) return {};
      return {
        for (final e in raw.entries) '${e.key}': ?ContactChoice.fromJson(e.value),
      };
    } catch (_) {
      return {};
    }
  }

  /// Looks up [word] and, for family words, its synonyms (mom = ammu = মা).
  ContactChoice? find(String word) {
    final map = all();
    final w = normalizeAlias(word);
    if (map[w] case final c?) return c;
    for (final group in familyWords.values) {
      if (group.contains(w)) {
        for (final other in group) {
          if (map[other] case final c?) return c;
        }
      }
    }
    return null;
  }

  Future<void> remember(String word, ContactChoice choice) async {
    final map = all()..[normalizeAlias(word)] = choice;
    await _save(map);
  }

  Future<void> forget(String word) async {
    final map = all()..remove(normalizeAlias(word));
    await _save(map);
  }

  Future<void> clear() => _prefs.remove(_key);

  Future<void> _save(Map<String, ContactChoice> map) =>
      _prefs.setString(_key, jsonEncode({for (final e in map.entries) e.key: e.value.toJson()}));
}
