import 'package:flutter/material.dart';

import 'app_theme.dart';

/// A colour set the person can pick in Preferences (like Remindly's themes).
///
/// [main] colours medicines, buttons and the progress ring; [meal] colours
/// meals. Each palette keeps the two clearly different, so the Today list
/// still tells medicines and meals apart at a glance. Light or dark is a
/// separate choice, so every palette works in both.
class AppPalette {
  const AppPalette(this.id, this.main, this.meal);

  final String id;
  final Color main;
  final Color meal;

  /// Translation key for the palette's name, e.g. `pal_ocean`.
  String get key => 'pal_$id';

  static const dailyDose = AppPalette('dailydose', BrandColors.teal, BrandColors.coral);
  static const ocean = AppPalette('ocean', Color(0xFF0077B6), Color(0xFFF4A261));
  static const forest = AppPalette('forest', Color(0xFF2E7D32), Color(0xFFE09F3E));
  static const sunset = AppPalette('sunset', Color(0xFFE8590C), Color(0xFF2A9D8F));
  static const lavender = AppPalette('lavender', Color(0xFF6750A4), Color(0xFFE8738A));

  static const all = [dailyDose, ocean, forest, sunset, lavender];

  static AppPalette parse(String? id) => all.firstWhere((p) => p.id == id, orElse: () => dailyDose);
}
