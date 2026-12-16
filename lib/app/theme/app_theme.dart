import 'package:flutter/material.dart';

/// Colours taken from the DailyDose logo (assets/icon/logo_source.jpg).
class BrandColors {
  /// The pill and the "Dose" in the wordmark: medicine.
  static const teal = Color(0xFF13998A);

  /// The spoon and the right half of the heart: meals.
  static const coral = Color(0xFFF97C62);

  /// The "Daily" in the wordmark.
  static const navy = Color(0xFF1B2A4A);
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    // Fidelity keeps the primary close to the logo's teal instead of a muted
    // tone of it. Coral comes in as the tertiary colour, which the app uses
    // for meals (medicines use secondary), so the logo's pill/spoon split
    // carries through.
    final teal = ColorScheme.fromSeed(
      seedColor: BrandColors.teal,
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final coral = ColorScheme.fromSeed(
      seedColor: BrandColors.coral,
      brightness: b,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final scheme = teal.copyWith(
      tertiary: coral.primary,
      onTertiary: coral.onPrimary,
      tertiaryContainer: coral.primaryContainer,
      onTertiaryContainer: coral.onPrimaryContainer,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      // Slightly larger text: the primary user may be elderly.
      textTheme: base.textTheme.apply(fontSizeFactor: 1.08),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
      ),
    );
  }
}

/// Status colours shared by the Today and History screens.
class StatusColors {
  static const taken = Color(0xFF2E7D32);
  static const skipped = Color(0xFF757575);
  static const missed = Color(0xFFC62828);
  static const late = Color(0xFFEF6C00);
}
