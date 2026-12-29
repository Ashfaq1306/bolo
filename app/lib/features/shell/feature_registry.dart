import 'package:flutter/material.dart';

/// Every capability Bolo shows anywhere in the app, and how far along it is.
///
/// This file is the ONLY place a capability's status is written. Screens,
/// badges, Coming-soon pages and the assistant's "that's planned" answer all
/// read it from here (see `feature_text.dart` for the localized names).
///
/// Honesty rules (CLAUDE.md, docs/16):
/// - [FeatureStatus.available] only for things that really work today.
/// - Nothing that is not available may show records, numbers or results.
/// - Changing a status is a product decision: update docs/16 and the
///   capability matrix in the same change.
enum FeatureStatus {
  /// Implemented and ready.
  available,

  /// Implemented but experimental: shown with a Beta label and explanation.
  beta,

  /// Visible but not operational yet.
  comingSoon,

  /// Works only after something is turned on or connected.
  requiresSetup,

  /// Intentionally disabled or not supported (e.g. Android doesn't allow it).
  unavailable,
}

/// The five primary destinations (bottom navigation).
enum ShellTab { home, plan, finance, explore, you }

/// Where a capability is listed.
enum FeatureGroup {
  plan(ShellTab.plan),
  finance(ShellTab.finance),
  knowledge(ShellTab.explore),
  communication(ShellTab.explore),
  everyday(ShellTab.explore),
  learning(ShellTab.explore),
  business(ShellTab.explore),
  /// Phone control (v1.4): what Bolo can do on the phone with the user's permission.
  phone(ShellTab.explore),
  you(ShellTab.you);

  const FeatureGroup(this.tab);

  /// The primary destination that lists this group.
  final ShellTab tab;
}

/// What opening an available capability does.
enum FeatureDestination {
  /// It has no screen of its own (yet): opening it shows its info page.
  none,

  /// It is used by asking Bolo on Home: the info page shows an example and
  /// an "Ask Bolo" button (nothing is sent until the user asks).
  assistant,

  /// Its own screen, opened over its tab (see `feature_pages.dart`).
  page,

  /// One of the main tabs, where the real feature lives.
  plan,
  finance,
  you;

  ShellTab? get tab => switch (this) {
        plan => ShellTab.plan,
        finance => ShellTab.finance,
        you => ShellTab.you,
        assistant => ShellTab.home,
        page || none => null,
      };
}

/// What must be turned on or connected before a capability works.
enum SetupRequirement {
  /// You → Online answers (one-time consent, docs/14 § 14.19).
  onlineAnswers,
}

/// Device permissions a capability uses. Shown for information only: Bolo
/// never asks for a permission just because a section is visible; each one
/// is requested at the moment the user first uses the feature.
enum FeaturePermission {
  microphone, notifications, contacts, camera, calendar, files,
  // v1.4 phone access
  location, sms, callLog, accessibility, notificationAccess, systemSettings,
}

/// Stable identifiers. Never rename one (tests, docs and future entitlements
/// refer to them); add new ones at the end of their group.
enum FeatureId {
  // Plan
  tasks,
  reminders,
  calendar,
  dailyPlanner,
  notes,
  routines,
  habits,
  goals,
  upcoming,
  completed,
  // Finance
  expenses,
  income,
  debts,
  repayments,
  budgets,
  savingsGoals,
  financeOverview,
  monthlyReports,
  spendingCategories,
  financeInsights,
  moneySms,
  // Explore: knowledge and documents
  knowledgeBase,
  documentStorage,
  documentSummaries,
  documentQa,
  pdfAssistant,
  fileOrganization,
  readingLists,
  // Explore: communication
  emailAssist,
  messageDrafting,
  contactShortcuts,
  meetingPrep,
  communicationOrganizer,
  // Explore: everyday
  generalQuestions,
  webResearch,
  translation,
  calculations,
  weather,
  localDiscovery,
  travelPlanning,
  shoppingResearch,
  conversions,
  // Explore: learning
  studyPlanner,
  learningGoals,
  explanations,
  languagePractice,
  readingProgress,
  personalGrowth,
  // Explore: business
  businessOrganizer,
  meetingNotes,
  professionalWriting,
  projectPlanning,
  workTasks,
  smallBusiness,
  // Explore: phone control (v1.4)
  screenControl,
  locationHelp,
  phoneCalendar,
  callHistory,
  notificationReading,
  smsReading,
  brightnessControl,
  // Explore: phone (v1.5)
  findPhone,
  typeByVoice,
  multiCommand,
  // You
  profile,
  languages,
  speaking,
  personality,
  personalization,
  memory,
  connectedServices,
  plans,
  notifications,
  securityPrivacy,
  help,
  about,
  account,
  dataManagement,
  phoneAccess,
  // Ecosystem (docs/31): the physical assistant. Nothing is built yet.
  boloHome,
}

@immutable
class BoloFeature {
  const BoloFeature(
    this.id,
    this.group,
    this.status,
    this.icon, {
    this.destination = FeatureDestination.none,
    this.setup,
    this.permissions = const {},
  });

  final FeatureId id;
  final FeatureGroup group;
  final FeatureStatus status;
  final IconData icon;
  final FeatureDestination destination;
  final SetupRequirement? setup;
  final Set<FeaturePermission> permissions;

  /// Stable string id ("document_summaries"), for docs and future entitlements.
  String get key => id.name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

  /// Opening it goes straight to the real feature on a main tab.
  /// (A tab, or its own page.)
  bool get opensDirectly =>
      (status == FeatureStatus.available || status == FeatureStatus.beta) &&
      destination != FeatureDestination.none &&
      destination != FeatureDestination.assistant;
}

const _a = FeatureStatus.available;
const _soon = FeatureStatus.comingSoon;
const _setup = FeatureStatus.requiresSetup;

/// The registry. Order is display order within a group.
const List<BoloFeature> featureRegistry = [
  // ---------------- Plan ----------------
  BoloFeature(FeatureId.tasks, FeatureGroup.plan, _a, Icons.task_alt_rounded, destination: FeatureDestination.plan),
  BoloFeature(FeatureId.reminders, FeatureGroup.plan, _a, Icons.alarm_rounded,
      destination: FeatureDestination.plan, permissions: {FeaturePermission.notifications}),
  BoloFeature(FeatureId.upcoming, FeatureGroup.plan, _a, Icons.upcoming_rounded, destination: FeatureDestination.plan),
  BoloFeature(FeatureId.dailyPlanner, FeatureGroup.plan, _a, Icons.view_day_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.notes, FeatureGroup.plan, _a, Icons.sticky_note_2_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.completed, FeatureGroup.plan, _a, Icons.done_all_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.calendar, FeatureGroup.plan, _soon, Icons.calendar_month_rounded,
      permissions: {FeaturePermission.calendar}),
  BoloFeature(FeatureId.routines, FeatureGroup.plan, _a, Icons.repeat_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.habits, FeatureGroup.plan, _soon, Icons.local_florist_rounded),
  BoloFeature(FeatureId.goals, FeatureGroup.plan, _soon, Icons.flag_rounded),

  // ---------------- Finance ----------------
  BoloFeature(FeatureId.expenses, FeatureGroup.finance, _a, Icons.receipt_long_rounded,
      destination: FeatureDestination.finance),
  BoloFeature(FeatureId.debts, FeatureGroup.finance, _a, Icons.handshake_rounded, destination: FeatureDestination.finance),
  BoloFeature(FeatureId.financeOverview, FeatureGroup.finance, _a, Icons.insights_rounded,
      destination: FeatureDestination.finance),
  BoloFeature(FeatureId.spendingCategories, FeatureGroup.finance, _a, Icons.category_rounded,
      destination: FeatureDestination.finance),
  BoloFeature(FeatureId.income, FeatureGroup.finance, _a, Icons.savings_rounded, destination: FeatureDestination.finance),
  BoloFeature(FeatureId.repayments, FeatureGroup.finance, _a, Icons.published_with_changes_rounded,
      destination: FeatureDestination.finance),
  BoloFeature(FeatureId.budgets, FeatureGroup.finance, _a, Icons.pie_chart_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.savingsGoals, FeatureGroup.finance, _a, Icons.track_changes_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.monthlyReports, FeatureGroup.finance, _a, Icons.summarize_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.financeInsights, FeatureGroup.finance, _a, Icons.lightbulb_rounded, destination: FeatureDestination.page),
  BoloFeature(FeatureId.moneySms, FeatureGroup.finance, _a, Icons.sms_rounded,
      destination: FeatureDestination.page, permissions: {FeaturePermission.sms}),

  // ---------------- Explore: knowledge and documents ----------------
  BoloFeature(FeatureId.knowledgeBase, FeatureGroup.knowledge, _soon, Icons.menu_book_rounded),
  BoloFeature(FeatureId.documentStorage, FeatureGroup.knowledge, _soon, Icons.folder_rounded,
      permissions: {FeaturePermission.files}),
  BoloFeature(FeatureId.documentSummaries, FeatureGroup.knowledge, _soon, Icons.short_text_rounded,
      permissions: {FeaturePermission.files}),
  BoloFeature(FeatureId.documentQa, FeatureGroup.knowledge, _soon, Icons.quiz_rounded,
      permissions: {FeaturePermission.files}),
  BoloFeature(FeatureId.pdfAssistant, FeatureGroup.knowledge, _soon, Icons.picture_as_pdf_rounded,
      permissions: {FeaturePermission.files}),
  BoloFeature(FeatureId.fileOrganization, FeatureGroup.knowledge, _soon, Icons.drive_file_move_rounded,
      permissions: {FeaturePermission.files}),
  BoloFeature(FeatureId.readingLists, FeatureGroup.knowledge, _soon, Icons.bookmarks_rounded),

  // ---------------- Explore: communication ----------------
  BoloFeature(FeatureId.emailAssist, FeatureGroup.communication, _a, Icons.mail_rounded,
      destination: FeatureDestination.assistant),
  BoloFeature(FeatureId.messageDrafting, FeatureGroup.communication, _a, Icons.chat_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.contacts}),
  BoloFeature(FeatureId.contactShortcuts, FeatureGroup.communication, _a, Icons.contact_phone_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.contacts}),
  BoloFeature(FeatureId.meetingPrep, FeatureGroup.communication, _soon, Icons.groups_rounded),
  BoloFeature(FeatureId.communicationOrganizer, FeatureGroup.communication, _soon, Icons.inbox_rounded),

  // ---------------- Explore: everyday ----------------
  BoloFeature(FeatureId.calculations, FeatureGroup.everyday, _a, Icons.calculate_rounded,
      destination: FeatureDestination.assistant),
  BoloFeature(FeatureId.webResearch, FeatureGroup.everyday, _a, Icons.travel_explore_rounded,
      destination: FeatureDestination.assistant),
  BoloFeature(FeatureId.generalQuestions, FeatureGroup.everyday, _setup, Icons.help_center_rounded,
      destination: FeatureDestination.assistant, setup: SetupRequirement.onlineAnswers),
  BoloFeature(FeatureId.weather, FeatureGroup.everyday, _setup, Icons.wb_sunny_rounded,
      destination: FeatureDestination.assistant, setup: SetupRequirement.onlineAnswers),
  BoloFeature(FeatureId.translation, FeatureGroup.everyday, _soon, Icons.translate_rounded),
  BoloFeature(FeatureId.conversions, FeatureGroup.everyday, _a, Icons.swap_horiz_rounded,
      destination: FeatureDestination.assistant),
  BoloFeature(FeatureId.localDiscovery, FeatureGroup.everyday, _soon, Icons.place_rounded),
  BoloFeature(FeatureId.travelPlanning, FeatureGroup.everyday, _soon, Icons.luggage_rounded),
  BoloFeature(FeatureId.shoppingResearch, FeatureGroup.everyday, _soon, Icons.shopping_bag_rounded),

  // ---------------- Explore: learning ----------------
  BoloFeature(FeatureId.studyPlanner, FeatureGroup.learning, _soon, Icons.school_rounded),
  BoloFeature(FeatureId.learningGoals, FeatureGroup.learning, _soon, Icons.emoji_events_rounded),
  BoloFeature(FeatureId.explanations, FeatureGroup.learning, _soon, Icons.psychology_alt_rounded),
  BoloFeature(FeatureId.languagePractice, FeatureGroup.learning, _soon, Icons.record_voice_over_rounded,
      permissions: {FeaturePermission.microphone}),
  BoloFeature(FeatureId.readingProgress, FeatureGroup.learning, _soon, Icons.auto_stories_rounded),
  BoloFeature(FeatureId.personalGrowth, FeatureGroup.learning, _soon, Icons.self_improvement_rounded),

  // ---------------- Explore: business ----------------
  BoloFeature(FeatureId.businessOrganizer, FeatureGroup.business, _soon, Icons.business_center_rounded),
  BoloFeature(FeatureId.meetingNotes, FeatureGroup.business, _soon, Icons.edit_note_rounded),
  BoloFeature(FeatureId.professionalWriting, FeatureGroup.business, _soon, Icons.draw_rounded),
  BoloFeature(FeatureId.projectPlanning, FeatureGroup.business, _soon, Icons.account_tree_rounded),
  BoloFeature(FeatureId.workTasks, FeatureGroup.business, _soon, Icons.work_history_rounded),
  BoloFeature(FeatureId.smallBusiness, FeatureGroup.business, _soon, Icons.storefront_rounded),

  // ---------------- Explore: phone control (v1.4) ----------------
  // Each works when asked: Android's permission dialog (or the special-access
  // page) appears the first time. You → Phone access lists them all.
  BoloFeature(FeatureId.screenControl, FeatureGroup.phone, _a, Icons.touch_app_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.accessibility}),
  BoloFeature(FeatureId.locationHelp, FeatureGroup.phone, _a, Icons.my_location_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.location}),
  BoloFeature(FeatureId.phoneCalendar, FeatureGroup.phone, _a, Icons.event_note_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.calendar}),
  BoloFeature(FeatureId.callHistory, FeatureGroup.phone, _a, Icons.history_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.callLog}),
  BoloFeature(FeatureId.notificationReading, FeatureGroup.phone, _a, Icons.mark_chat_unread_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.notificationAccess}),
  BoloFeature(FeatureId.smsReading, FeatureGroup.phone, _a, Icons.sms_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.sms}),
  BoloFeature(FeatureId.brightnessControl, FeatureGroup.phone, _a, Icons.brightness_6_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.systemSettings}),
  // v1.5
  BoloFeature(FeatureId.findPhone, FeatureGroup.phone, _a, Icons.ring_volume_rounded, destination: FeatureDestination.assistant),
  BoloFeature(FeatureId.typeByVoice, FeatureGroup.phone, _a, Icons.keyboard_alt_rounded,
      destination: FeatureDestination.assistant, permissions: {FeaturePermission.accessibility}),
  BoloFeature(FeatureId.multiCommand, FeatureGroup.phone, _a, Icons.playlist_play_rounded, destination: FeatureDestination.assistant),

  // ---------------- You ----------------
  BoloFeature(FeatureId.profile, FeatureGroup.you, _a, Icons.person_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.languages, FeatureGroup.you, _a, Icons.language_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.speaking, FeatureGroup.you, _a, Icons.mic_rounded,
      destination: FeatureDestination.you, permissions: {FeaturePermission.microphone}),
  BoloFeature(FeatureId.personalization, FeatureGroup.you, _a, Icons.tune_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.memory, FeatureGroup.you, _a, Icons.memory_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.notifications, FeatureGroup.you, _a, Icons.notifications_rounded,
      destination: FeatureDestination.you, permissions: {FeaturePermission.notifications}),
  BoloFeature(FeatureId.securityPrivacy, FeatureGroup.you, _a, Icons.shield_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.account, FeatureGroup.you, _a, Icons.account_circle_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.about, FeatureGroup.you, _a, Icons.info_rounded, destination: FeatureDestination.you),
  BoloFeature(FeatureId.phoneAccess, FeatureGroup.you, _a, Icons.admin_panel_settings_rounded,
      destination: FeatureDestination.page),
  BoloFeature(FeatureId.boloHome, FeatureGroup.you, _soon, Icons.speaker_rounded),
  BoloFeature(FeatureId.personality, FeatureGroup.you, _soon, Icons.mood_rounded),
  BoloFeature(FeatureId.connectedServices, FeatureGroup.you, _soon, Icons.hub_rounded),
  BoloFeature(FeatureId.plans, FeatureGroup.you, _soon, Icons.workspace_premium_rounded),
  BoloFeature(FeatureId.dataManagement, FeatureGroup.you, _a, Icons.settings_backup_restore_rounded,
      destination: FeatureDestination.page),
  BoloFeature(FeatureId.help, FeatureGroup.you, _soon, Icons.support_agent_rounded),
];

final Map<FeatureId, BoloFeature> _byId = {for (final f in featureRegistry) f.id: f};

/// The registry entry for [id]. Every [FeatureId] has exactly one (tested).
BoloFeature featureById(FeatureId id) => _byId[id]!;

/// The capabilities listed under [group], in display order.
List<BoloFeature> featuresIn(FeatureGroup group) => [for (final f in featureRegistry) if (f.group == group) f];

/// The working capabilities of [group] that have a screen of their own: the
/// shortcuts at the top of the tab (Plan → Daily planner, Notes, Completed).
List<BoloFeature> toolsIn(FeatureGroup group) => [
      for (final f in featuresIn(group))
        if (f.status == FeatureStatus.available && f.destination == FeatureDestination.page) f,
    ];

/// The capabilities of [group] that are not reachable on its own tab yet:
/// what a tab shows in its "More coming" strip (the working ones are the
/// tab's own content, so they aren't repeated there).
List<BoloFeature> upcomingIn(FeatureGroup group) =>
    [for (final f in featuresIn(group)) if (!f.opensDirectly) f];
