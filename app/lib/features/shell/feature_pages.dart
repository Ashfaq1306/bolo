import 'package:flutter/widgets.dart';

import '../money/monthly_report_screen.dart';
import '../notes/notes_screen.dart';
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
      _ => null,
    };
