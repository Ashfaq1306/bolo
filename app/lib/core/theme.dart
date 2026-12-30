import 'package:flutter/material.dart';

/// Bolo's design system (docs/32): brand colours, semantic colours per theme,
/// type scale, spacing, radii, motion and the Material component themes built
/// from them. Screens read colours from `Theme.of(context).colorScheme` or
/// [BoloPalette] (`context.palette`), never from hex values of their own.
///
/// The brand comes from the v1.8 app icon (`asset/app icon.png`): an
/// obsidian night, plum surfaces, Bolo's lavender-white helmet and glowing
/// pale-cyan face, and the icon's speech-bubble ribbon that runs from
/// magenta through violet to indigo. Violet is an accent, never a
/// background: the dark theme stays near-black for long use.
class BoloColors {
  BoloColors._();

  // Brand (theme-independent; the assistant character uses these too).
  static const obsidian = Color(0xFF0B0912); // dark theme background
  static const night = Color(0xFF110D1B); // secondary background, nav bar
  static const plum = Color(0xFF191326); // elevated surface
  static const plumHigh = Color(0xFF20182F); // cards, inputs
  static const violet = Color(0xFF8B5CF6); // brand violet: glows, rings
  static const violetDeep = Color(0xFF5B2FD1);
  static const lavender = Color(0xFFC4B5FD);
  static const magenta = Color(0xFFD946EF); // the ribbon's warm end, sparingly
  static const iris = Color(0xFF4F46E5); // the ribbon's cool end
  static const iconBackground = Color(0xFF0C0230); // behind the launcher icon
  static const faceGlow = Color(0xFFA5ECFF); // Bolo's eyes and smile
  static const spark = Color(0xFFFFC857); // success marks only
  static const champagne = Color(0xFFE3C897); // the Premium plan only (dark theme)
  static const champagneDeep = Color(0xFF7A5B1E); // the same, on light surfaces
}

/// Gradients, used sparingly: the brand ribbon (Bolo's ring, the primary
/// voice button) and the aura behind Bolo on Home.
class BoloGradients {
  BoloGradients._();

  /// The icon's speech-bubble ribbon: magenta → violet → indigo.
  static const ribbon = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [BoloColors.magenta, BoloColors.violet, BoloColors.iris],
  );

  /// The voice button: violet with a hint of magenta, readable white icon.
  static const voice = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C4DFF), Color(0xFF6D3FE0), Color(0xFF9333EA)],
  );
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

/// Motion tokens. Every animation respects "reduce motion"
/// (`MediaQuery.disableAnimationsOf`).
class Motion {
  Motion._();
  static const fast = Duration(milliseconds: 150); // press, toggle
  static const medium = Duration(milliseconds: 250); // state change, fade
  static const slow = Duration(milliseconds: 400); // screen-level transitions
  static const curve = Curves.easeOutCubic;
}

/// Depth. Surfaces step in tone and cards are flat with a hairline border;
/// only things that float over the content cast a shadow.
class Shadows {
  Shadows._();
  static List<BoxShadow> floating(Brightness b) => [
        BoxShadow(
          color: (b == Brightness.dark ? const Color(0xFF000000) : const Color(0xFF3A2A4A)).withValues(alpha: b == Brightness.dark ? 0.45 : 0.12),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];
}

/// Icon sizes.
class IconSizes {
  IconSizes._();
  static const double sm = 18;
  static const double md = 24;
  static const double lg = 32;
}

/// Corner radii. Cards, inputs and buttons each use one value everywhere.
class Radii {
  Radii._();
  static const double sm = 10; // chips, badges' inner shapes
  static const double md = 14; // buttons, inputs
  static const double lg = 18; // cards
  static const double xl = 24; // dialogs
  static const double sheet = 28; // bottom sheets (top corners)
  static const double bar = 32; // floating navigation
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

  /// Lavender/violet: working icons, tasks, the brand accent on surfaces.
  final Color accent;

  /// Periwinkle: the assistant's own colour, information.
  final Color sky;

  /// Warm amber: reminders and highlights (the one warm accent).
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

  /// Soft violet light behind Bolo on Home (the "aura").
  final Color heroGlow;

  /// The faint dots on Home's night (transparent in the light theme).
  final Color stars;

  static const dark = BoloPalette(
    accent: BoloColors.lavender,
    sky: Color(0xFFA5B4FC),
    spark: Color(0xFFFFC857),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    info: Color(0xFFA5B4FC),
    live: Color(0xFFFF7A90),
    receive: Color(0xFF4ADE80),
    pay: Color(0xFFFB7185),
    userBubble: Color(0xFF6D3FE0),
    onUserBubble: Color(0xFFFFFFFF),
    assistantBubble: BoloColors.plum,
    heroGlow: BoloColors.violet,
    stars: Color(0xFFE9E3FF),
  );

  static const light = BoloPalette(
    accent: Color(0xFF6A43C8),
    sky: Color(0xFF4F46C8),
    spark: Color(0xFF96560A),
    success: Color(0xFF14783A),
    warning: Color(0xFFA84E08),
    info: Color(0xFF4F46C8),
    live: Color(0xFFC92C63),
    receive: Color(0xFF14783A),
    pay: Color(0xFFB5123A),
    userBubble: Color(0xFF6F47CF),
    onUserBubble: Color(0xFFFFFFFF),
    assistantBubble: Color(0xFFFFFDFA),
    heroGlow: Color(0xFFCDB8F5),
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
    primary: Color(0xFFA78BFA),
    onPrimary: Color(0xFF1A0B3D),
    primaryContainer: Color(0xFF3A2A66),
    onPrimaryContainer: Color(0xFFEDE6FF),
    secondary: BoloColors.lavender,
    onSecondary: Color(0xFF2A1A55),
    secondaryContainer: Color(0xFF2E2347),
    onSecondaryContainer: Color(0xFFE6DEFF),
    tertiary: Color(0xFFE879F9),
    onTertiary: Color(0xFF3B0A44),
    tertiaryContainer: Color(0xFF4A1650),
    onTertiaryContainer: Color(0xFFFBD7FF),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF4A0A06),
    errorContainer: Color(0xFF5C1A22),
    onErrorContainer: Color(0xFFFFDAD5),
    surface: BoloColors.obsidian,
    onSurface: Color(0xFFF7F4FC),
    onSurfaceVariant: Color(0xFFB8B1C7),
    surfaceDim: Color(0xFF08070D),
    surfaceBright: Color(0xFF2E2444),
    surfaceContainerLowest: Color(0xFF0E0B17),
    surfaceContainerLow: BoloColors.night,
    surfaceContainer: BoloColors.plum,
    surfaceContainerHigh: BoloColors.plumHigh,
    surfaceContainerHighest: Color(0xFF2A2040),
    outline: Color(0xFF6D5A91),
    outlineVariant: Color(0xFF2C2340),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF1ECFA),
    onInverseSurface: Color(0xFF1B1526),
    inversePrimary: Color(0xFF6D44D0),
    surfaceTint: Color(0x00000000),
  );

  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF6F47CF),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE9E0FB),
    onPrimaryContainer: Color(0xFF2E1666),
    secondary: Color(0xFF5B4A86),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFEDE7F8),
    onSecondaryContainer: Color(0xFF2A1F45),
    tertiary: Color(0xFFA21CAF),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFAE3FD),
    onTertiaryContainer: Color(0xFF4A0A50),
    error: Color(0xFFBA2222),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFFAF6F0), // warm ivory
    onSurface: Color(0xFF241F2B),
    onSurfaceVariant: Color(0xFF625A6C),
    surfaceDim: Color(0xFFEFEAE6),
    surfaceBright: Color(0xFFFFFDFA),
    surfaceContainerLowest: Color(0xFFFFFDFA), // paper: cards
    surfaceContainerLow: Color(0xFFFFFDFA),
    surfaceContainer: Color(0xFFF2EDF5),
    surfaceContainerHigh: Color(0xFFEAE3F0),
    surfaceContainerHighest: Color(0xFFE0D7E9),
    outline: Color(0xFF9A90AC),
    outlineVariant: Color(0xFFE9E1E4),
    shadow: Color(0xFF2A1F45),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF2A2236),
    onInverseSurface: Color(0xFFF5F1FB),
    inversePrimary: Color(0xFFC4B5FD),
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
    final navBackground = dark ? BoloColors.night : scheme.surfaceContainerLowest;
    final navSelected = dark ? BoloColors.lavender : scheme.primary;
    final navIndicator = dark ? BoloColors.violet.withValues(alpha: 0.22) : scheme.primaryContainer;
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
        indicatorColor: navIndicator,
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
        indicatorColor: navIndicator,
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
        selectedColor: scheme.primary,
        secondaryLabelStyle: text.labelMedium?.copyWith(color: scheme.onPrimary),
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
        actionTextColor: scheme.inversePrimary,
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
