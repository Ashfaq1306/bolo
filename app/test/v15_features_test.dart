// v1.5: spending insights, conversions and numbers in words, routines,
// several actions in one sentence, find my phone, typing into other apps,
// backup and restore.
import 'dart:convert';

import 'package:bolo_app/core/dhaka_time.dart';
import 'package:bolo_app/data/bolo_database.dart';
import 'package:bolo_app/features/assistant/memory/contact_aliases.dart';
import 'package:bolo_app/features/assistant/routines/routines.dart';
import 'package:bolo_app/features/assistant/tools/assistant_router.dart';
import 'package:bolo_app/features/assistant/tools/conversions.dart';
import 'package:bolo_app/features/assistant/tools/email_draft.dart';
import 'package:bolo_app/features/assistant/tools/phone_tools.dart';
import 'package:bolo_app/features/assistant/tools/records_query.dart';
import 'package:bolo_app/features/assistant/tools/router_v15.dart';
import 'package:bolo_app/features/assistant/tools/tool_bridge.dart';
import 'package:bolo_app/features/assistant/tools/tool_catalog.dart';
import 'package:bolo_app/features/assistant/tools/tool_executor.dart';
import 'package:bolo_app/features/assistant/tools/tool_types.dart';
import 'package:bolo_app/features/backup/backup_service.dart';
import 'package:bolo_app/features/command/on_device_parser.dart';
import 'package:bolo_app/features/money/budgets_savings.dart';
import 'package:bolo_app/features/money/spending_insights.dart';
import 'package:bolo_app/features/records/drift_records_repository.dart';
import 'package:bolo_app/features/records/models.dart';
import 'package:bolo_app/features/shell/feature_registry.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Ui implements ToolUi {
  _Ui({this.answer = true});
  bool answer;
  final asked = <String>[];
  final pages = <String>[];

  @override
  Future<bool> confirm(String question, {required String lang}) async {
    asked.add(question);
    return answer;
  }

  @override
  Future<bool> openPage(String page, {Map<String, Object?> args = const {}}) async {
    pages.add(page);
    return true;
  }

  @override
  Future<bool> openNotes() async => true;
  @override
  Future<ContactChoice?> pickContact(String person, {required ContactKind kind, required String lang, bool choose = false}) async => null;
  @override
  Future<EmailDraft?> reviewEmail(EmailDraft draft, {required String lang}) async => null;
  @override
  Future<String?> reviewNote(String text, {required String lang}) async => null;
  @override
  Future<CallResult> placeCall(String person) async => CallResult.cancelled;
}

Future<ToolExecutor> _executor(FakeToolBridge bridge, {RoutineStore? routines, DateTime? now}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ToolExecutor(
    bridge: bridge,
    aliases: ContactAliasStore(prefs),
    unlockCheck: () async => true,
    routines: routines,
    clock: () => now ?? DhakaTime.at(2026, 12, 6, 22),
  );
}

void main() {
  setUpAll(DhakaTime.ensureInitialized);
  final now = DhakaTime.at(2026, 12, 6, 22);

  group('conversions', () {
    test('Bangladeshi land, weight and everyday units', () {
      expect(convertUnits(5, 'katha', 'sqft'), 3600);
      expect(convertUnits(1, 'bigha', 'katha'), 20);
      expect(convertUnits(1, 'bigha', 'decimal')!.round(), 33);
      expect(convertUnits(2, 'tola', 'g'), closeTo(23.328, 1e-9));
      expect(convertUnits(1, 'maund', 'kg'), closeTo(37.3242, 1e-9));
      expect(convertUnits(1, 'maund', 'seer')!.round(), 40);
      expect(convertUnits(10, 'kg', 'lb'), closeTo(22.046, 0.001));
      expect(convertUnits(100, 'f', 'c'), closeTo(37.78, 0.01));
      expect(convertUnits(37, 'c', 'f'), closeTo(98.6, 0.01));
      expect(convertUnits(66, 'inch', 'cm'), closeTo(167.64, 1e-9));
      expect(convertUnits(2, 'gb', 'mb'), 2048);
      expect(convertUnits(1, 'kg', 'cm'), isNull, reason: 'different kinds never convert');
    });

    test('every unit id is accepted by the tool, and only those', () {
      expect(unitIds, {for (final u in units) u.id});
    });

    test('requests: value, from, to; money sentences are not conversions', () {
      expect(conversionRequest('৫ কাঠা কত বর্গফুট'), {'value': '5', 'from': 'katha', 'to': 'sqft'});
      expect(conversionRequest('how many katha in one bigha'), {'value': '1', 'from': 'bigha', 'to': 'katha'});
      expect(conversionRequest('5 feet 6 inch koto cm'), {'value': '66', 'from': 'inch', 'to': 'cm'});
      expect(conversionRequest('1 kg chal 80 taka'), isNull);
      expect(conversionRequest('email koro 5 mail'), isNull);
      expect(conversionRequest('mon kharap'), isNull);
    });

    test('numbers in words, the way cheques are written', () {
      expect(banglaNumberWords(12500), 'বারো হাজার পাঁচশত');
      expect(banglaNumberWords(150000), 'এক লক্ষ পঞ্চাশ হাজার');
      expect(banglaNumberWords(10000000), 'এক কোটি');
      expect(banglaNumberWords(101), 'একশত এক');
      expect(banglaNumberWords(99), 'নিরানব্বই');
      expect(englishNumberWords(2450), 'two thousand four hundred fifty');
      expect(englishNumberWords(150075), 'one lakh fifty thousand seventy-five');
      expect(numberWordsRequest('১২৫০০ টাকা কথায় লিখে দাও'), {'value': '12500', 'taka': true});
      expect(numberWordsRequest('15750 taka kothay likhe dao'), {'value': '15750', 'taka': true});
      expect(numberWordsRequest('15750 taka kothay'), isNull, reason: '"kothay" alone means "where"');
    });
  });

  group('spending insights', () {
    Expense e(String id, int taka, DateTime at, [ExpenseCategory c = ExpenseCategory.food]) =>
        Expense(id: id, amountPoisha: taka * 100, spentAt: at, category: c);

    test('this month against the same point last month, top category, what grew, estimate', () {
      final list = [
        // November, up to the 6th: 1,000 food + 500 transport; later in November: 9,000.
        e('n1', 1000, DhakaTime.at(2026, 11, 3, 12)),
        e('n2', 500, DhakaTime.at(2026, 11, 5, 12), ExpenseCategory.transport),
        e('n3', 9000, DhakaTime.at(2026, 11, 20, 12)),
        // December 1st–6th.
        e('d1', 800, DhakaTime.at(2026, 12, 1, 9)),
        e('d2', 1200, DhakaTime.at(2026, 12, 2, 9), ExpenseCategory.transport),
        e('d3', 300, DhakaTime.at(2026, 12, 6, 9)),
      ];
      final i = SpendingInsights.compute(now: now, expenses: list);
      expect(i.thisMonth, 230000);
      expect(i.lastMonthSamePoint, 150000);
      expect(i.lastMonthTotal, 1050000);
      expect(i.changePercent, 53);
      expect(i.top!.key, ExpenseCategory.transport);
      expect(i.biggestRise!.category, ExpenseCategory.transport, reason: '500 → 1,200');
      expect(i.projected, isNull, reason: 'too early: day 6, 3 expenses');
      final en = i.describe('en');
      expect(en, contains('53% more than by this point last month'));
      expect(en, contains('transport'));
      expect(i.describe('bn'), contains('৫৩% বেশি'));
    });

    test('an estimate only after a week with enough expenses, labelled as one', () {
      final list = [for (var d = 1; d <= 10; d++) e('x$d', 100, DhakaTime.at(2026, 12, d, 9))];
      final i = SpendingInsights.compute(now: DhakaTime.at(2026, 12, 10, 22), expenses: list);
      expect(i.projected, 100 * 100 * 31);
      expect(i.describe('en'), contains('an estimate'));
    });

    test('no records: says so, never invents numbers', () {
      final i = SpendingInsights.compute(now: now, expenses: const []);
      expect(i.isEmpty, isTrue);
      expect(i.describe('en'), contains('nothing to analyse'));
    });

    test('budgets over and near are named', () {
      final i = SpendingInsights.compute(
        now: now,
        expenses: [e('a', 900, DhakaTime.at(2026, 12, 2, 9))],
        budgets: const [Budget(id: 'b', category: ExpenseCategory.food, limitPoisha: 80000)],
      );
      expect(i.over.single.budget.category, ExpenseCategory.food);
      expect(i.describe('en'), contains('Over budget: food'));
    });

    test('the records reader keeps last month for comparisons', () {
      expect(expensesSince(now), DhakaTime.at(2026, 11, 1));
      expect(recordQuery('where is my money going'), RecordQueries.spendingInsights);
      expect(recordQuery('lunch 250 taka'), isNull);
    });
  });

  group('routines', () {
    test('defaults, saving a change, reset; a stored value is checked', () async {
      SharedPreferences.setMockInitialValues({});
      final store = RoutineStore(await SharedPreferences.getInstance());
      final night = store.load(RoutineIds.night);
      expect(night.steps.firstWhere((s) => s.kind == StepKinds.alarm).on, isFalse, reason: 'no alarm unless the user sets one');
      final i = night.steps.indexWhere((s) => s.kind == StepKinds.alarm);
      await store.save(night.withStep(i, night.steps[i].copyWith(on: true, value: 5 * 60 + 45)));
      final saved = store.load(RoutineIds.night).steps.firstWhere((s) => s.kind == StepKinds.alarm);
      expect((saved.on, saved.value), (true, 345));
      await store.reset(RoutineIds.night);
      expect(store.load(RoutineIds.night).steps.firstWhere((s) => s.kind == StepKinds.alarm).on, isFalse);
      expect(RoutineStep.fromJson({'kind': 'ringer', 'mode': 'loud'}), isNull);
      expect(RoutineStep.fromJson({'kind': 'alarm', 'value': 9999}), isNull);
      expect(RoutineStep.fromJson({'kind': 'rm -rf'}), isNull);
    });

    test('night routine: silent falls back to vibrate without DND access; brightness skipped without access; says what really happened', () async {
      final bridge = FakeToolBridge({
        'ringerMode': (a) => a['mode'] == 'silent' ? {'status': 'needs_access'} : {'status': 'done'},
        'brightness': (_) => {'status': 'needs_access'},
        'musicActive': (_) => true,
        'mediaKey': (_) => {'status': 'sent'},
        'torchState': (_) => {'on': false},
      });
      final ex = await _executor(bridge);
      final r = await ex.run(const ToolCall(Tools.routine, {'name': 'night'}, lang: 'en'), _Ui());
      expect(r.status, ToolStatus.done);
      expect(r.message.toLowerCase(), contains('phone on vibrate'));
      expect(r.message, contains('music paused'));
      expect(r.message, isNot(contains('torch off')), reason: 'the torch was already off');
      expect(r.message, contains('Do Not Disturb'));
      expect(r.message, contains('Phone access'));
      expect(bridge.calls, isNot(contains(startsWith('openAccess'))), reason: 'no settings page opens in the middle of a routine');
      expect(bridge.calls, isNot(contains(startsWith('setAlarm'))));
    });

    test('focus routine starts its timer in the Clock app', () async {
      final bridge = FakeToolBridge({
        'ringerMode': (_) => {'status': 'done'},
        'musicActive': (_) => false,
        'setTimer': (_) => 'handed_off',
      });
      final ex = await _executor(bridge);
      final r = await ex.run(const ToolCall(Tools.routine, {'name': 'focus'}, lang: 'bn'), _Ui());
      expect(bridge.calls, contains(startsWith('setTimer:seconds=1500')));
      expect(r.message, contains('২৫ মিনিটের টাইমার'));
    });
  });

  group('several actions in one sentence', () {
    test('only complete phone actions; app-opening ones only last; never calls or messages', () {
      expect(sequenceSteps('torch jalao tarpor volume barao', now)!.map((s) => s.id), [Tools.flashlight, Tools.volume]);
      expect(sequenceSteps('set brightness to 40% then play arijit songs', now)!.last.id, Tools.playMedia);
      expect(sequenceSteps('youtube kholo ar torch jalao', now), isNull);
      expect(sequenceSteps('torch jalao ar rahim ke call dao', now), isNull);
      expect(sequenceSteps('bhat ar dal 120 taka', now), isNull);
      expect(sequenceSteps('alarm dao tarpor torch jalao', now), isNull, reason: 'the alarm has no time yet');
      expect(routeCommand('torch jalao tarpor volume barao', now)!.args['count'], 2);
    });

    test('runs each step in order through the normal checks and reports each', () async {
      final bridge = FakeToolBridge({
        'torch': (_) => {'status': 'done'},
        'torchState': (_) => {'on': true},
        'volume': (_) => {'status': 'done', 'percent': 60},
      });
      final ex = await _executor(bridge);
      final call = routeCommand('torch jalao tarpor volume barao', now)!;
      final r = await ex.run(call, _Ui());
      expect(r.status, ToolStatus.done);
      expect(bridge.calls.where((c) => c.startsWith('torch:') || c.startsWith('volume:')).toList(), ['torch:on=true', 'volume:action=up,percent=null']);
      expect(r.message, contains('টর্চ'));
      expect(r.message, contains('৬০'));
    });
  });

  group('find my phone, typing, backup (tools)', () {
    test('find my phone rings and shows the "Found it" screen; works while locked', () async {
      final bridge = FakeToolBridge({'findPhone': (_) => 'ringing'});
      SharedPreferences.setMockInitialValues({});
      final ex = ToolExecutor(
        bridge: bridge,
        aliases: ContactAliasStore(await SharedPreferences.getInstance()),
        unlockCheck: () async => false,
      );
      final ui = _Ui();
      final r = await ex.run(const ToolCall(Tools.findPhone, {}, lang: 'en'), ui);
      expect(r.status, ToolStatus.handedOff);
      expect(ui.pages, ['find_phone']);
      expect(isFindPhoneRequest('phone e gaan bajao'), isFalse);
    });

    test('typing asks first, refuses secrets before asking, never presses anything', () async {
      final bridge = FakeToolBridge({'screenAction': (_) => {'status': 'done', 'app': 'Messages'}});
      final ex = await _executor(bridge);
      final ui = _Ui();
      final r = await ex.run(const ToolCall(Tools.screenControl, {'action': 'type', 'text': 'on my way'}, lang: 'en'), ui);
      expect(ui.asked.single, contains('on my way'));
      expect(r.status, ToolStatus.handedOff);
      expect(bridge.calls.single, 'screenAction:action=type,text=on my way');

      final ui2 = _Ui();
      final r2 = await ex.run(const ToolCall(Tools.screenControl, {'action': 'type', 'text': 'my password is hunter22'}, lang: 'en'), ui2);
      expect(r2.status, ToolStatus.unsupported);
      expect(ui2.asked, isEmpty);
      expect(looksSecret('4111 1111 1111 1111'), isTrue);
      expect(looksSecret('01712345678'), isFalse, reason: 'a phone number may be typed');

      final no = _Ui(answer: false);
      final r3 = await ex.run(const ToolCall(Tools.screenControl, {'action': 'type', 'text': 'hello there'}, lang: 'en'), no);
      expect(r3.status, ToolStatus.cancelled);
    });

    test('type requests keep the words; messages and notes keep their meaning', () {
      expect(typeTextRequest('Type: see you at five'), 'see you at five');
      expect(typeTextRequest('ami aschi type koro'), 'ami aschi');
      expect(typeTextRequest('rahim ke likho je ami aschi'), isNull);
      expect(routeCommand('note koro dudh kinte hobe', now)!.id, Tools.addNote);
      expect(backupRequest('google drive e backup koro'), isNull);
    });

    test('convert and number_words tools answer on the phone', () async {
      final ex = await _executor(FakeToolBridge());
      final r = await ex.run(const ToolCall(Tools.convert, {'value': '5', 'from': 'katha', 'to': 'sqft'}, lang: 'bn'), _Ui());
      expect(r.message, contains('৩,৬০০ বর্গফুট'));
      expect(r.message, contains('৭২০'));
      final w = await ex.run(const ToolCall(Tools.numberWords, {'value': '12500', 'taka': true}, lang: 'bn'), _Ui());
      expect(w.message, contains('বারো হাজার পাঁচশত টাকা মাত্র'));
      expect(w.message, contains('Twelve thousand five hundred taka only'));
    });

    test('the new capabilities are available in the registry', () {
      for (final id in [FeatureId.routines, FeatureId.financeInsights, FeatureId.conversions, FeatureId.dataManagement, FeatureId.findPhone, FeatureId.typeByVoice, FeatureId.multiCommand]) {
        expect(featureById(id).status, FeatureStatus.available, reason: id.name);
      }
    });
  });

  group('backup and restore', () {
    late BoloDatabase db;
    setUp(() => db = BoloDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('round trip: export, then restore into an empty phone (with a new owner) and again (nothing doubles)', () async {
      final repo = DriftRecordsRepository(db, ownerScope: 'device:old', deviceId: 'old', clock: () => now);
      await repo.saveExpense(Expense(id: 'e1', amountPoisha: 25000, spentAt: now, category: ExpenseCategory.food, note: 'lunch'));
      await repo.saveTask(const TaskItem(id: 't1', title: 'Pay rent'));
      final backup = await BackupService(db, ownerScope: 'device:old', clock: () => now).export(appVersion: '1.5.0');
      expect(BackupService.liveCounts(backup)['expenses'], 1);
      final bytes = BackupService.encode(backup);

      final other = BoloDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final service = BackupService(other, ownerScope: 'device:new');
      final decoded = service.decode(bytes)!;
      final r = await service.restore(decoded);
      expect((r.added, r.updated), (2, 0));
      final mine = DriftRecordsRepository(other, ownerScope: 'device:new', deviceId: 'new', clock: () => now);
      final expenses = await mine.watchExpensesSince(DhakaTime.at(2026, 12, 1)).first;
      expect(expenses.single.note, 'lunch');
      final again = await service.restore(decoded);
      expect((again.added, again.updated, again.kept), (0, 0, 2));
    });

    test('a newer copy on the phone is kept; an older one is updated', () async {
      final repo = DriftRecordsRepository(db, ownerScope: 'device:a', deviceId: 'a', clock: () => now);
      await repo.saveExpense(Expense(id: 'e1', amountPoisha: 100, spentAt: now));
      final service = BackupService(db, ownerScope: 'device:a');
      final backup = await service.export();
      final rows = ((backup['tables'] as Map)['expenses'] as List).cast<Map<String, Object?>>();
      rows.single['amount_minor'] = 999;
      rows.single['updated_at'] = (rows.single['updated_at'] as int) + 1000;
      final r = await service.restore(backup);
      expect(r.updated, 1);
      final row = await db.customSelect("SELECT * FROM expenses WHERE id = 'e1'").getSingle();
      expect(row.data.values, contains(999));
    });

    test('rejects other files, newer formats and unknown columns', () async {
      final service = BackupService(db, ownerScope: 'device:a');
      expect(service.decode(utf8.encode('hello')), isNull);
      expect(service.decode(utf8.encode(jsonEncode({'format': 'bolo-backup', 'version': 99, 'schema': 4, 'tables': {}}))), isNull);
      expect(service.decode(utf8.encode(jsonEncode({'format': 'bolo-backup', 'version': 1, 'schema': 99, 'tables': {}}))), isNull);
      final evil = {
        'format': 'bolo-backup',
        'version': 1,
        'schema': 4,
        'tables': {
          'expenses': [
            {'id': 'x; DROP TABLE expenses', 'updated_at': 1, 'owner_scope': 'device:a', 'evil) VALUES (1); --': 1},
          ],
          'app_meta': [
            {'id': 'k', 'updated_at': 1},
          ],
        },
      };
      // Unknown columns never reach the SQL; the row lacks required columns, so the transaction fails as a whole.
      await expectLater(service.restore(evil), throwsA(anything));
      expect(await db.customSelect('SELECT COUNT(*) AS n FROM expenses').getSingle().then((r) => r.data['n']), 0);
    });
  });

  test('Banglish routine words get a Bangla reply; "remind koro" is not part of the title (found on the emulator)', () {
    expect(replyLanguage('ghumate jacchi'), 'bn');
    expect(replyLanguage('meeting sesh'), 'bn');
    expect(replyLanguage("I'm going to sleep now"), 'en');
    expect(parseOnDevice('kal sokal 9 tay doctor er kache jete hobe remind koro', now)['title'], 'doctor er kache jete hobe');
    // "4 tay e…" took the first letter of the next word ("lectric bill").
    expect(parseOnDevice('porshu bikal 4 tay electric bill dite hobe remind koro', now)['title'], 'electric bill dite hobe');
    expect(parseOnDevice('kal sokal e office jabo mone koriye dio', now)['title'], 'office jabo');
  });

  test('budget model used by insights is the same one Budgets uses', () {
    expect(BudgetProgress.nearShare, 0.8);
  });
}
