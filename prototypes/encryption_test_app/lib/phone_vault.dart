import 'dart:math';

import 'package:bolo_db_encryption_prototype/encrypted_store.dart';
import 'package:flutter/services.dart';

const phone = MethodChannel('enctest');

/// The Keystore answers asynchronously, the store asks synchronously: so what
/// it says is fetched first. "No key" and "can't tell" stay different.
class PhoneVault implements KeyVault {
  PhoneVault._(this._key, this._problem);
  final String? _key;
  final Object? _problem;

  /// [mayCreate] only when no encrypted database exists yet: otherwise a new
  /// key would hide that the old one is gone.
  static Future<PhoneVault> load(String name, {required bool mayCreate}) async {
    try {
      var key = await phone.invokeMethod<String>('read', {'name': name});
      if (key == null && mayCreate) {
        final random = Random.secure();
        final fresh = [for (var i = 0; i < 32; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
        await phone.invokeMethod<void>('write', {'name': name, 'key': fresh});
        key = await phone.invokeMethod<String>('read', {'name': name});
        if (key != fresh) throw const StoreProblem('key-not-stored');
      }
      return PhoneVault._(key, null);
    } catch (e) {
      return PhoneVault._(null, e);
    }
  }

  @override
  String? read() => _problem != null ? throw const StoreProblem('key-unavailable') : _key;

  @override
  void write(String key) => throw const StoreProblem('key-not-stored');
}
