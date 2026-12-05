// Plan v2 (docs/16 § 16.10): Daily planner, Notes, Completed, and notes /
// "plan my day" by voice. Everything is built from the user's own records on
// this phone; nothing is invented and nothing is sent anywhere.
import 'dart:io';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/core/providers.dart';
import 'package:bolo_app/core/theme.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/notes/notes_repository.dart';
import 'package:bolo_app/features/notes/notes_screen.dart';
import 'package:bolo_app/features/plan/completed_screen.dart';
import 'package:bolo_app/features/plan/daily_planner_screen.dart';
import 'package:bolo_app/features/plan/day_plan.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/reminders/reminder_scheduler.dart';
import 'package:bolo_app/features/shell/feature_pages.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:bolo_app/features/shell/feature_widgets.dart';
import 'package:bolo_app/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_records_repository.dart';

final _now = DhakaTime.at(2026, 12, 2, 10); // Wednesday, 10:00 in Dhaka
final _en = lookupAppLocalizations(const Locale('en'));
final _bn = lookupAppLocalizations(const Locale('bn'));

/// A database exactly as v1 of the app left it (the SQL Drift created then).
BoloDatabase _v1Database({void Function(dynamic raw)? seed}) => BoloDatabase(NativeDatabase.memory(setup: (raw) {
      final sql = File('test/fixtures/schema_v1.sql')
          .readAsLinesSync()
          .where((l) => !l.startsWith('--'))
          .join('\n')
          .split(';\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      for (final statement in sql) {
        raw.execute(statement.endsWith(';') ? statement : '$statement;');
      }
      seed?.call(raw);
      raw.execute('PRAGMA user_version = 1;');
    }));

Future<List<String>> _schema(BoloDatabase db, String like) async => (await db
        .customSelect("SELECT sql FROM sqlite_master WHERE name LIKE '$like' AND sql IS NOT NULL ORDER BY name")
        .get())
    .map((r) => r.read<String>('sql'))
    .toList();

void main() {
  setUpAll(() async {
    DhakaTime.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
  });

  group('schema 2 migration', () {
    test('upgrades a real v1 database: existing records kept, notes table added', () async {
      final db = _v1Database(seed: (raw) {
        raw.execute(
          "INSERT INTO reminders (id, owner_scope, created_at, updated_at, last_device_id, title, remind_at, repeat, status, source) "
          "VALUES ('r1', 'device:d1', 1, 1, 'd1', 'Pay rent', 1764633600000, 'none', 'pending', 'voice');",
        );
      });
      addTearDown(db.close);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.first, db.schemaVersion, reason: 'upgraded to the latest version');
      final reminders = await db.select(db.reminders).get();
      expect(reminders.single.title, 'Pay rent', reason: 'an existing record must survive the upgrade unchanged');
      await db.into(db.notes).insert(NotesCompanion.insert(
            id: 'n1', ownerScope: 'device:d1', createdAt: 1, updatedAt: 1, lastDeviceId: 'd1', body: 'hello'));
      expect((await db.select(db.notes).get()).single.body, 'hello');
    });

    test('an upgraded database has exactly the notes schema of a fresh install', () async {
      final upgraded = _v1Database();
      final fresh = BoloDatabase(NativeDatabase.memory());
      addTearDown(upgraded.close);
      addTearDown(fresh.close);
      await upgraded.select(upgraded.notes).get(); // opens and migrates
      await fresh.select(fresh.notes).get();
      expect(await _schema(upgraded, 'notes%'), await _schema(fresh, 'notes%'));
      expect(await _schema(upgraded, 'notes%'), hasLength(2), reason: 'table + index');
      // Nothing else changed: every v1 table is as it was.
      for (final table in ['reminders', 'tasks', 'expenses', 'ledger_entries', 'inbox_items']) {
        expect(await _schema(upgraded, table), await _schema(fresh, table), reason: table);
      }
    });
  });

  group('notes repository', () {
    late BoloDatabase db;
    late DateTime clock;
    NotesRepository repo(String scope) => NotesRepository(db, ownerScope: scope, deviceId: 'd1', clock: () => clock);

    setUp(() {
      db = BoloDatabase(NativeDatabase.memory());
      clock = _now;
    });
    tearDown(() => db.close());

    test('add, edit, pin, delete and undo; pinned first, then newest', () async {
      final r = repo('device:d1');
      final a = (await r.add('  Buy milk\nand bread  '))!;
      clock = clock.add(const Duration(minutes: 1));
      final b = (await r.add('Gas bill on Thursday'))!;
      var notes = await r.watch().first;
      expect(notes.map((n) => n.id), [b, a], reason: 'newest first');
      expect(notes.last.title, 'Buy milk');
      expect(notes.last.preview, 'and bread');

      clock = clock.add(const Duration(minutes: 1));
      await r.setPinned(a, true);
      notes = await r.watch().first;
      expect(notes.first.id, a, reason: 'pinned first');

      expect(await r.update(b, 'Gas bill on Friday'), isTrue);
      expect(await r.update(b, '   '), isFalse, reason: 'a blank note is never saved');
      expect((await r.watch().first).firstWhere((n) => n.id == b).body, 'Gas bill on Friday');

      await r.delete(a);
      expect((await r.watch().first).map((n) => n.id), [b]);
      final row = await (db.select(db.notes)..where((t) => t.id.equals(a))).getSingle();
      expect(row.deletedAt, isNotNull, reason: 'deletes are tombstones');
      expect(row.rev, greaterThan(1));
      await r.restore(a);
      expect((await r.watch().first).map((n) => n.id), containsAll([a, b]));
    });

    test('blank notes are refused; very long ones are cut', () async {
      final r = repo('device:d1');
      expect(await r.add('   '), isNull);
      final id = await r.add('x' * (NotesRepository.maxLength + 50));
      expect((await r.watch().first).singleWhere((n) => n.id == id).body.length, NotesRepository.maxLength);
    });

    test("one owner never sees or changes another's notes", () async {
      final guest = repo('device:d1');
      final account = repo('account:u1');
      final id = (await guest.add('guest note'))!;
      await account.add('account note');
      expect((await guest.watch().first).map((n) => n.body), ['guest note']);
      expect((await account.watch().first).map((n) => n.body), ['account note']);
      expect(await account.update(id, 'hijacked'), isFalse);
      await account.delete(id);
      expect((await guest.watch().first).single.body, 'guest note');
    });
  });

  group('completed history (local database)', () {
    test('finished tasks newest first, only this owner, no deleted; done reminders', () async {
      final db = BoloDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var clock = _now;
      DriftRecordsRepository repo(String scope) =>
          DriftRecordsRepository(db, ownerScope: scope, deviceId: 'd1', clock: () => clock);
      final mine = repo('device:d1');
      final other = repo('device:d2');
      for (final id in ['t1', 't2', 't3']) {
        await mine.saveTask(TaskItem(id: id, title: id));
      }
      await other.saveTask(const TaskItem(id: 'x1', title: 'other'));
      await mine.setTaskDone('t1', true);
      clock = clock.add(const Duration(hours: 1));
      await mine.setTaskDone('t2', true);
      await other.setTaskDone('x1', true);
      clock = clock.add(const Duration(hours: 1));
      await mine.setTaskDone('t3', true);
      await mine.delete('tasks', 't3');

      final done = await mine.watchCompletedTasks().first;
      expect(done.map((t) => t.id), ['t2', 't1']);
      expect(done.first.completedAt, isNotNull);
      expect((await mine.watchCompletedTasks(limit: 1).first).map((t) => t.id), ['t2']);
      expect((await mine.watchOpenTasks().first), isEmpty);

      await mine.setTaskDone('t1', false);
      expect((await mine.watchCompletedTasks().first).map((t) => t.id), ['t2']);
      expect((await mine.watchOpenTasks().first).map((t) => t.id), ['t1']);

      await mine.saveReminder(Reminder(id: 'r1', title: 'Call Karim', remindAt: _now));
      await mine.setReminderDone('r1', true);
      expect((await mine.watchDoneReminders().first).map((r) => r.id), ['r1']);
      expect(await other.watchDoneReminders().first, isEmpty);
    });
  });

  group('day plan', () {
    DateTime at(int d, int h, [int m = 0]) => DhakaTime.at(2026, 12, d, h, m);

    test('overdue, today in time order, any time; nothing invented', () {
      final plan = DayPlan.compute(now: _now, reminders: [
        Reminder(id: 'r-today', title: 'Call Karim', remindAt: at(2, 15)),
        Reminder(id: 'r-early', title: 'Pills', remindAt: at(2, 8)),
        Reminder(id: 'r-missed', title: 'Old', remindAt: at(1, 9)),
        Reminder(id: 'r-daily', title: 'Walk', remindAt: at(1, 18), repeat: ReminderRepeat.daily),
        Reminder(id: 'r-weekly-other-day', title: 'Gym', remindAt: at(1, 7), repeat: ReminderRepeat.weekly),
        Reminder(id: 'r-tomorrow', title: 'Bank', remindAt: at(3, 11)),
        Reminder(id: 'r-done', title: 'Done', remindAt: at(2, 12), done: true),
      ], tasks: [
        TaskItem(id: 't-overdue', title: 'Report', dueAt: at(1, 18)),
        TaskItem(id: 't-today', title: 'Pay bill', dueAt: at(2, 18)),
        TaskItem(id: 't-tomorrow', title: 'Shop', dueAt: at(3, 18)),
        const TaskItem(id: 't-b', title: 'B task'),
        const TaskItem(id: 't-a', title: 'A task'),
        const TaskItem(id: 't-high', title: 'Z urgent', highPriority: true),
        TaskItem(id: 't-done', title: 'Finished', dueAt: at(2, 9), done: true),
      ]);
      expect(plan.overdue.map((i) => i.id), ['r-missed', 't-overdue']);
      // Same time (18:00): by title, so "Pay bill" before "Walk".
      expect(plan.today.map((i) => i.id), ['r-early', 'r-today', 't-today', 'r-daily']);
      expect(plan.today[3].at, at(2, 18), reason: "a daily reminder appears at today's time");
      expect(plan.anytime.map((i) => i.id), ['t-high', 't-a', 't-b']);
      expect(plan.tomorrowCount, 3, reason: 'bank, shop, and the daily walk');
      expect(plan.isEmpty, isFalse);
    });

    test('uses Dhaka days, also across a month end', () {
      final lateNight = DhakaTime.at(2026, 12, 31, 23, 30);
      final plan = DayPlan.compute(now: lateNight, reminders: [
        Reminder(id: 'new-year', title: 'Happy new year', remindAt: DhakaTime.at(2027, 1, 1, 0, 5)),
        Reminder(id: 'tonight', title: 'Sleep', remindAt: DhakaTime.at(2026, 12, 31, 23, 45)),
      ], tasks: const []);
      expect(plan.today.map((i) => i.id), ['tonight']);
      expect(plan.tomorrowCount, 1);
    });

    test('an empty day is empty', () {
      expect(DayPlan.compute(now: _now, reminders: const [], tasks: const []).isEmpty, isTrue);
    });
  });

  group('notes and plan-the-day by voice', () {
    test('router: add with the words as said, show, and what stays elsewhere', () {
      ToolCall? r(String s) => routeCommand(s, _now);
      expect(r('Take a note: the plumber comes on Saturday')?.args, {'text': 'the plumber comes on Saturday'});
      expect(r('নোট করো, গ্যাসের বিল আসবে বৃহস্পতিবার')?.str('text'), 'গ্যাসের বিল আসবে বৃহস্পতিবার');
      expect(r('দুধ কিনতে হবে নোট করে রাখো')?.str('text'), 'দুধ কিনতে হবে');
      final empty = r('take a note')!;
      expect(empty.id, Tools.addNote);
      expect(toolRegistry.missingArg(empty), 'text', reason: 'Bolo asks "What should I note down?"');
      expect(fillSlot(empty, 'text', 'buy eggs', _now).str('text'), 'buy eggs');
      expect(r('amar note gula dekhao')?.id, Tools.showNotes);
      expect(r('Remind me to print my lecture notes tomorrow at 8'), isNull, reason: 'a reminder stays a reminder');
      expect(r('Notebook 120 taka'), isNull);
      expect(r('Plan my day')?.args, {'what': 'today_plan'});
    });

    test('notes are never proposed by an AI and need an unlocked phone', () {
      expect(aiProposableTools, isNot(contains(Tools.addNote)));
      expect(aiProposableTools, isNot(contains(Tools.showNotes)));
      expect(toolRegistry[Tools.addNote]!.needsUnlock, isTrue);
      expect(toolRegistry[Tools.showNotes]!.needsUnlock, isTrue);
    });

    group('executor', () {
      late ContactAliasStore aliases;
      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        aliases = ContactAliasStore(await SharedPreferences.getInstance());
      });

      ToolExecutor executor(List<String> saved, {bool unlocked = true}) => ToolExecutor(
            bridge: FakeToolBridge(),
            aliases: aliases,
            unlockCheck: () async => unlocked,
            saveNote: (text) async {
              saved.add(text);
              return true;
            },
            clock: () => _now,
          );

      test('saves only what the user reviewed and saved', () async {
        final saved = <String>[];
        final ui = _NoteUi(edit: (t) => '$t and bread');
        final result = await executor(saved).run(const ToolCall(Tools.addNote, {'text': 'buy milk'}, lang: 'en'), ui);
        expect(ui.reviewed, ['buy milk']);
        expect(saved, ['buy milk and bread']);
        expect(result.status, ToolStatus.done);
        expect(result.message, 'Saved to your notes.');
      });

      test('cancel saves nothing and says so', () async {
        final saved = <String>[];
        final result = await executor(saved).run(const ToolCall(Tools.addNote, {'text': 'দুধ'}, lang: 'bn'), _NoteUi());
        expect(saved, isEmpty);
        expect(result.status, ToolStatus.cancelled);
        expect(result.message, 'ঠিক আছে, নোটটা রাখিনি।');
      });

      test('locked phone: nothing is shown or saved', () async {
        final saved = <String>[];
        final ui = _NoteUi(edit: (t) => t);
        final result = await executor(saved, unlocked: false).run(const ToolCall(Tools.addNote, {'text': 'secret'}, lang: 'en'), ui);
        expect(ui.reviewed, isEmpty);
        expect(saved, isEmpty);
        expect(result.status, ToolStatus.needsUser);
        final show = await executor(saved, unlocked: false).run(const ToolCall(Tools.showNotes, {}, lang: 'en'), ui);
        expect(ui.opened, 0);
        expect(show.status, ToolStatus.needsUser);
      });

      test('show opens the notes', () async {
        final ui = _NoteUi();
        final result = await executor([]).run(const ToolCall(Tools.showNotes, {}, lang: 'en'), ui);
        expect(ui.opened, 1);
        expect(result.status, ToolStatus.done);
      });
    });
  });

  group('registry and Plan tab', () {
    test('every page destination has a screen; Plan v2 features are available', () {
      for (final f in featureRegistry.where((f) => f.destination == FeatureDestination.page)) {
        expect(featurePage(f.id), isNotNull, reason: f.key);
        expect(f.status, FeatureStatus.available);
      }
      expect(toolsIn(FeatureGroup.plan).map((f) => f.id), [FeatureId.dailyPlanner, FeatureId.notes, FeatureId.completed, FeatureId.routines]);
      expect(upcomingIn(FeatureGroup.plan).map((f) => f.id), isNot(contains(FeatureId.notes)));
    });
  });

  group('screens', () {
    late FakeRecordsRepository repo;
    late NoopReminderScheduler scheduler;
    late BoloDatabase db;
    final open = <BoloDatabase>[];

    /// Drift streams leave a zero-length timer when the widgets go away, and
    /// closing the database must run outside the fake clock.
    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      for (final d in open) {
        await tester.runAsync(d.close);
      }
      open.clear();
    }

    Future<void> pump(WidgetTester tester, Widget home, {String lang = 'en', Size size = const Size(400, 800), double scale = 1}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'settings.locale': lang});
      final prefs = await SharedPreferences.getInstance();
      if (open.isNotEmpty) await finish(tester);
      db = BoloDatabase(NativeDatabase.memory());
      open.add(db);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => _now),
          recordsRepositoryProvider.overrideWithValue(repo),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          notesRepositoryProvider.overrideWith((ref) => NotesRepository(db, ownerScope: 'device:d1', deviceId: 'd1', clock: () => _now)),
        ],
        child: MaterialApp(
          theme: BoloTheme.dark(),
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, c) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: c!),
          home: home,
        ),
      ));
      await tester.pumpAndSettle();
    }

    setUp(() {
      repo = FakeRecordsRepository();
      scheduler = NoopReminderScheduler();
    });

    testWidgets('planner: real items in sections; ticking a task marks it done', (tester) async {
      repo.tasks['t1'] = TaskItem(id: 't1', title: 'Pay the bill', dueAt: DhakaTime.at(2026, 12, 2, 18));
      repo.tasks['t2'] = TaskItem(id: 't2', title: 'Old report', dueAt: DhakaTime.at(2026, 11, 30, 18));
      repo.tasks['t3'] = const TaskItem(id: 't3', title: 'Someday');
      repo.reminders['r1'] = Reminder(id: 'r1', title: 'Walk', remindAt: DhakaTime.at(2026, 11, 1, 7), repeat: ReminderRepeat.daily);
      await pump(tester, const DailyPlannerScreen());
      expect(find.text(_en.overdue), findsOneWidget);
      expect(find.text(_en.plannerToday), findsOneWidget);
      expect(find.text(_en.plannerAnytime), findsOneWidget);
      for (final title in ['Pay the bill', 'Old report', 'Someday', 'Walk']) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.descendant(of: find.byKey(const ValueKey('plan-r1')), matching: find.byType(Checkbox)), findsNothing,
          reason: 'a repeating reminder is not stopped from the planner');
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('plan-t1')), matching: find.byType(Checkbox)));
      await tester.pumpAndSettle();
      expect(repo.doneCalls, [('t1', true)]);
      await finish(tester);
    });

    testWidgets('planner: an empty day says so (no sample items)', (tester) async {
      await pump(tester, const DailyPlannerScreen(), lang: 'bn');
      expect(find.byKey(const ValueKey('plannerEmpty')), findsOneWidget);
      expect(find.text(_bn.plannerEmpty), findsOneWidget);
      await finish(tester);
    });

    testWidgets('notes: write, save, then delete with confirmation and undo', (tester) async {
      await pump(tester, const NotesScreen());
      expect(find.byKey(const ValueKey('notesEmpty')), findsOneWidget);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('noteSave'));
      expect(tester.widget<TextButton>(save).onPressed, isNull, reason: 'nothing to save yet');
      await tester.enterText(find.byKey(const ValueKey('noteText')), 'Gas bill Thursday\nask the guard');
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Gas bill Thursday'), findsOneWidget);
      final id = (await tester.runAsync(() => db.select(db.notes).getSingle()))!.id;

      await tester.tap(find.byKey(ValueKey('noteMenu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_en.delete).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('noteDeleteConfirm')));
      await tester.pumpAndSettle();
      expect(find.text('Gas bill Thursday'), findsNothing);
      await tester.tap(find.text(_en.undo));
      await tester.pumpAndSettle();
      expect(find.text('Gas bill Thursday'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('notes: leaving with unsaved text asks first', (tester) async {
      await pump(tester, const NotesScreen());
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('noteText')), 'half a thought');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(_en.notesDiscardTitle), findsOneWidget);
      await tester.tap(find.text(_en.notesKeepEditing));
      await tester.pumpAndSettle();
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('noteDiscard')));
      await tester.pumpAndSettle();
      expect(find.byType(NoteEditorScreen), findsNothing);
      expect(await tester.runAsync(() => db.select(db.notes).get()), isEmpty, reason: 'discarded means not saved');
      await finish(tester);
    });

    testWidgets('completed: finished tasks, restore puts a future alarm back', (tester) async {
      repo.tasks['t1'] = TaskItem(
        id: 't1', title: 'Send the form', done: true,
        completedAt: DhakaTime.at(2026, 12, 1, 9), remindAt: DhakaTime.at(2026, 12, 3, 9),
      );
      repo.reminders['r1'] = Reminder(id: 'r1', title: 'Called Karim', remindAt: DhakaTime.at(2026, 12, 1, 15), done: true);
      await pump(tester, const CompletedScreen());
      expect(find.text('Send the form'), findsOneWidget);
      expect(find.text('Called Karim'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('restore-t1')));
      await tester.pumpAndSettle();
      expect(repo.doneCalls, [('t1', false)]);
      expect(scheduler.scheduled, [notificationIdFor('t1')]);
      expect(find.text(_en.completedRestored), findsOneWidget);
      await finish(tester);
    });

    testWidgets('completed: nothing finished yet says so', (tester) async {
      await pump(tester, const CompletedScreen());
      expect(find.byKey(const ValueKey('completedEmpty')), findsOneWidget);
      await finish(tester);
    });

    testWidgets('Plan tab tools open the real screens', (tester) async {
      await pump(tester, const Scaffold(body: TabHeader(FeatureGroup.plan)));
      expect(find.byKey(const ValueKey('tool-notes')), findsOneWidget);
      expect(find.byKey(const ValueKey('feature-notes')), findsNothing, reason: 'not in the Coming soon strip any more');
      await tester.tap(find.byKey(const ValueKey('tool-notes')));
      await tester.pumpAndSettle();
      expect(find.byType(NotesScreen), findsOneWidget);
      await finish(tester);
    });

    for (final lang in ['bn', 'en']) {
      testWidgets('small phone, 2× text, $lang: planner, notes, editor and completed fit', (tester) async {
        repo.tasks['t1'] = TaskItem(id: 't1', title: 'আব্দুর রহমান চৌধুরীর বিদ্যুৎ বিল জমা দেওয়া', dueAt: DhakaTime.at(2026, 12, 2, 18), highPriority: true);
        repo.tasks['t2'] = TaskItem(id: 't2', title: 'Done long task title here', done: true, completedAt: _now);
        repo.reminders['r1'] = Reminder(id: 'r1', title: 'হাঁটতে যাওয়া', remindAt: DhakaTime.at(2026, 11, 1, 7), repeat: ReminderRepeat.weekly);
        for (final screen in [const DailyPlannerScreen(), const CompletedScreen(), const NotesScreen(), const NoteEditorScreen()]) {
          await pump(tester, screen, lang: lang, size: const Size(320, 568), scale: 2);
          expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
        }
        await pump(tester, const Scaffold(body: SingleChildScrollView(child: TabHeader(FeatureGroup.plan))), lang: lang, size: const Size(320, 568), scale: 2);
        expect(tester.takeException(), isNull, reason: 'Plan tools');
        await finish(tester);
      });
    }
  });
}

class _NoteUi implements ToolUi {
  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async => false;

  _NoteUi({this.edit});

  /// What the user does in the review sheet; null = Cancel.
  final String Function(String text)? edit;
  final reviewed = <String>[];
  var opened = 0;

  @override
  Future<String?> reviewNote(String text, {required String lang}) async {
    reviewed.add(text);
    return edit?.call(text);
  }

  @override
  Future<bool> openNotes() async {
    opened++;
    return true;
  }

  @override
  Future<bool> confirm(String question, {required String lang}) async => false;
  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async => null;
  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async => null;
  @override
  Future<CallResult> placeCall(String person) async => CallResult.cancelled;
}
