import 'package:flutter/widgets.dart';

/// The text size the person picks in Family → Text size. Each is a
/// multiplier on top of the automatic scaling below.
enum TextSizeOption {
  small(0.95),
  normal(1.08), // slightly above Flutter's default: the main user may be elderly
  large(1.22),
  extraLarge(1.38);

  const TextSizeOption(this.factor);
  final double factor;

  String get key => 'ts_$name';

  static TextSizeOption parse(String? v) => values.firstWhere((o) => o.name == v, orElse: () => normal);
}

/// Automatic text scaling for the whole app. Applied once in
/// `GetMaterialApp.builder`, so every Text (theme styles and explicit font
/// sizes alike) follows it:
///
///   final scale = phone's font-size setting  (clamped so layouts don't break)
///               × screen factor              (small phones a bit smaller,
///                                             big phones/tablets a bit bigger)
///               × the person's Text size choice
class AppScale {
  /// Width the layouts were designed for (a typical phone, in dp).
  static const designWidth = 390.0;

  static const _minSystem = 0.85, _maxSystem = 1.6;
  static const _minTotal = 0.8, _maxTotal = 2.0;

  /// 0.9 on a 350dp phone, 1.0 at 390dp, up to 1.2 on tablets.
  static double screenFactor(Size size) => (size.shortestSide / designWidth).clamp(0.9, 1.2);

  static TextScaler scaler(MediaQueryData mq, TextSizeOption option) {
    final system = mq.textScaler.scale(1).clamp(_minSystem, _maxSystem);
    final total = (system * screenFactor(mq.size) * option.factor).clamp(_minTotal, _maxTotal);
    return TextScaler.linear(total);
  }

  /// The current overall text scale (1.0 = Flutter's default size).
  static double of(BuildContext context) => MediaQuery.textScalerOf(context).scale(1);

  /// A size for a box that holds text or sits beside it (progress ring, nav
  /// bar, icon tiles). It grows with the text, but more slowly, so big text
  /// doesn't turn every box into a giant.
  static double size(BuildContext context, double base) => base * (1 + (of(context) - 1) * 0.6).clamp(0.9, 1.6);

  /// Big text: an icon beside a row's text would squeeze it so much that
  /// long words break mid-word ("Break/fast"). Above this scale cards put
  /// their icon above the title, and list rows drop their decorative one.
  static bool stackRows(BuildContext context) => of(context) > 1.5;

  /// [w] as a list row's leading icon, or null when [stackRows] says the
  /// text needs the whole width.
  static Widget? lead(BuildContext context, Widget w) => stackRows(context) ? null : w;
}
