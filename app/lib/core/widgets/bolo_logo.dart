import 'package:flutter/material.dart';

/// Bolo's logo (v1.9.2): the app icon, the robot in its speech ribbon.
/// With [wordmark] the name stands beside it. The picture and the launcher
/// icons are made from `asset/Bolo_app_icon.png` by `scripts/make_icons.py`.
///
/// The Bolo on Home is not this: it is drawn by `BoloOrb` / `BoloCharacter`.
/// Still, and hidden from screen readers unless it carries the name.
class BoloLogo extends StatelessWidget {
  const BoloLogo({super.key, this.size = 40, this.wordmark = false});
  final double size;
  final bool wordmark;

  static const asset = 'assets/icon/bolo_icon_512.png';

  @override
  Widget build(BuildContext context) {
    final mark = ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          asset,
          width: size,
          height: size,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
    if (!wordmark) return mark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      mark,
      SizedBox(width: size * 0.24),
      Text('Bolo', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: size * 0.62, height: 1.1, letterSpacing: -0.5)),
    ]);
  }
}
