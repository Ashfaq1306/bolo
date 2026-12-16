import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../assistant/tools/tool_bridge.dart';
import '../assistant/tools/tool_providers.dart';
import '../voice/bolo_character.dart';

/// "Where is my phone?" (v1.5): shown while the phone rings. One big button
/// (or a tap anywhere) stops it; it also closes itself when the ringing
/// stops on its own after 30 seconds. Bolo calls out (the speaking face),
/// still under reduced motion.
class FindPhoneScreen extends ConsumerStatefulWidget {
  const FindPhoneScreen({super.key});

  @override
  ConsumerState<FindPhoneScreen> createState() => _FindPhoneScreenState();
}

class _FindPhoneScreenState extends ConsumerState<FindPhoneScreen> {
  late final ToolBridge _bridge = ref.read(toolBridgeProvider);
  Timer? _watch;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _bridge; // read while mounted (never `ref` in dispose)
    _watch = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (await _bridge.invoke('findPhoneRinging') == false) _close(stop: false);
    });
  }

  @override
  void dispose() {
    _watch?.cancel();
    if (!_closed) _bridge.invoke('findPhoneStop');
    super.dispose();
  }

  void _close({bool stop = true}) {
    if (_closed) return;
    _closed = true;
    _watch?.cancel();
    if (stop) _bridge.invoke('findPhoneStop');
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final en = Localizations.localeOf(context).languageCode == 'en';
    final theme = Theme.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_closed) {
          _closed = true;
          _bridge.invoke('findPhoneStop');
        }
      },
      child: Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _close,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.xxl),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const BoloCharacter(key: ValueKey('findPhoneBolo'), expression: FaceExpression.speaking, size: 200),
                  const SizedBox(height: Space.xxl),
                  Text(en ? 'Here I am!' : 'এই যে আমি!', style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: Space.sm),
                  Text(
                    en ? 'Ringing for up to 30 seconds.' : '৩০ সেকেন্ড পর্যন্ত বাজবে।',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: Space.xxxl),
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: FilledButton.icon(
                      key: const ValueKey('foundPhone'),
                      onPressed: _close,
                      icon: const Icon(Icons.check_circle_rounded),
                      label: Text(en ? 'Found it' : 'পেয়েছি', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onPrimary)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
