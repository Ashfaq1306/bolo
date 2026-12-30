import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

/// Notifications without what they are about: "Open Bolo to see it" instead
/// of a reminder's title (v1.9.3). Off by default.
class HideNotificationText extends Notifier<bool> {
  static const prefsKey = 'notifications.hideText';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(prefsKey) ?? false;

  /// Alarms already set carry the old text, so the caller sets them again.
  Future<void> set(bool on) async {
    await ref.read(sharedPreferencesProvider).setBool(prefsKey, on);
    state = on;
  }

  /// What a notification says instead of its text; null: the text itself.
  static String? replacement(SharedPreferences prefs) => prefs.getBool(prefsKey) == true
      ? lookupAppLocalizations(Locale(LocaleNotifier.sanitize(prefs.getString(LocaleNotifier.prefsKey)))).notifyHidden
      : null;
}

final hideNotificationTextProvider = NotifierProvider<HideNotificationText, bool>(HideNotificationText.new);
