import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers.dart';

/// What Bolo knows about its user, set only by the user (by voice with a
/// confirmation, or in Settings) and kept on this phone:
/// - the name Bolo calls them ("my name is Rafi" → "Good morning, Rafi!"),
/// - their city for the weather (default Dhaka),
/// - whether Bolo may fetch answers from the internet (weather from
///   Open-Meteo, facts from Wikipedia). Off until the user agrees.
///
/// App-private SharedPreferences, excluded from Android backup, never
/// uploaded and never sent to an AI (docs/14 § 14.7, § 14.19).
class UserProfileStore {
  UserProfileStore(this._prefs, {this.onChanged});

  final SharedPreferences _prefs;

  /// Called after every change, so the screens can refresh.
  void Function()? onChanged;

  static const _nameKey = 'assistant.userName';
  static const _cityKey = 'assistant.homeCity';
  static const _onlineKey = 'assistant.onlineAnswers';
  static const defaultCity = 'dhaka';

  String? get userName => _prefs.getString(_nameKey);
  String get homeCity => _prefs.getString(_cityKey) ?? defaultCity;
  bool get onlineAnswers => _prefs.getBool(_onlineKey) ?? false;

  Future<void> setUserName(String? name) async {
    final clean = name == null ? null : normalizeUserName(name);
    if (clean == null) {
      await _prefs.remove(_nameKey);
    } else {
      await _prefs.setString(_nameKey, clean);
    }
    onChanged?.call();
  }

  Future<void> setHomeCity(String id) async {
    await _prefs.setString(_cityKey, id);
    onChanged?.call();
  }

  Future<void> setOnlineAnswers(bool on) async {
    await _prefs.setBool(_onlineKey, on);
    onChanged?.call();
  }
}

/// "  rafi  ahmed " -> "Rafi Ahmed"; "রাফি" stays "রাফি". Null when it
/// isn't 1–3 words of letters (Bangla or English), at most 30 characters.
String? normalizeUserName(String input) {
  final t = input.trim().replaceAll(RegExp(r'[.!?,।]+$'), '').replaceAll(RegExp(r'\s+'), ' ');
  if (t.isEmpty || t.length > 30) return null;
  if (!RegExp(r"^[A-Za-zঀ-৿][A-Za-zঀ-৿.'\- ]*$").hasMatch(t)) return null;
  if (t.split(' ').length > 3) return null;
  return t.split(' ').map((w) => RegExp(r'^[a-z]').hasMatch(w) ? w[0].toUpperCase() + w.substring(1) : w).join(' ');
}

class UserProfile {
  const UserProfile({this.name, this.city = UserProfileStore.defaultCity, this.online = false});
  final String? name;
  final String city;
  final bool online;
}

final userProfileStoreProvider = Provider<UserProfileStore>((ref) {
  final store = UserProfileStore(ref.watch(sharedPreferencesProvider));
  return store;
});

/// The profile for the screens; refreshed whenever the store changes.
class UserProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final store = ref.watch(userProfileStoreProvider);
    store.onChanged = refresh;
    return _read(store);
  }

  UserProfile _read(UserProfileStore s) => UserProfile(name: s.userName, city: s.homeCity, online: s.onlineAnswers);

  void refresh() => state = _read(ref.read(userProfileStoreProvider));
}

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(UserProfileNotifier.new);
