import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/bangla_digits.dart';
import 'core/dhaka_time.dart';
import 'core/money.dart';
import 'core/providers.dart';
import 'core/startup.dart';
import 'core/theme.dart';
import 'features/voice/voice_reply.dart';
import 'features/assistant/assistant_settings.dart';
import 'features/assistant/conversation/conversation_context.dart';
import 'features/auth/account_session.dart';
import 'features/command/capture_controller.dart';
import 'features/explore/explore_screen.dart';
import 'features/home/home_screen.dart';
import 'features/migration/guest_migration.dart';
import 'features/money/money_screen.dart';
import 'features/phone/money_sms_screen.dart';
import 'features/security/app_lock.dart';
import 'features/security/lock_screen.dart';
import 'features/reminders/reminder_scheduler.dart';
import 'features/settings/language_defaults.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/feature_registry.dart';
import 'features/shell/feature_widgets.dart';
import 'features/summary/daily_summary.dart';
import 'features/tasks/tasks_screen.dart';
import 'features/update/app_updater.dart';
import 'features/update/update_prompt.dart';
import 'l10n/app_localizations.dart';

class BoloApp extends ConsumerWidget {
  const BoloApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppLockObserver(
      child: MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      theme: BoloTheme.light(),
      darkTheme: BoloTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Status- and navigation-bar icons follow Bolo's theme, not the
      // phone's: dark icons on the light theme, light icons on the dark one.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsFor(Theme.of(context).brightness),
        child: AppLockCover(child: child!),
      ),
      home: const HomeShell(),
      ),
    );
  }
}

/// System bar icons readable on Bolo's background in [brightness].
SystemUiOverlayStyle systemBarsFor(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: const Color(0x00000000),
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light, // iOS
    systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  );
}

/// Shown only if the local database can't be opened. The file is kept as it
/// is (never wiped automatically), docs/13 § 9.
///
/// It still checks for a newer APK: if a release itself breaks the database
/// (as 1.1.1 did), the fixed version must be able to reach the phone.
class DatabaseErrorApp extends StatelessWidget {
  const DatabaseErrorApp({super.key, required this.locale, this.themeMode = ThemeMode.dark, this.updater, this.ready});
  final Locale locale;
  final ThemeMode themeMode;
  final AppUpdater? updater;

  /// Finishes when Firebase has started (or given up): the check for a newer
  /// version needs it, the screen itself doesn't.
  final Future<void>? ready;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: BoloTheme.light(),
      darkTheme: BoloTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: _DatabaseErrorScreen(updater: updater ?? RemoteConfigAppUpdater(), ready: ready),
    );
  }
}

class _DatabaseErrorScreen extends StatefulWidget {
  const _DatabaseErrorScreen({required this.updater, this.ready});
  final AppUpdater updater;
  final Future<void>? ready;

  @override
  State<_DatabaseErrorScreen> createState() => _DatabaseErrorScreenState();
}

class _DatabaseErrorScreenState extends State<_DatabaseErrorScreen> {
  AppUpdate? _update;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    await widget.ready;
    if (!mounted) return;
    final update = await widget.updater.check();
    if (!mounted || update == null) return;
    setState(() => _update = update);
    await showUpdateDialog(context, widget.updater, update);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final update = _update;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline_rounded, size: 48),
            const SizedBox(height: 12),
            Text(l.dbOpenFailed, textAlign: TextAlign.center),
            if (update != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => showUpdateDialog(context, widget.updater, update),
                icon: const Icon(Icons.system_update_rounded),
                label: Text(l.updateNow),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Shown when Firebase didn't start and this phone may belong to an account:
/// opening the guest records without a word would look like lost data. The
/// user is never stuck here: continuing without the account always works.
class AccountUnavailableApp extends StatelessWidget {
  const AccountUnavailableApp({
    super.key,
    required this.locale,
    this.themeMode = ThemeMode.dark,
    required this.onRetry,
    required this.onContinue,
  });
  final Locale locale;
  final ThemeMode themeMode;

  /// Tries again; false when the account still can't be reached.
  final Future<bool> Function() onRetry;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: BoloTheme.light(),
      darkTheme: BoloTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: _AccountUnavailableScreen(onRetry: onRetry, onContinue: onContinue),
    );
  }
}

class _AccountUnavailableScreen extends StatefulWidget {
  const _AccountUnavailableScreen({required this.onRetry, required this.onContinue});
  final Future<bool> Function() onRetry;
  final VoidCallback onContinue;

  @override
  State<_AccountUnavailableScreen> createState() => _AccountUnavailableScreenState();
}

class _AccountUnavailableScreenState extends State<_AccountUnavailableScreen> {
  bool _trying = false;

  Future<void> _retry() async {
    setState(() => _trying = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _trying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_rounded, size: 48),
              const SizedBox(height: 12),
              Text(l.accountUnavailableTitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(l.accountUnavailableBody, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _trying ? null : _retry,
                child: Text(_trying ? l.accountUnavailableTrying : l.accountUnavailableRetry),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: _trying ? null : widget.onContinue, child: Text(l.accountUnavailableContinue)),
            ]),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> with WidgetsBindingObserver {
  StreamSubscription<AppUpdate?>? _liveUpdates;
  Timer? _dayTimer;
  int _shownUpdateBuild = 0;
  VoidCallback? _speakingListener;
  ValueListenable<bool>? _speaking;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Whose conversation this is from the start (F2).
      ref.read(captureControllerProvider.notifier).accountChanged(conversationOwner(ref.read(registeredUidProvider)));
      _startSession();
      _languageOnboarding();
      _resyncNotifications();
      _checkForUpdate();
      _setUpWakeWord();
      _scheduleDayChange();
    });
  }

  /// At Dhaka midnight "today" and "this month" move on (budgets, Finance,
  /// the Home summary), even if Bolo is on screen at that moment.
  void _scheduleDayChange() {
    _dayTimer?.cancel();
    final day = ref.read(dhakaDayProvider.notifier);
    _dayTimer = Timer(day.untilTomorrow(), () {
      if (!mounted) return;
      day.refresh();
      _scheduleDayChange();
    });
  }

  /// First launch of a new install: choose the app language and the
  /// speaking language (separately). Shown once; both can be changed later.
  Future<void> _languageOnboarding() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (!LanguageDefaults.onboardingPending(prefs) || !mounted) return;
    await showLanguageOnboarding(context);
    await LanguageDefaults.onboardingDone(prefs);
  }

  // ---------------- data and session ----------------

  /// Nothing here blocks the app: records are local and work offline.
  Future<void> _startSession() async {
    // 0. Firebase may not have been ready at launch. Until it says who was
    //    signed in, don't start a new session: that could replace the one
    //    that owns the old guest data.
    if (!await _sessionKnown() || !mounted) return;
    // 1. Copy old Firestore guest data (if any) onto the phone.
    await _runMigration();
    // 2. An anonymous session is used only for the AI quota (ADR-11); no
    //    record depends on it, so failing offline is fine.
    try {
      await ref.read(authServiceProvider).ensureSignedIn();
    } catch (e) {
      debugPrint('Anonymous session unavailable: ${e.runtimeType}');
    }
  }

  Future<bool> _sessionKnown() async {
    final known = await ensureSessionKnown(
      db: ref.read(databaseProvider),
      prefs: ref.read(sharedPreferencesProvider),
      firebaseFailed: ref.read(authStateProvider).hasError,
      restore: ref.read(sessionRestoreProvider),
    );
    // Sign-in state was read before Firebase was ready: read it again.
    if (known && mounted && ref.read(authStateProvider).hasError) ref.invalidate(authServiceProvider);
    return known;
  }

  Future<void> _runMigration() async {
    final result = await ref.read(migrationStatusProvider.notifier).run();
    if (!mounted || !result.justCompleted) return;
    // Alarms for the copied reminders and tasks.
    await _resyncNotifications();
    if (!mounted || result.copied == 0) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.migrationDone(localDigits('${result.copied}', lang)))),
    );
  }

  // ---------------- hands-free: "Bolo!" ----------------

  Future<void> _setUpWakeWord() async {
    final device = ref.read(deviceBridgeProvider);
    device.onWake = (locked) => _onWake(locked: locked);
    final speaking = _speaking = ref.read(voiceReplyProvider).speaking;
    _speakingListener = () =>
        _wakeMicGuard(speaking.value || ref.read(captureControllerProvider).phase != CapturePhase.idle);
    speaking.addListener(_speakingListener!);
    // Opened by the wake word from the background / lock screen? First: the
    // user is waiting, and starting the listener now would take the
    // microphone Bolo needs. It is started when this conversation is over.
    final launch = await device.consumeWake();
    if (launch.wake) {
      late final ProviderSubscription<WakeSession> over;
      over = ref.listenManual(wakeSessionProvider, (prev, next) {
        if (prev?.active != true || next.active) return;
        over.close();
        unawaited(ref.read(wakeSyncProvider)());
      });
      await _onWake(locked: launch.locked);
    } else {
      // (Re)start the listener if hands-free is on (e.g. after a reboot).
      await ref.read(wakeSyncProvider)();
      if (!mounted) return;
      unawaited(_getReadyToTalk());
    }
    // Opened from one of Bolo's background notifications (v1.4)?
    device.onAction = _onAction;
    final action = await device.consumeAction();
    if (action != null) await _onAction(action);
  }

  /// "New transaction SMS": open Money SMS (it asks to unlock before any card).
  /// "Hands-free is off": opening Bolo already switched it back on (above).
  Future<void> _onAction(String action) async {
    if (!mounted || action != 'money_sms') return;
    if (!await ensureOwner(ref.read) || !mounted) return;
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MoneySmsScreen())));
  }

  /// Does the slow first steps of speaking and listening while nobody waits:
  /// finding the voice, and preparing Android's recogniser. Opens no
  /// microphone and asks for no permission.
  Future<void> _getReadyToTalk() async {
    if (ref.read(voiceRepliesProvider)) {
      unawaited(ref.read(voiceReplyProvider).isAvailable(ref.read(localeProvider).languageCode));
    }
    final speech = ref.read(speechServiceProvider);
    if (await ref.read(deviceBridgeProvider).hasPermission('microphone')) await speech.localeIds();
  }

  /// The user said the assistant's name: come forward, greet, and listen.
  Future<void> _onWake({required bool locked}) async {
    if (!mounted) return;
    // Bolo's own lock counts like the phone's: whoever calls it gets no
    // personal data until the owner unlocks.
    ref.read(appLockProvider.notifier).returned();
    locked = locked || ref.read(appLockProvider).locked;
    final l = AppLocalizations.of(context);
    final lang = ref.read(localeProvider).languageCode;
    Navigator.of(context).popUntil((r) => r.isFirst);
    ref.read(shellTabProvider.notifier).select(ShellTab.home);
    ref.read(wakeSessionProvider.notifier).begin(locked: locked);
    if (locked) {
      // Whoever speaks to a locked phone must not reach the owner's earlier
      // conversation, last card or pending questions (docs/14 F1).
      ref.read(conversationProvider.notifier).clear();
      ref.read(captureControllerProvider.notifier).resetConversation();
    }
    final voice = ref.read(voiceReplyProvider);
    // The recogniser gets ready while Bolo says "Yes?", not after it.
    final speech = ref.read(speechServiceProvider);
    unawaited(ref.read(deviceBridgeProvider).hasPermission('microphone').then((ok) => ok ? speech.localeIds() : const <String>[]));
    await voice.stop();
    // With the emergency stop on, no greeting: listening then says why not.
    if (ref.read(voiceRepliesProvider) && await mayOpenMic(ref.read)) {
      if (!mounted) return;
      if (await voice.speak(l.wakeGreeting, languageCode: lang) == VoiceOutcome.interrupted) return;
    }
    final capture = ref.read(captureControllerProvider);
    if (mounted && capture.phase == CapturePhase.idle) {
      await ref.read(captureControllerProvider.notifier).toggleListening();
    }
  }

  /// While Bolo itself listens or talks, the wake word listener must not use
  /// the microphone (and must not hear Bolo say its own name).
  void _wakeMicGuard(bool busy) {
    final device = ref.read(deviceBridgeProvider);
    if (busy) {
      device.wakePause();
    } else if (!ref.read(wakeSessionProvider).active) {
      device.wakeResume();
    }
  }

  @override
  void dispose() {
    _liveUpdates?.cancel();
    _dayTimer?.cancel();
    if (_speakingListener != null) _speaking?.removeListener(_speakingListener!);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Asks Firebase Remote Config whether a newer APK was published, and keeps
  /// listening so a release made while the app is open shows up right away.
  Future<void> _checkForUpdate() async {
    final updater = ref.read(appUpdaterProvider);
    _offerUpdate(updater, await updater.check());
    _liveUpdates ??= updater.liveUpdates.listen((u) => _offerUpdate(updater, u));
  }

  void _offerUpdate(AppUpdater updater, AppUpdate? update) {
    if (update == null || !mounted || update.latestBuild <= _shownUpdateBuild) return;
    _shownUpdateBuild = update.latestBuild; // once per new build per session
    showUpdateDialog(context, updater, update);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Refresh the summary text when the app goes to the background, and
    // let go of the microphone: Bolo must not keep listening unseen.
    if (state == AppLifecycleState.paused) {
      ref.read(captureControllerProvider.notifier).cancelListening();
      // Also "yes or no?" questions, which listen outside the controller.
      unawaited(ref.read(speechServiceProvider).cancel());
      _refreshSummaryNotification();
    }
    // Back in the app: finish an interrupted migration or session (maybe
    // the phone is online now).
    if (state == AppLifecycleState.resumed) {
      unawaited(followHandsFreeOff(ref.read));
      // A new day or month may have started while Bolo was in the background
      // (the timer runs late after the phone slept).
      ref.read(dhakaDayProvider.notifier).refresh();
      _scheduleDayChange();
      final phase = ref.read(migrationStatusProvider)?.phase;
      if (phase == MigrationPhase.cacheOnly || phase == MigrationPhase.failed || ref.read(currentUserProvider) == null) {
        _startSession();
      }
    }
  }

  /// Re-creates alarms from the database (reinstall / new phone / lost alarms).
  Future<void> _resyncNotifications() async {
    final reminders = await ref.read(remindersProvider.future);
    final tasks = await ref.read(tasksProvider.future);
    await ref.read(reminderSchedulerProvider).resync(reminders: reminders, tasks: tasks);
    await _refreshSummaryNotification();
  }

  /// After an account change. Read straight from the records, because the
  /// providers can still hold the previous owner's: their numbers must not
  /// appear in the new owner's summary.
  Future<void> _alarmsForNewOwner() async {
    const limit = Duration(seconds: 8);
    final scheduler = ref.read(reminderSchedulerProvider);
    try {
      await scheduler.cancel(LocalReminderScheduler.dailySummaryId);
      final records = ref.read(recordsRepositoryProvider);
      final now = ref.read(clockProvider)();
      final reminders = await records.watchPendingReminders().first.timeout(limit);
      final tasks = await records.watchOpenTasks().first.timeout(limit);
      await scheduler.resync(reminders: reminders, tasks: tasks);
      final expenses = await records.watchExpensesSince(DhakaTime.startOfMonth(now)).first.timeout(limit);
      await _scheduleSummary(DailySummary.compute(now: now, reminders: reminders, tasks: tasks, monthExpenses: expenses, openLedger: const []));
    } catch (e) {
      debugPrint('Alarms after an account change: ${e.runtimeType}');
    }
  }

  Future<void> _refreshSummaryNotification() async {
    if (mounted) await _scheduleSummary(ref.read(dailySummaryProvider));
  }

  Future<void> _scheduleSummary(DailySummary s) async {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    await ref.read(reminderSchedulerProvider).scheduleDailySummary(
          hour: ref.read(summaryHourProvider),
          title: l.summaryNotificationTitle,
          body: l.summaryNotificationBody(
            localDigits('${s.openTasks}', lang),
            Money.format(s.spentTodayPoisha, languageCode: lang),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(wakeSessionProvider);
    // A different account (sign-in, sign-out, another account): nothing of
    // the previous owner's conversation may carry over (docs/14 F2).
    ref.listen(registeredUidProvider, (prev, next) {
      ref.read(captureControllerProvider.notifier).accountChanged(conversationOwner(next));
      unawaited(LastOwner.save(ref.read(sharedPreferencesProvider), registered: next != null).then((_) {
        if (mounted) ref.invalidate(accountLostProvider);
      }));
      // The alarms and the daily summary belong to whoever uses Bolo now.
      unawaited(_alarmsForNewOwner());
    });
    // The daily-summary notification is text in the app language: rewrite it
    // when the language changes (after this frame, so the new strings load).
    ref.listen(localeProvider, (prev, next) {
      if (prev?.languageCode == next.languageCode) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSummaryNotification());
    });
    ref.listen(captureControllerProvider.select((c) => c.phase), (prev, phase) {
      _wakeMicGuard(phase != CapturePhase.idle);
      ref.read(wakeSessionProvider.notifier).touch();
    });

    // Over the lock screen: only Bolo, no personal data, no tabs.
    if (session.locked) {
      return const Scaffold(body: HomeScreen(privacy: true));
    }
    // Home, Plan, Finance, Explore, You (docs/16). Plan, Finance and You are
    // the existing Tasks, Money and Settings screens with the registry's
    // tools (Plan v2: Daily planner, Notes, Completed) above them and the
    // "Coming to Bolo" strip below.
    return AppShell(pages: {
      ShellTab.home: (_) => const HomeScreen(),
      ShellTab.plan: (_) => TasksScreen(
            title: l.navPlan,
            header: const TabHeader(FeatureGroup.plan),
            footer: const UpcomingFeatureStrip(FeatureGroup.plan),
          ),
      ShellTab.finance: (_) => MoneyScreen(
            title: l.navFinance,
            header: const TabHeader(FeatureGroup.finance),
            footer: const UpcomingFeatureStrip(FeatureGroup.finance),
          ),
      ShellTab.explore: (_) => const ExploreScreen(),
      ShellTab.you: (_) => SettingsScreen(
            title: l.navYou,
            header: const TabHeader(FeatureGroup.you),
            footer: const UpcomingFeatureStrip(FeatureGroup.you),
          ),
    });
  }
}
