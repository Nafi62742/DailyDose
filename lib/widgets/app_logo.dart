import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_theme.dart';
import '../core/utils/l10n.dart';

/// The logo mark: a teal moon around a sky-blue day (day and night doses).
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/logo_mark.png',
    height: size,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'app_name'.tr,
  );
}

/// The app name styled like the logo: "Daily" in navy, "Dose" in teal.
/// In Bangla the name is a single word, so it's drawn in teal.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final base = (style ?? t.textTheme.headlineLarge)?.copyWith(fontWeight: FontWeight.bold);
    final dark = t.brightness == Brightness.dark;
    // Navy disappears on a dark background; use the normal text colour there.
    final daily = dark ? t.colorScheme.onSurface : BrandColors.navy;

    if (L10n.isBangla) {
      return Text(
        'app_name'.tr,
        textAlign: TextAlign.center,
        style: base?.copyWith(color: BrandColors.teal),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Daily',
            style: TextStyle(color: daily),
          ),
          const TextSpan(
            text: 'Dose',
            style: TextStyle(color: BrandColors.teal),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: base,
    );
  }
}
