// Times on this computer, not on a phone: for comparing the steps.
import 'dart:io';

import 'package:bolo_db_encryption_prototype/encrypted_store.dart';
import 'package:bolo_db_encryption_prototype/test_copies.dart';
import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  final fixture = args[0];
  for (final rows in [100, 1000, 5000]) {
    final dir = Directory.systemTemp.createTempSync('bolo_enc_measure');
    final plain = File('${dir.path}/bolo.sqlite');
    makePlain(plain, fixture, 3, rows: rows);
    final vault = FileVault(File('${dir.path}/key'));
    final w = Stopwatch()..start();
    final at = <String, int>{};
    var last = 'start';
    var since = 0;
    void mark(String s) {
      at[last] = w.elapsedMilliseconds - since;
      since = w.elapsedMilliseconds;
      last = s;
    }

    final s = EncryptedStore(dir, vault, onStep: mark).open();
    mark('end');
    final tables = sqlite3.open(plain.path);
    final n = tables.select("SELECT name FROM sqlite_master WHERE type = 'table'").length;
    tables.close();
    print('${rows * n} records, ${plain.lengthSync() ~/ 1024} KB plain, ${s.file.lengthSync() ~/ 1024} KB encrypted: '
        '${w.elapsedMilliseconds} ms $at');

    int time(void Function() f) {
      final all = [for (var i = 0; i < 9; i++) (Stopwatch()..start())..also(f)].map((w) => w.elapsedMicroseconds).toList()..sort();
      return all[4];
    }

    void read(String path, String? key) {
      final db = sqlite3.open(path);
      if (key != null) EncryptedStore.unlock(db, key);
      db.select('SELECT * FROM expenses');
      db.select("SELECT count(*) FROM reminders WHERE title LIKE '%x%'");
      db.close();
    }

    void write(String path, String? key) {
      final db = sqlite3.open(path);
      if (key != null) EncryptedStore.unlock(db, key);
      for (var i = 0; i < 20; i++) {
        db.execute('UPDATE expenses SET amount_minor = amount_minor + 1 WHERE id = ?', ['id-$i']);
      }
      db.close();
    }

    print('  open and read (µs): plain ${time(() => read(plain.path, null))}, encrypted ${time(() => read(s.file.path, s.key))}');
    print('  open and 20 saves (µs): plain ${time(() => write(plain.path, null))}, encrypted ${time(() => write(s.file.path, s.key))}');
    print('  a later start, plain file still kept (µs): ${time(() => EncryptedStore(dir, vault, keepPlainFor: 1000).open())}');
    dir.deleteSync(recursive: true);
  }
}

extension on Stopwatch {
  void also(void Function() f) {
    f();
    stop();
  }
}
