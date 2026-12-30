import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bolo_database.dart';
import '../data/device_identity.dart';
import '../features/assistant/conversation/conversational_ai.dart';
import '../features/assistant/assistant_settings.dart' show deviceBridgeProvider;
import '../features/security/app_lock.dart' show unlockCheckProvider;
import '../features/auth/auth_service.dart';
import '../features/command/command_saver.dart';
import '../features/command/command_service.dart';
import '../features/inbox/inbox_store.dart';
import '../features/migration/guest_migration.dart';
import '../features/migration/legacy_source.dart';
import '../features/records/drift_records_repository.dart';
import '../features/records/models.dart';
import '../features/records/records_repository.dart';
import '../features/reminders/reminder_scheduler.dart';
import '../features/summary/daily_summary.dart';
import '../features/update/app_updater.dart';
import '../features/receipt/receipt_scanner.dart';
import '../features/voice/speech_service.dart';
import '../features/voice/voice_reply.dart';
import 'dhaka_time.dart';
import 'startup.dart';
import '../features/money/local_finance.dart';

/// Global dependency graph. Each provider can be overridden in tests with a
/// fake, which is the main reason we use Riverpod.

/// Features must use this instead of DateTime.now() so tests can fake time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The start of today in Dhaka. The app calls [DhakaDay.refresh] at Dhaka
/// midnight and when it comes back to the foreground, so "this month" and
/// "today" views don't keep yesterday's or last month's numbers while Bolo
/// keeps running in the background. Watch it instead of reading
/// [clockProvider] once in a long-lived provider.
final dhakaDayProvider = NotifierProvider<DhakaDay, DateTime>(DhakaDay.new);

class DhakaDay extends Notifier<DateTime> {
  @override
  DateTime build() => DhakaTime.startOfDay(ref.watch(clockProvider)());

  /// Re-reads the clock; listeners are told only when the date changed.
  void refresh() {
    final today = DhakaTime.startOfDay(ref.read(clockProvider)());
    if (today != state) state = today;
  }

  /// How long until the next Dhaka midnight (for the app's timer).
  Duration untilTomorrow() {
    final wait = DhakaTime.endOfDay(state).difference(ref.read(clockProvider)());
    return wait.isNegative ? Duration.zero : wait + const Duration(seconds: 1);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// The local database (ADR-10). Opened in main().
final databaseProvider = Provider<BoloDatabase>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// This phone's device identity: owns the guest workspace (ADR-11).
final deviceIdentityProvider = Provider<DeviceIdentity>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

final authServiceProvider = Provider<AuthService>((ref) => AuthService(FirebaseAuth.instance));

/// Starts Firebase again if it wasn't ready at launch, and says who is
/// signed in (core/startup.dart).
final sessionRestoreProvider = Provider<Future<RestoredSession> Function()>((ref) => restoreSession);

final authStateProvider = StreamProvider<User?>((ref) => ref.watch(authServiceProvider).userChanges);

/// The Firebase user restored at startup, used until [authStateProvider]
/// delivers its first value (so a registered user never flashes guest data).
final initialUserProvider = Provider<User?>((ref) => null);

final currentUserProvider = Provider<User?>((ref) {
  final auth = ref.watch(authStateProvider);
  return auth.hasValue ? auth.value : ref.watch(initialUserProvider);
});

/// The uid of a registered (non-anonymous) account, or null for a guest.
/// An anonymous Firebase session never owns records (ADR-11).
final registeredUidProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user == null || user.isAnonymous ? null : user.uid;
});

final recordsRepositoryProvider = Provider<RecordsRepository>((ref) {
  final registeredUid = ref.watch(registeredUidProvider);
  // Accounts registered before Phase 2 keep their Firestore data until
  // registered sync ships. Guests are local-only.
  if (registeredUid != null) return FirestoreRecordsRepository(FirebaseFirestore.instance, registeredUid);
  final identity = ref.watch(deviceIdentityProvider);
  return DriftRecordsRepository(
    ref.watch(databaseProvider),
    ownerScope: identity.guestScope,
    deviceId: identity.deviceId,
    clock: ref.watch(clockProvider),
  );
});

/// One-time copy of the old Firestore guest data into the local database.
final guestMigrationProvider = Provider<GuestMigration>((ref) => GuestMigration(
      db: ref.watch(databaseProvider),
      identity: ref.watch(deviceIdentityProvider),
      clock: ref.watch(clockProvider),
      sourceFor: (legacyUid) => Firebase.apps.isEmpty
          ? null
          : FirestoreLegacySource(
              FirebaseFirestore.instance,
              legacyUid: legacyUid,
              currentUid: () => FirebaseAuth.instance.currentUser?.uid,
            ),
    ));

class MigrationStatusNotifier extends Notifier<MigrationStatus?> {
  Future<MigrationStatus>? _running;

  @override
  MigrationStatus? build() => null;

  /// Runs or resumes the migration; concurrent calls share one run.
  Future<MigrationStatus> run() => _running ??= () async {
        try {
          final migration = ref.read(guestMigrationProvider);
          final before = await migration.status();
          if (before.phase == MigrationPhase.notNeeded || before.phase == MigrationPhase.done) {
            state = before;
            return before;
          }
          state = MigrationStatus(MigrationPhase.running, copied: before.copied);
          final result = await migration.run();
          state = result;
          return result.phase == MigrationPhase.done
              ? MigrationStatus(result.phase, copied: result.copied, justCompleted: true)
              : result;
        } finally {
          _running = null;
        }
      }();
}

final migrationStatusProvider =
    NotifierProvider<MigrationStatusNotifier, MigrationStatus?>(MigrationStatusNotifier.new);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

final speechServiceProvider = Provider<SpeechService>((ref) {
  final service = PlatformSpeechService();
  ref.onDispose(service.dispose);
  return service;
});

/// Understanding records ("lunch 250 taka", "kal 10 tay mone koriye dio").
///
/// The AI function isn't deployed (ADR-12), so by default the phone's own
/// parser answers directly: instant, offline, free. With
/// `--dart-define=BOLO_AI_BACKEND=true` (after an approved deploy): the AI
/// first (Cloud Functions in Mumbai, next to Firestore), and the on-device
/// parser when the server fails.
final commandServiceProvider = Provider<CommandService>(
  (ref) => ref.watch(cloudAiEligibleProvider)
      ? FallbackCommandService(
          CloudCommandService(FirebaseFunctions.instanceFor(region: 'asia-south1')),
          clock: ref.read(clockProvider),
        )
      : OnDeviceCommandService(clock: ref.read(clockProvider)),
);

/// The `BOLO_AI_BACKEND` build flag, as a provider so tests can vary it.
final aiBackendFlagProvider = Provider<bool>((ref) => aiBackendEnabled);

/// May this user's text go to the cloud AI? (F4) The build flag alone is
/// never enough: the user must also be entitled (registered, or guests
/// explicitly approved). With the flag off nothing about the account is read.
final cloudAiEligibleProvider = Provider<bool>((ref) {
  final flag = ref.watch(aiBackendFlagProvider);
  if (!flag) return false;
  return cloudAiEligible(backendEnabled: flag, registeredUid: ref.watch(registeredUidProvider));
});

/// Whose conversation it is (F2): `guest` or `account:<uid>`.
String conversationOwner(String? registeredUid) => registeredUid == null ? 'guest' : 'account:$registeredUid';

/// Checks Firebase Remote Config for a newer APK (see app_updater.dart).
final appUpdaterProvider = Provider<AppUpdater>((ref) => RemoteConfigAppUpdater());

final commandSaverProvider = Provider<CommandSaver>((ref) {
  return CommandSaver(
    repo: ref.watch(recordsRepositoryProvider),
    scheduler: ref.watch(reminderSchedulerProvider),
    now: ref.watch(clockProvider),
    unlockCheck: ref.watch(unlockCheckProvider),
    // Income and repayment history (Finance v2, on this phone).
    finance: ref.watch(localFinanceProvider),
  );
});

/// Inbox captures are always local to this phone, for guests and accounts.
final inboxStoreProvider = Provider<InboxStore>(
  (ref) => InboxStore(ref.watch(databaseProvider), ownerScope: ref.watch(deviceIdentityProvider).guestScope),
);

final inboxItemsProvider = StreamProvider<List<InboxItem>>((ref) => ref.watch(inboxStoreProvider).watch());

/// Bolo's voice (phone text-to-speech).
final voiceReplyProvider = Provider<VoiceReplyService>((ref) {
  final device = ref.watch(deviceBridgeProvider);
  final voice = DeviceVoiceReplyService(focus: device.speechFocus);
  // A call or another app needs the sound: stop, don't talk over it.
  device.onSpeechFocusLost = voice.stop;
  ref.onDispose(voice.dispose);
  return voice;
});

final receiptScannerProvider = Provider<ReceiptScanner>((ref) => ReceiptScanner());

// ---- Live data streams --------------------------------------------------

final remindersProvider = StreamProvider<List<Reminder>>((ref) {
  return ref.watch(recordsRepositoryProvider).watchPendingReminders();
});

final tasksProvider = StreamProvider<List<TaskItem>>((ref) {
  return ref.watch(recordsRepositoryProvider).watchOpenTasks();
});

final monthExpensesProvider = StreamProvider<List<Expense>>((ref) {
  final today = ref.watch(dhakaDayProvider);
  return ref.watch(recordsRepositoryProvider).watchExpensesSince(DhakaTime.startOfMonth(today));
});

final openLedgerProvider = StreamProvider<List<LedgerEntry>>((ref) {
  return ref.watch(recordsRepositoryProvider).watchOpenLedger();
});

final dailySummaryProvider = Provider<DailySummary>((ref) {
  ref.watch(dhakaDayProvider); // recompute when the day changes
  return DailySummary.compute(
      now: ref.watch(clockProvider)(),
      reminders: ref.watch(remindersProvider).value ?? const [],
      tasks: ref.watch(tasksProvider).value ?? const [],
      monthExpenses: ref.watch(monthExpensesProvider).value ?? const [],
      openLedger: ref.watch(openLedgerProvider).value ?? const [],
    );
});

// ---- Settings -----------------------------------------------------------

/// The **app (UI) language**: menus, buttons, Settings, messages.
///
/// This is the single source of truth for the interface language. Every
/// control that changes it (the home-screen toggle, Settings) must call
/// [set]; nothing else may keep its own copy. It is separate from:
/// - the speech recognizer's language ([speechLocaleProvider]), and
/// - the language Bolo answers in (follows what the user said, see
///   `replyLanguage`).
/// So a user can use the English interface and still speak Bangla.
class LocaleNotifier extends Notifier<Locale> {
  static const prefsKey = 'settings.locale';
  static const _key = prefsKey;
  static const supported = {'bn', 'en'};
  static const fallback = 'bn';

  /// A stored value from an older or broken build never breaks the app.
  static String sanitize(String? code) => supported.contains(code) ? code! : fallback;

  @override
  Locale build() => Locale(sanitize(ref.watch(sharedPreferencesProvider).getString(_key)));

  Future<void> set(String code) async {
    final clean = sanitize(code);
    if (state.languageCode == clean) return;
    state = Locale(clean);
    await ref.read(sharedPreferencesProvider).setString(_key, clean);
  }

  /// The home-screen button: Bangla ⇄ English.
  Future<void> toggle() => set(state.languageCode == 'bn' ? 'en' : 'bn');
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

/// Light, dark or follow the phone (v1.6). Until v1.6 Bolo was always dark,
/// so a phone with nothing stored stays dark: nobody's app changes look
/// without choosing it. A broken stored value falls back to dark as well.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const prefsKey = 'settings.themeMode';
  static const _values = {'dark': ThemeMode.dark, 'light': ThemeMode.light, 'system': ThemeMode.system};

  static ThemeMode parse(String? stored) => _values[stored] ?? ThemeMode.dark;

  @override
  ThemeMode build() => parse(ref.watch(sharedPreferencesProvider).getString(prefsKey));

  Future<void> set(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(prefsKey, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Which language the **speech recognizer** listens for: 'bn-BD' or 'en-US'.
///
/// Independent of the app language on purpose (see [LocaleNotifier]).
/// Android's recognizer handles one language per session: with 'bn-BD',
/// English speech comes back in Bangla letters ("রিমাইন্ড মি…"); the
/// transcript normaliser can still read common words of that kind.
class SpeechLocaleNotifier extends Notifier<String> {
  static const _key = 'settings.speechLocale';
  static const supported = {'bn-BD', 'en-US'};
  static const fallback = 'bn-BD';

  @override
  String build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_key);
    return supported.contains(stored) ? stored! : fallback;
  }

  Future<void> set(String id) async {
    if (!supported.contains(id) || state == id) return;
    state = id;
    await ref.read(sharedPreferencesProvider).setString(_key, id);
  }

  /// The chip under Bolo: বাংলা ⇄ English.
  Future<void> toggle() => set(state == 'bn-BD' ? 'en-US' : 'bn-BD');
}

final speechLocaleProvider = NotifierProvider<SpeechLocaleNotifier, String>(SpeechLocaleNotifier.new);

class SummaryHourNotifier extends Notifier<int> {
  static const _key = 'settings.summaryHour';
  @override
  int build() => ref.watch(sharedPreferencesProvider).getInt(_key) ?? 21;

  Future<void> set(int hour) async {
    state = hour;
    await ref.read(sharedPreferencesProvider).setInt(_key, hour);
  }
}

class VoiceRepliesNotifier extends Notifier<bool> {
  static const _key = 'settings.voiceReplies';
  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? true;

  Future<void> set(bool on) async {
    state = on;
    await ref.read(sharedPreferencesProvider).setBool(_key, on);
    if (!on) await ref.read(voiceReplyProvider).stop();
  }
}

final voiceRepliesProvider = NotifierProvider<VoiceRepliesNotifier, bool>(VoiceRepliesNotifier.new);

final summaryHourProvider = NotifierProvider<SummaryHourNotifier, int>(SummaryHourNotifier.new);
