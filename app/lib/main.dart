import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/dhaka_time.dart';
import 'core/providers.dart';
import 'core/startup.dart';
import 'data/bolo_database.dart';
import 'data/device_identity.dart';
import 'features/inbox/inbox_store.dart';
import 'features/reminders/notification_privacy.dart';
import 'features/reminders/reminder_scheduler.dart';
import 'features/settings/language_defaults.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Neither may hold the launch screen (core/startup.dart). They run while
  // the local data opens.
  final restoring = restoreSession();
  final scheduler = LocalReminderScheduler();
  final notifications = startStep('notifications', scheduler.init, limit: notificationStartLimit);

  DhakaTime.ensureInitialized();
  await initializeDateFormatting('bn');
  await initializeDateFormatting('en');

  SharedPreferences? stored;
  final SharedPreferences prefs;
  final BoloDatabase db;
  final DeviceIdentity identity;
  final bool freshInstall;
  try {
    prefs = stored = await SharedPreferences.getInstance();
    // Read before anything writes a preference: no saved preference at all
    // (and, below, no device identity) means a brand-new install.
    final prefsWereEmpty = prefs.getKeys().isEmpty;
    // Open the local database. Works offline from the very first launch.
    db = BoloDatabase.open();
    freshInstall = (await db.meta(MetaKeys.deviceId)) == null && prefsWereEmpty;
    identity = await DeviceIdentity.load(db);
  } catch (e) {
    // Never wipe the file: show a message and keep the data for recovery.
    debugPrint('Database open failed: ${e.runtimeType}');
    runApp(DatabaseErrorApp(
      ready: restoring,
      locale: Locale(LocaleNotifier.sanitize(stored?.getString(LocaleNotifier.prefsKey))),
      themeMode: ThemeModeNotifier.parse(stored?.getString(ThemeModeNotifier.prefsKey)),
    ));
    return;
  }

  await startStep('preparing', () async {
    // Speaking-language default for new installs; existing users keep theirs.
    await LanguageDefaults.apply(
      prefs,
      freshInstall: freshInstall,
      deviceLanguage: WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    );
    // Nobody can have an account on a brand-new install.
    if (freshInstall) await LastOwner.save(prefs, registered: false);
    await InboxStore(db, ownerScope: identity.guestScope).importLegacy(prefs);
  }, limit: const Duration(seconds: 10));

  void openApp(User? user) => runApp(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          databaseProvider.overrideWithValue(db),
          deviceIdentityProvider.overrideWithValue(identity),
          initialUserProvider.overrideWithValue(user),
        ],
        child: const BoloApp(),
      ));

  /// Opens Bolo, or asks first when an account may be involved. Returns
  /// false when it still has to ask.
  Future<bool> openWith(RestoredSession session) async {
    // First launch of this version: remember which anonymous uid owned the
    // old Firestore guest data, before any new session could replace it.
    await startStep('owner', () => rememberSession(session, db: db, prefs: prefs), limit: const Duration(seconds: 5));
    if (LastOwner.mustAsk(session, prefs)) return false;
    openApp(session.user);
    return true;
  }

  scheduler.hiddenText = () => HideNotificationText.replacement(prefs);
  await notifications;
  if (await openWith(await restoring)) return;
  runApp(AccountUnavailableApp(
    locale: Locale(LocaleNotifier.sanitize(prefs.getString(LocaleNotifier.prefsKey))),
    themeMode: ThemeModeNotifier.parse(prefs.getString(ThemeModeNotifier.prefsKey)),
    onRetry: () async => openWith(await restoreSession()),
    onContinue: () => openApp(null),
  ));
}
