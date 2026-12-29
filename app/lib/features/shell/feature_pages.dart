import 'package:flutter/widgets.dart';

import '../assistant/routines/routines_screen.dart';
import '../backup/backup_screen.dart';
import '../devices/bolo_home_screen.dart';
import '../money/budgets_screen.dart';
import '../money/spending_insights_screen.dart';
import '../money/monthly_report_screen.dart';
import '../money/savings_screen.dart';
import '../notes/notes_screen.dart';
import '../phone/money_sms_screen.dart';
import '../phone/phone_access_screen.dart';
import '../plan/completed_screen.dart';
import '../plan/daily_planner_screen.dart';
import '../plans/plans_screen.dart';
import '../settings/settings_screen.dart';
import 'feature_registry.dart';

/// The screen of each capability whose destination is
/// [FeatureDestination.page]. Every such registry entry must have one here
/// (tested); the screen is built only when opened.
WidgetBuilder? featurePage(FeatureId id) => switch (id) {
      FeatureId.dailyPlanner => (_) => const DailyPlannerScreen(),
      FeatureId.notes => (_) => const NotesScreen(),
      FeatureId.completed => (_) => const CompletedScreen(),
      FeatureId.monthlyReports => (_) => const MonthlyReportScreen(),
      FeatureId.budgets => (_) => const BudgetsScreen(),
      FeatureId.savingsGoals => (_) => const SavingsScreen(),
      FeatureId.moneySms => (_) => const MoneySmsScreen(),
      FeatureId.phoneAccess => (_) => const PhoneAccessScreen(),
      // v1.5
      FeatureId.routines => (_) => const RoutinesScreen(),
      FeatureId.financeInsights => (_) => const SpendingInsightsScreen(),
      FeatureId.dataManagement => (_) => const BackupScreen(),
      _ => null,
    };

/// The concept page of a capability that isn't built yet but has more to
/// show than its info page (docs/32 § 32.5): disabled controls, no values.
/// Its status still comes from the registry.
WidgetBuilder? featureConceptPage(FeatureId id) => switch (id) {
      FeatureId.boloHome => (_) => const BoloHomeScreen(),
      FeatureId.plans => (_) => const PlansScreen(),
      _ => null,
    };

/// Where a capability of You lives, so opening it goes straight to its page
/// and not to the top of the tab.
SettingsPage? settingsPageOf(FeatureId id) => switch (id) {
      FeatureId.profile || FeatureId.memory => SettingsPage.profile,
      FeatureId.speaking || FeatureId.personalization => SettingsPage.assistant,
      FeatureId.languages => SettingsPage.look,
      FeatureId.notifications => SettingsPage.notifications,
      FeatureId.securityPrivacy => SettingsPage.privacy,
      FeatureId.account || FeatureId.about => SettingsPage.app,
      _ => null,
    };
