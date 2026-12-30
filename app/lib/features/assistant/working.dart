import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether Bolo is carrying out a request (looking up the weather, reading
/// the calendar…), so Home can say "thinking" instead of looking idle.
///
/// It turns on after [delay]: most actions finish sooner, and a flash of
/// "thinking" would only be noise.
class WorkingNotifier extends Notifier<bool> {
  static const delay = Duration(milliseconds: 200);
  int _running = 0;
  Timer? _timer;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return false;
  }

  Future<T> during<T>(Future<T> Function() work) async {
    if (++_running == 1) _timer = Timer(delay, () => state = true);
    try {
      return await work();
    } finally {
      if (--_running == 0) {
        _timer?.cancel();
        if (ref.mounted) state = false;
      }
    }
  }
}

final workingProvider = NotifierProvider<WorkingNotifier, bool>(WorkingNotifier.new);
