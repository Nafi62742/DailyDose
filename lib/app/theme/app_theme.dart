import 'package:flutter/material.dart';

class AppTheme {
  /// Calm medical teal.
  static const seed = Color(0xFF00897B);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b);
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
