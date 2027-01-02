// TEST APP (docs/42 § 42.7): the encrypted database and the Android Keystore
// on a real phone. Made-up records only; no internet permission; not Bolo.
import 'dart:convert';
import 'dart:io';

import 'package:bolo_db_encryption_prototype/encrypted_store.dart';
import 'package:bolo_db_encryption_prototype/test_copies.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import 'checks.dart';
import 'phone_vault.dart';

void main() => runApp(MaterialApp(theme: ThemeData(colorSchemeSeed: Colors.indigo), home: const Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final _report = <String>[];
  bool _busy = true;
  late Directory _base, _main;
  late String _fixture;

  @override
  void initState() {
    super.initState();
    _run(_start);
  }

  void _say(String s) {
    debugPrint('ENCTEST $s');
    setState(() => _report.add(s));
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      _say('FAIL: ${e.runtimeType}'); // not the message: it can hold the key
    }
    if (mounted) setState(() => _busy = false);
  }

  File get _expected => File(p.join(_main.path, 'expected.json'));

  /// Every start: are the records from last time still there?
  Future<void> _start() async {
    _base = Directory((await phone.invokeMethod<String>('dir'))!);
    _main = Directory(p.join(_base.path, 'main'))..createSync(recursive: true);
    final sql = File(p.join(_base.path, 'schema.sql'))..writeAsStringSync(await rootBundle.loadString('assets/schema_v3.sql'));
    _fixture = sql.path;
    final ph = (await phone.invokeMapMethod<String, Object?>('phone'))!;
    _say('${ph['model']}, Android ${ph['android']}, ${ph['abi']}');
    if (!_expected.existsSync()) {
      final s = File(p.join(_main.path, 'bolo.enc.sqlite')).existsSync();
      final key = await PhoneVault.load('main', mayCreate: false);
      String? found;
      try {
        found = key.read() == null ? 'no key' : 'a key';
      } catch (_) {
        found = 'a key that cannot be read';
      }
      return _say('New install: ${s ? 'a database' : 'no database'}, $found. Tap 1.');
    }
    final e = jsonDecode(_expected.readAsStringSync()) as Map<String, Object?>;
    final w = Stopwatch()..start();
    final s = (await storeIn(_main, 'main')).open();
    w.stop();
    if (s.state == StoreState.locked) return _say('LOCKED (${s.problem}): the key is gone, the file is kept. Restore a backup: tap 5.');
    if (s.state != StoreState.encrypted) return _say('FAIL: ${s.state.name} (${s.problem})');
    final ok = same((e['print']! as Map).cast<String, String>(), printOf(s));
    final starts = (e['starts']! as int) + 1;
    final boots = (ph['boots']! as int) - (e['boots']! as int);
    _expected.writeAsStringSync(jsonEncode({...e, 'starts': starts}), flush: true);
    _say('${ok ? 'PASS' : 'FAIL'}: every record ${ok ? 'still there' : 'NOT the same'}. Start $starts, $boots phone restarts since they were made, '
        'plain file ${File(p.join(_main.path, 'bolo.sqlite')).existsSync() ? 'still kept' : 'deleted'}, opened in ${w.elapsedMilliseconds} ms');
  }

  Future<void> _remember(OpenedStore s) async {
    final ph = (await phone.invokeMapMethod<String, Object?>('phone'))!;
    _expected.writeAsStringSync(jsonEncode({'print': printOf(s), 'starts': 0, 'boots': ph['boots']}), flush: true);
  }

  Future<void> _empty() async {
    _main.deleteSync(recursive: true);
    _main.createSync(recursive: true);
    await phone.invokeMethod<void>('forget', {'name': 'main'});
  }

  Future<void> _make() async {
    await _empty();
    makePlain(File(p.join(_main.path, 'bolo.sqlite')), _fixture, 3, rows: 100);
    final s = (await storeIn(_main, 'main')).open();
    if (s.state != StoreState.encrypted) return _say('FAIL: ${s.problem}');
    await _remember(s);
    _say('Made-up records are encrypted. Key kept in: ${await phone.invokeMethod<String>('where', {'name': 'main'})}. '
        'Now close the app, or restart the phone, and open it again.');
  }

  Future<void> _checks() async {
    for (final (what, ok, note) in await runChecks(_base, _fixture)) {
      _say('${ok ? 'PASS' : 'FAIL'}: $what${note.isEmpty ? '' : ' ($note)'}');
    }
  }

  Future<void> _speed() async {
    for (final l in await measure(_base, _fixture)) {
      _say(l);
    }
  }

  Future<void> _save() async {
    final s = (await storeIn(_main, 'main')).open();
    if (s.state != StoreState.encrypted) return _say('FAIL: ${s.state.name} (${s.problem})');
    final db = openKeyed(s);
    final text = exportAll(db);
    db.close();
    final r = await phone.invokeMethod<String>('saveFile', {'text': jsonEncode({'print': printOf(s), 'all': jsonDecode(text)})});
    _say(r == null ? 'Backup not saved' : 'Backup saved. Now uninstall, install again, and tap 5.');
  }

  Future<void> _restore() async {
    final text = await phone.invokeMethod<String>('openFile');
    if (text == null) return _say('No file chosen');
    final b = jsonDecode(text) as Map<String, Object?>;
    final all = jsonEncode(b['all']);
    await _empty();
    final s = (await storeIn(_main, 'main')).open();
    final db = openKeyed(s);
    importAll(db, all);
    db.close();
    final ok = same((b['print']! as Map).cast<String, String>(), printOf(s));
    if (ok) await _remember(s);
    _say('${ok ? 'PASS' : 'FAIL'}: backup restored under a new key, every record ${ok ? 'the same' : 'NOT the same'}');
  }

  Future<void> _lose() async {
    await phone.invokeMethod<void>('loseKeystoreKey', {'name': 'main'});
    final s = (await storeIn(_main, 'main')).open();
    _say('${s.state == StoreState.locked ? 'PASS' : 'FAIL'}: without the Keystore key: ${s.state.name} (${s.problem}). Only the backup helps now: tap 5.');
  }

  @override
  Widget build(BuildContext context) {
    Widget b(String t, Future<void> Function() f) =>
        Padding(padding: const EdgeInsets.only(bottom: 6), child: FilledButton.tonal(onPressed: _busy ? null : () => _run(f), child: Text(t)));
    return Scaffold(
      appBar: AppBar(title: const Text('Encryption test')),
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(padding: EdgeInsets.all(12), child: Text('Made-up records only. This is not Bolo.')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              b('1. Make records and encrypt them', _make),
              b('2. Run all checks', _checks),
              b('3. Measure the speed', _speed),
              b('4. Save a backup file', _save),
              b('5. Restore a backup file', _restore),
              b('6. Pretend the Keystore lost the key', _lose),
              OutlinedButton(
                onPressed: () => Clipboard.setData(ClipboardData(text: _report.join('\n'))),
                child: const Text('Copy the report'),
              ),
            ]),
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(12), children: [
              for (final r in _report.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(r, style: TextStyle(fontSize: 13, color: r.startsWith('FAIL') ? Colors.red : r.startsWith('PASS') ? Colors.green.shade800 : null)),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
