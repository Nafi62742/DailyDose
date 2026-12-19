import 'package:dailydose/app/theme/app_palettes.dart';
import 'package:dailydose/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every palette builds in light and dark, with meals unlike medicines', () {
    for (final p in AppPalette.all) {
      for (final b in Brightness.values) {
        final s = AppTheme.of(p, b).colorScheme;
        expect(s.brightness, b);
        final hueGap = (HSVColor.fromColor(s.primary).hue - HSVColor.fromColor(s.tertiary).hue).abs();
        expect(hueGap > 40 && hueGap < 320, isTrue, reason: '${p.id} $b: meal colour too close to main');
      }
    }
  });

  test('unknown or missing palette falls back to DailyDose', () {
    expect(AppPalette.parse(null), AppPalette.dailyDose);
    expect(AppPalette.parse('nope'), AppPalette.dailyDose);
    expect(AppPalette.parse('ocean'), AppPalette.ocean);
  });
}
