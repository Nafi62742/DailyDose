import 'package:flutter/material.dart';

import 'wrap_text.dart';

/// App bar whose title wraps onto more lines instead of being cut off.
///
/// Material's AppBar has a fixed height and ellipsizes its title. This one
/// measures the title at the current text size and available width first,
/// then makes the bar tall enough for every line.
AppBar pageAppBar(BuildContext context, String title, {List<Widget>? actions}) {
  final t = Theme.of(context);
  final style = t.appBarTheme.titleTextStyle ?? t.textTheme.titleLarge!;
  final mq = MediaQuery.of(context);
  final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;

  // Room the title gets: screen width minus the back button, each action
  // (≈48dp) and the toolbar's side padding.
  final reserved = (canPop ? 56.0 : 16.0) + (actions?.length ?? 0) * 48.0 + 16.0;
  final maxWidth = (mq.size.width - reserved).clamp(80.0, double.infinity);

  final painter = TextPainter(
    text: TextSpan(text: title, style: style),
    textDirection: Directionality.of(context),
    textScaler: mq.textScaler,
  )..layout(maxWidth: maxWidth);
  final height = (painter.height + 24).clamp(kToolbarHeight, double.infinity);
  painter.dispose();

  return AppBar(
    toolbarHeight: height,
    titleSpacing: canPop ? 0 : 16,
    title: WrapText(title, style: style),
    actions: actions,
  );
}
