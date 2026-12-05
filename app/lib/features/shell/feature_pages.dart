import 'package:flutter/widgets.dart';

import '../assistant/routines/routines_screen.dart';
import '../backup/backup_screen.dart';
import '../money/budgets_screen.dart';
import '../money/spending_insights_screen.dart';
import '../money/monthly_report_screen.dart';
import '../money/savings_screen.dart';
import '../notes/notes_screen.dart';
import '../phone/money_sms_screen.dart';
import '../phone/phone_access_screen.dart';
import '../plan/completed_screen.dart';
import '../plan/daily_planner_screen.dart';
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
