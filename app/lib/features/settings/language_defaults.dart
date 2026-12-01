import 'package:shared_preferences/shared_preferences.dart';

/// First-launch language defaults (docs/14 § 14.1).
///
/// - A **new install** gets the speaking language from the phone's
///   language when Bolo supports it (Bangla → bn-BD, English → en-US),
///   otherwise bn-BD, and is shown a one-time choice of both languages.
/// - An **existing install** (any saved preference or an existing device
///   identity) keeps exactly what it had: its current effective speaking
///   language is written down, so a future change of the default can never
///   silently change it. No onboarding is shown.
/// - The app (UI) language default is unchanged (`bn`, docs/11 § 11.3 #8);
///   the two languages are never forced to match.
abstract final class LanguageDefaults {
  static const speechKey = 'settings.speechLocale';
  static const onboardingPendingKey = 'onboarding.languagePending';

  /// The speaking language for a phone whose language is [deviceLanguage].
  static String speechLocaleFor(String deviceLanguage) => switch (deviceLanguage.toLowerCase()) {
    'en' => 'en-US',
    _ => 'bn-BD',
  };

  /// Runs once per start, before the app is shown.
  static Future<void> apply(SharedPreferences prefs, {required bool freshInstall, required String deviceLanguage}) async {
    if (freshInstall) {
      await prefs.setString(speechKey, speechLocaleFor(deviceLanguage));
      await prefs.setBool(onboardingPendingKey, true);
      return;
    }
    // Existing users: pin what they already had (the old default was bn-BD).
    if (!prefs.containsKey(speechKey)) await prefs.setString(speechKey, 'bn-BD');
  }

  static bool onboardingPending(SharedPreferences prefs) => prefs.getBool(onboardingPendingKey) ?? false;

  static Future<void> onboardingDone(SharedPreferences prefs) => prefs.setBool(onboardingPendingKey, false);
}
