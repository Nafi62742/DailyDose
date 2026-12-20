import 'package:dailydose/app/theme/app_palettes.dart';
import 'package:dailydose/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast ratio between two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

/// Every palette, light and dark: text stays readable (4.5:1 for words,
/// 3:1 for the grey "skipped" bar and dashes, which always have a label).
void main() {
  for (final p in AppPalette.all) {
    for (final b in Brightness.values) {
      test('${p.id} ${b.name} is readable', () {
        final t = AppTheme.of(p, b);
        final cs = t.colorScheme;
        final c = t.extension<AppColors>()!;
        final card = cs.surfaceContainerLow;
        void check(String what, Color fg, Color bg, [double min = 4.5]) =>
            expect(_contrast(fg, bg), greaterThanOrEqualTo(min), reason: '$what: ${_contrast(fg, bg).toStringAsFixed(2)}');

        check('big card text', c.onHero, c.hero);
        check('taken on card', c.taken, card);
        check('missed on card', c.missed, card);
        check('late on card', c.late, card);
        check('skipped on card', c.skipped, card, 3);
        check('medicine badge', cs.onPrimaryContainer, cs.primaryContainer);
        check('meal badge', cs.onTertiaryContainer, cs.tertiaryContainer);
        check('accent text on page', cs.primary, cs.surface);
        check('accent text on card', cs.primary, card);
        check('secondary text on card', cs.onSurfaceVariant, card);
        // Status chips: the colour on a 14% tint of itself over a card.
        for (final (n, s) in [('taken', c.taken), ('missed', c.missed), ('late', c.late)]) {
          check('$n chip', s, Color.alphaBlend(s.withValues(alpha: 0.14), card));
        }
      });
    }
  }
}
