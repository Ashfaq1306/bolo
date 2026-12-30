// Run as a separate process by the tests, so it can really be killed.
import 'dart:io';

import 'package:bolo_db_encryption_prototype/encrypted_store.dart';
import 'package:bolo_db_encryption_prototype/test_copies.dart';

void main(List<String> args) {
  final dir = Directory(args[0]);
  final stopAt = args.length > 1 ? args[1] : null;
  final store = EncryptedStore(dir, FileVault(File('${dir.path}/key')), onStep: (s) {
    if (s == stopAt) Process.killPid(pid, ProcessSignal.sigkill);
    stdout.writeln('step $s');
  });
  stdout.writeln('ready');
  final r = store.open();
  stdout.writeln('${r.state.name} ${r.problem}');
}
