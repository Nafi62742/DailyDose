import 'package:flutter/material.dart';

import 'app_palettes.dart';

/// DailyDose's own colours.
class BrandColors {
  /// The moon and the "Dose" in the wordmark: medicine.
  static const teal = Color(0xFF13998A);

  /// Meals. Not in the logo, whose circle is sky blue: that is too close to
  /// teal to tell meals from medicines at a glance.
  static const coral = Color(0xFFF97C62);

  /// The "Daily" in the wordmark.
  static const navy = Color(0xFF1B2A4A);
}

class AppTheme {
  /// The default DailyDose palette, light and dark.
  static ThemeData get light => of(AppPalette.dailyDose, Brightness.light);
  static ThemeData get dark => of(AppPalette.dailyDose, Brightness.dark);

  static ThemeData of(AppPalette palette, Brightness b) {
    final dark = b == Brightness.dark;
    // Tonal spot gives soft containers (badges, chips, the nav capsule) with
    // strong text on them. The meal colour comes in as the tertiary colour,
    // so medicines (primary) and meals (tertiary) keep the logo's pill/spoon
    // split: mint and peach.
    ColorScheme seed(Color c, [DynamicSchemeVariant v = DynamicSchemeVariant.tonalSpot]) =>
        ColorScheme.fromSeed(seedColor: c, brightness: b, dynamicSchemeVariant: v);
    final main = seed(palette.main);
    final meal = seed(palette.meal);
    // Fidelity keeps the brand colour itself, for the one big card per
    // screen (Today's progress, the Family profile).
    final brand = seed(palette.main, DynamicSchemeVariant.fidelity);

    var scheme = main.copyWith(
      tertiary: meal.primary,
      onTertiary: meal.onPrimary,
      tertiaryContainer: meal.primaryContainer,
      onTertiaryContainer: meal.onPrimaryContainer,
    );
    // Cards stand out from the page: white cards on a lightly tinted page,
    // or lifted grey cards on a dark page.
    scheme = dark
        ? scheme.copyWith(surfaceContainerLow: main.surfaceContainer, surfaceContainer: main.surfaceContainerHigh)
        : scheme.copyWith(
            surface: Color.alphaBlend(main.primary.withValues(alpha: 0.05), const Color(0xFFF7F8F8)),
            surfaceContainerLowest: Colors.white,
            surfaceContainerLow: Colors.white,
          );

    // High contrast for reading at arm's length: every text colour is pushed
    // (towards black in light mode, white in dark) until it reaches 7:1, the
    // strict WCAG AAA level, on both the page and a card.
    final page = scheme.surface, card = scheme.surfaceContainerLow;
    Color readable(Color c, [List<Color>? on, double min = textContrast]) => _reach(c, on ?? [page, card], min, dark);
    // Status words sit on a light tint of their own colour (StatusChip).
    Color status(Color c) {
      var out = c;
      for (var i = 0; i < 40; i++) {
        final chip = Color.alphaBlend(out.withValues(alpha: 0.14), card);
        if (_contrast(out, chip) >= textContrast && _contrast(out, page) >= textContrast) break;
        out = _step(out, dark);
      }
      return out;
    }

    final primary = readable(scheme.primary);
    scheme = scheme.copyWith(
      primary: primary,
      // Button labels on the filled buttons.
      onPrimary: _reach(scheme.onPrimary, [primary], textContrast, !dark),
      onSurfaceVariant: readable(scheme.onSurfaceVariant),
      onPrimaryContainer: readable(scheme.onPrimaryContainer, [scheme.primaryContainer]),
      onSecondaryContainer: readable(scheme.onSecondaryContainer, [scheme.secondaryContainer]),
      onTertiaryContainer: readable(scheme.onTertiaryContainer, [scheme.tertiaryContainer]),
      tertiary: readable(scheme.tertiary),
      error: status(scheme.error),
      // Outlines: field borders, chips, the "skipped" bar; then card edges
      // and dividers, which are lighter but still visible.
      outline: readable(scheme.outline, null, 4.5),
      outlineVariant: readable(scheme.outlineVariant, [card], 1.8),
    );

    // The big card: the brand colour, darkened if needed so its text reaches 7:1.
    var hero = dark ? main.primaryContainer : brand.primaryContainer;
    final onHero = dark ? main.onPrimaryContainer : Colors.white;
    for (var i = 0; i < 40 && _contrast(onHero, hero) < textContrast; i++) {
      hero = _step(hero, false);
    }

    final colors = AppColors(
      hero: hero,
      onHero: onHero,
      taken: status(dark ? const Color(0xFF8BD69A) : const Color(0xFF256B29)),
      skipped: scheme.outline,
      missed: scheme.error,
      late: status(dark ? const Color(0xFFFFB86B) : const Color(0xFFA14A00)),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Roomier than the default so controls are easy to hit.
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final text = _textTheme(base.textTheme);

    // Sizes here are at "normal" text size. All text is scaled on top of this
    // by AppScale (phone font setting × screen size × Text size choice), and
    // the minimum sizes below let buttons and tiles grow with their text.
    const buttonSize = Size(64, 52);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);
    final buttonText = text.labelLarge?.copyWith(fontWeight: FontWeight.w600);
    const radius = BorderRadius.all(Radius.circular(16));

    return base.copyWith(
      extensions: [colors],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      // Without a colour, plain icons are black, also on dark cards.
      iconTheme: IconThemeData(size: 24, color: scheme.onSurfaceVariant),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        // A thin edge so cards never blend into the page.
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: dark ? 0.6 : 0.8)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 12,
        minLeadingWidth: 40,
        titleTextStyle: text.titleMedium?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize, padding: buttonPadding, textStyle: buttonText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: buttonSize, padding: buttonPadding, textStyle: buttonText),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 44), textStyle: buttonText),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        extendedTextStyle: buttonText,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      chipTheme: base.chipTheme.copyWith(
        labelStyle: text.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(textStyle: text.labelLarge, minimumSize: const Size(0, 48)),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: text.headlineSmall?.copyWith(color: scheme.onSurface),
        contentTextStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        contentTextStyle: text.bodyLarge?.copyWith(color: scheme.onInverseSurface),
      ),
    );
  }

  /// Minimum contrast for text: WCAG AAA.
  static const textContrast = 7.0;

  /// WCAG contrast ratio between two opaque colours.
  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
  }

  /// One small step towards white ([lighter]) or black, keeping the hue.
  static Color _step(Color c, bool lighter) =>
      Color.alphaBlend((lighter ? Colors.white : Colors.black).withValues(alpha: 0.08), c);

  /// [c], moved step by step until it reaches [min] contrast on every colour
  /// in [on]. Lighter on dark backgrounds, darker on light ones.
  static Color _reach(Color c, List<Color> on, double min, bool lighter) {
    var out = c;
    for (var i = 0; i < 60 && on.any((bg) => _contrast(out, bg) < min); i++) {
      out = _step(out, lighter);
    }
    return out;
  }

  /// Material's type scale with a few changes for reading at arm's length:
  /// body text one step larger, small labels never below 12, and a little
  /// more line height so Bangla's taller letters don't feel cramped.
  static TextTheme _textTheme(TextTheme t) => t.copyWith(
    headlineLarge: t.headlineLarge?.copyWith(fontSize: 30, height: 1.25),
    headlineMedium: t.headlineMedium?.copyWith(fontSize: 26, height: 1.25),
    headlineSmall: t.headlineSmall?.copyWith(fontSize: 22, height: 1.3),
    titleLarge: t.titleLarge?.copyWith(fontSize: 20, height: 1.3),
    titleMedium: t.titleMedium?.copyWith(fontSize: 17, height: 1.35),
    titleSmall: t.titleSmall?.copyWith(fontSize: 15, height: 1.35),
    bodyLarge: t.bodyLarge?.copyWith(fontSize: 17, height: 1.45),
    bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.45),
    bodySmall: t.bodySmall?.copyWith(fontSize: 13, height: 1.4),
    labelLarge: t.labelLarge?.copyWith(fontSize: 15),
    labelMedium: t.labelMedium?.copyWith(fontSize: 13),
    labelSmall: t.labelSmall?.copyWith(fontSize: 12),
  );
}

/// Colours beyond Material's scheme, worked out for light and dark so text
/// in them stays readable on cards (4.5:1 or better).
///
/// [hero] / [onHero]: the one big brand-coloured card on a screen.
/// The rest are dose states, shared by Today, History and the medicine page.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.hero,
    required this.onHero,
    required this.taken,
    required this.skipped,
    required this.missed,
    required this.late,
  });

  final Color hero;
  final Color onHero;
  final Color taken;
  final Color skipped;
  final Color missed;
  final Color late;

  static AppColors of(BuildContext context) => Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({Color? hero, Color? onHero, Color? taken, Color? skipped, Color? missed, Color? late}) =>
      AppColors(
        hero: hero ?? this.hero,
        onHero: onHero ?? this.onHero,
        taken: taken ?? this.taken,
        skipped: skipped ?? this.skipped,
        missed: missed ?? this.missed,
        late: late ?? this.late,
      );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      hero: l(hero, other.hero),
      onHero: l(onHero, other.onHero),
      taken: l(taken, other.taken),
      skipped: l(skipped, other.skipped),
      missed: l(missed, other.missed),
      late: l(late, other.late),
    );
  }
}
