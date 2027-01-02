import 'package:flutter/material.dart';

/// A dialog's text controllers, for exactly as long as the dialog is on the
/// screen. Throwing them away when showDialog() returns is too early: it is
/// still fading out then, and the closing keyboard draws it again (v1.9.6).
class WithTextControllers extends StatefulWidget {
  const WithTextControllers({super.key, required this.texts, required this.builder});

  /// What each field starts with.
  final List<String> texts;
  final Widget Function(BuildContext context, StateSetter setState, List<TextEditingController> controllers) builder;

  @override
  State<WithTextControllers> createState() => _WithTextControllersState();
}

class _WithTextControllersState extends State<WithTextControllers> {
  late final _controllers = [for (final t in widget.texts) TextEditingController(text: t)];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, setState, _controllers);
}
