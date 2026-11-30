import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Calls the Android tool methods in DeviceTools.kt / MainActivity.kt.
abstract class ToolBridge {
  /// Null when the method isn't available (tests, iOS) or Android threw.
  Future<Object?> invoke(String method, [Map<String, Object?> args = const {}]);
}

class ChannelToolBridge implements ToolBridge {
  static const _channel = MethodChannel('bolo/device');

  @override
  Future<Object?> invoke(String method, [Map<String, Object?> args = const {}]) async {
    try {
      return await _channel.invokeMethod<Object?>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('bolo/device $method failed: ${e.code}');
      return null;
    }
  }
}

/// Records calls and returns scripted answers (tests).
class FakeToolBridge implements ToolBridge {
  FakeToolBridge([Map<String, Object? Function(Map<String, Object?> args)>? answers]) : answers = answers ?? {};
  final Map<String, Object? Function(Map<String, Object?> args)> answers;
  final calls = <String>[];

  @override
  Future<Object?> invoke(String method, [Map<String, Object?> args = const {}]) async {
    calls.add(args.isEmpty ? method : '$method:${args.entries.map((e) => '${e.key}=${e.value}').join(',')}');
    return answers[method]?.call(args);
  }
}

/// "01712345678" / "+880 1712-345678" -> "8801712345678" (WhatsApp wants
/// the international number without "+" or leading zeros).
String whatsappDigits(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('00')) d = d.substring(2);
  if (d.length == 11 && d.startsWith('01')) return '88$d'; // Bangladesh mobile
  if (d.length == 10 && d.startsWith('1')) return '880$d';
  return d;
}
