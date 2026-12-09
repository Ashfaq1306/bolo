import 'package:flutter/material.dart';

/// Bolo's design system (v1.6): brand colours, semantic colours per theme,
/// type scale, spacing and radii, and the Material component themes built
/// from them. Screens read colours from `Theme.of(context).colorScheme` or
/// [BoloPalette] (`context.palette`), never from hex values of their own.
///
/// The brand comes from the app icon: a deep-indigo night (#011A62), the
/// sky-blue speech-bubble ring, Bolo's glowing blue face, teal as the action
/// accent, and the icon's yellow "spark" marks used sparingly.
class BoloColors {
  BoloColors._();

  // Brand (theme-independent; the assistant character uses these too).
  static const indigo = Color(0xFF011A62); // primary brand background
  static const indigoDeep = Color(0xFF010F3D);
  static const indigoBright = Color(0xFF15339F);
  static const sky = Color(0xFF4DA8FF); // the icon's speech-bubble ring
  static const skyLight = Color(0xFF9AD4FF);
  static const faceGlow = Color(0xFF6FD0FF); // Bolo's eyes and smile
  static const teal = Color(0xFF2DD4BF);
  static const tealDeep = Color(0xFF0F766E);
  static const spark = Color(0xFFFFC53D); // the icon's yellow marks
}

/// Spacing scale (logical pixels). Use these instead of ad-hoc numbers.
class Space {
  Space._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Left/right margin of every screen's content.
  static const double screen = 20;
  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(screen, sm, screen, xxxl);
}

/// Corner radii. Cards, inputs and buttons each use one value everywhere.
class Radii {
  Radii._();
  static const double sm = 10; // chips, badges' inner shapes
  static const double md = 14; // buttons, inputs
  static const double lg = 18; // cards
  static const double xl = 24; // dialogs
  static const double sheet = 28; // bottom sheets (top corners)
}

/// Semantic colours that Material's [ColorScheme] doesn't have. Different
/// values per theme, chosen for contrast on that theme's surfaces.
@immutable
class BoloPalette extends ThemeExtension<BoloPalette> {
  const BoloPalette({
    required this.accent,
    required this.sky,
    required this.spark,
    required this.success,
    required this.warning,
    required this.info,
    required this.live,
    required this.receive,
    required this.pay,
    required this.userBubble,
    required this.onUserBubble,
    required this.assistantBubble,
    required this.heroGlow,
    required this.stars,
  });

  /// Teal: positive actions, "working" icons, tasks.
  final Color accent;

  /// Sky blue: the assistant's own colour, information.
  final Color sky;

  /// Yellow/amber: reminders, highlights (the icon's spark marks).
  final Color spark;
  final Color success;
  final Color warning;
  final Color info;

  /// The microphone is live (recording indicator).
  final Color live;

  /// Money direction colours. Always paired with an icon and a label,
  /// never colour alone (accessibility).
  final Color receive;
  final Color pay;

  final Color userBubble;
  final Color onUserBubble;
  final Color assistantBubble;

  /// Soft light behind Bolo on Home.
  final Color heroGlow;

  /// The night-sky dots on Home (transparent in the light theme).
  final Color stars;

  static const dark = BoloPalette(
    accent: BoloColors.teal,
    sky: Color(0xFF6CB8FF),
    spark: Color(0xFFFFC53D),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    info: Color(0xFF6CB8FF),
    live: Color(0xFFFF7A90),
    receive: Color(0xFF34D399),
    pay: Color(0xFFFB7185),
    userBubble: Color(0xFF173A8F),
    onUserBubble: Color(0xFFEEF2FF),
    assistantBubble: Color(0xFF0A2675),
    heroGlow: Color(0xFF2E7BFF),
    stars: Color(0xFFDCE6FF),
  );

  static const light = BoloPalette(
    accent: BoloColors.tealDeep,
    sky: Color(0xFF1D64D8),
    spark: Color(0xFFA16207),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    info: Color(0xFF1D64D8),
    live: Color(0xFFD6336C),
    receive: Color(0xFF15803D),
    pay: Color(0xFFBE123C),
    userBubble: BoloColors.indigoBright,
    onUserBubble: Color(0xFFFFFFFF),
    assistantBubble: Color(0xFFFFFFFF),
    heroGlow: Color(0xFF8FC2FF),
    stars: Color(0x00000000),
  );

  @override
  BoloPalette copyWith() => this;

  @override
  BoloPalette lerp(BoloPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return BoloPalette(
      accent: c(accent, other.accent),
      sky: c(sky, other.sky),
      spark: c(spark, other.spark),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      info: c(info, other.info),
      live: c(live, other.live),
      receive: c(receive, other.receive),
      pay: c(pay, other.pay),
      userBubble: c(userBubble, other.userBubble),
      onUserBubble: c(onUserBubble, other.onUserBubble),
      assistantBubble: c(assistantBubble, other.assistantBubble),
      heroGlow: c(heroGlow, other.heroGlow),
      stars: c(stars, other.stars),
    );
  }
}

extension BoloThemeContext on BuildContext {
  BoloPalette get palette => Theme.of(this).extension<BoloPalette>() ?? BoloPalette.dark;
}

class BoloTheme {
  BoloTheme._();

  /// Hind Siliguri covers Bangla and Latin, so mixed sentences use one font
  /// with matching weights.
  static const fontFamily = 'HindSiliguri';

  /// Numbers in totals and tables: equal-width digits so columns line up.
  static const numberFeatures = [FontFeature.tabularFigures()];

  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: BoloColors.teal,
    onPrimary: Color(0xFF00332D),
    primaryContainer: Color(0xFF0B4A55),
    onPrimaryContainer: Color(0xFFB7F5EC),
    secondary: Color(0xFF6CB8FF),
    onSecondary: Color(0xFF00264D),
    secondaryContainer: Color(0xFF173A8F),
    onSecondaryContainer: Color(0xFFD6E6FF),
    tertiary: BoloColors.spark,
    onTertiary: Color(0xFF3A2A00),
    tertiaryContainer: Color(0xFF4A3A10),
    onTertiaryContainer: Color(0xFFFFE6A3),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF4A0A06),
    errorContainer: Color(0xFF5C1A1A),
    onErrorContainer: Color(0xFFFFDAD5),
    surface: BoloColors.indigo,
    onSurface: Color(0xFFEEF2FF),
    onSurfaceVariant: Color(0xFFAFBCE3),
    surfaceDim: Color(0xFF01154F),
    surfaceBright: Color(0xFF1A3A93),
    surfaceContainerLowest: Color(0xFF01124A),
    surfaceContainerLow: Color(0xFF06206C),
    surfaceContainer: Color(0xFF0A2675),
    surfaceContainerHigh: Color(0xFF102E82),
    surfaceContainerHighest: Color(0xFF17378E),
    outline: Color(0xFF4A64B0),
    outlineVariant: Color(0xFF1F3A8C),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFEEF2FF),
    onInverseSurface: Color(0xFF0B1640),
    inversePrimary: BoloColors.tealDeep,
    surfaceTint: Color(0x00000000),
  );

  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: BoloColors.indigoBright,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCE4FF),
    onPrimaryContainer: BoloColors.indigo,
    secondary: BoloColors.tealDeep,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCDF3EC),
    onSecondaryContainer: Color(0xFF04332E),
    tertiary: Color(0xFF8A5A00),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFEFC2),
    onTertiaryContainer: Color(0xFF3A2700),
    error: Color(0xFFC62828),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFF5F7FC),
    onSurface: Color(0xFF0B1433),
    onSurfaceVariant: Color(0xFF4B5679),
    surfaceDim: Color(0xFFE3E8F3),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFEEF2FA),
    surfaceContainerHigh: Color(0xFFE6EBF6),
    surfaceContainerHighest: Color(0xFFDDE3F1),
    outline: Color(0xFF7D89AA),
    outlineVariant: Color(0xFFDCE2EF),
    shadow: Color(0xFF0B1433),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF1A2550),
    onInverseSurface: Color(0xFFF2F5FF),
    inversePrimary: Color(0xFF8FB0FF),
    surfaceTint: Color(0x00000000),
  );

  static ThemeData dark() => _build(darkScheme, BoloPalette.dark);
  static ThemeData light() => _build(lightScheme, BoloPalette.light);

  /// One type scale for both scripts. Bangla needs more line height than
  /// Latin (tall conjuncts and vowel signs), so every style sets `height`.
  static TextTheme textTheme(ColorScheme scheme) {
    final base = (scheme.brightness == Brightness.dark ? Typography.material2021().white : Typography.material2021().black)
        .apply(fontFamily: fontFamily, bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    TextStyle s(double size, FontWeight w, double h, {double ls = 0}) =>
        TextStyle(fontSize: size, fontWeight: w, height: h, letterSpacing: ls);
    return base.merge(TextTheme(
      displaySmall: s(34, FontWeight.w700, 1.2),
      headlineMedium: s(28, FontWeight.w700, 1.25),
      headlineSmall: s(23, FontWeight.w700, 1.3),
      titleLarge: s(20, FontWeight.w600, 1.35),
      titleMedium: s(16.5, FontWeight.w600, 1.4),
      titleSmall: s(14.5, FontWeight.w600, 1.4),
      bodyLarge: s(16, FontWeight.w400, 1.5),
      bodyMedium: s(14.5, FontWeight.w400, 1.5),
      bodySmall: s(13, FontWeight.w400, 1.45).copyWith(color: scheme.onSurfaceVariant),
      labelLarge: s(15, FontWeight.w600, 1.3),
      labelMedium: s(13, FontWeight.w600, 1.3),
      labelSmall: s(12, FontWeight.w500, 1.3, ls: 0.2),
    ));
  }

  static ThemeData _build(ColorScheme scheme, BoloPalette palette) {
    final dark = scheme.brightness == Brightness.dark;
    final text = textTheme(scheme);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md));
    final navBackground = dark ? const Color(0xFF01154F) : Colors.white;
    final navSelected = dark ? BoloColors.teal : BoloColors.indigoBright;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
      fontFamily: fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      // Ripple instead of the shader "sparkle": cheaper on low-end phones.
      splashFactory: InkRipple.splashFactory,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500, color: scheme.onSurface),
        subtitleTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: navBackground,
        surfaceTintColor: Colors.transparent,
        indicatorColor: dark ? BoloColors.teal.withValues(alpha: 0.16) : scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => text.labelMedium?.copyWith(
              color: states.contains(WidgetState.selected) ? navSelected : scheme.onSurfaceVariant,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              size: 24,
              color: states.contains(WidgetState.selected) ? navSelected : scheme.onSurfaceVariant,
            )),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: navBackground,
        indicatorColor: dark ? BoloColors.teal.withValues(alpha: 0.16) : scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: navSelected),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: text.labelMedium?.copyWith(color: navSelected, fontWeight: FontWeight.w700),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: text.labelLarge?.copyWith(fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: buttonShape,
          textStyle: text.labelLarge,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(text.labelMedium),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? scheme.primaryContainer : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
        hintStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.md), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: dark ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: text.labelMedium?.copyWith(color: scheme.onSurface),
        backgroundColor: scheme.surfaceContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.xl)),
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        actionTextColor: dark ? BoloColors.tealDeep : const Color(0xFF8FB0FF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: Colors.transparent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: scheme.inverseSurface, borderRadius: BorderRadius.circular(Radii.sm)),
        textStyle: text.labelMedium?.copyWith(color: scheme.onInverseSurface),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: scheme.onSurfaceVariant,
        collapsedIconColor: scheme.onSurfaceVariant,
      ),
    );
  }
}
