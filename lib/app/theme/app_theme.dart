import 'package:flutter/material.dart';

import 'app_palettes.dart';

/// Colours taken from the DailyDose logo (the moon-and-sun mark).
class BrandColors {
  /// The moon and the "Dose" in the wordmark: medicine.
  static const teal = Color(0xFF13998A);

  /// The sun: meals.
  static const coral = Color(0xFFF97C62);

  /// The "Daily" in the wordmark.
  static const navy = Color(0xFF1B2A4A);
}

class AppTheme {
  /// The default DailyDose palette, light and dark.
  static ThemeData get light => of(AppPalette.dailyDose, Brightness.light);
  static ThemeData get dark => of(AppPalette.dailyDose, Brightness.dark);

  static ThemeData of(AppPalette palette, Brightness b) {
    // Fidelity keeps the primary close to the logo's teal instead of a muted
    // tone of it. Coral comes in as the tertiary colour, which the app uses
    // for meals (medicines use secondary), so the logo's pill/spoon split
    // carries through.
    final teal = ColorScheme.fromSeed(
      seedColor: palette.main,
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final coral = ColorScheme.fromSeed(
      seedColor: palette.meal,
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final scheme = teal.copyWith(
      tertiary: coral.primary,
      onTertiary: coral.onPrimary,
      tertiaryContainer: coral.primaryContainer,
      onTertiaryContainer: coral.onPrimaryContainer,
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
      textTheme: text,
      iconTheme: const IconThemeData(size: 24),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: radius),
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

/// Status colours shared by the Today and History screens.
class StatusColors {
  static const taken = Color(0xFF2E7D32);
  static const skipped = Color(0xFF757575);
  static const missed = Color(0xFFC62828);
  static const late = Color(0xFFEF6C00);
}
