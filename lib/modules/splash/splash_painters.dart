import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The splash's fixed colours. They don't follow the palette in Preferences:
/// the phone's own launch screen can't, and the two must match.
abstract class SplashColors {
  static const top = Color(0xFF1FB5A3);
  static const bottom = Color(0xFF0B5F57);

  /// The launch screen's one colour, the middle of the gradient. Also in
  /// pubspec.yaml under flutter_native_splash; change both together.
  static const launch = Color(0xFF158A7D);

  /// The edge of the round logo, so it stands out on a white page.
  static const logoEdge = Color(0xFFCDDEDB);
}

/// The teal: the whole screen at first, a curved header at the end. While it
/// rolls up, its bottom edge is a gentle wave.
class SplashTealPainter extends CustomPainter {
  final Animation<double> motion;

  /// How much of [SplashColors.launch] still covers the gradient (1 to 0).
  final double Function() plain;

  /// From the top of the screen to the bottom of the teal.
  final double Function() height;

  /// How strong the wave is (0 to 1).
  final double Function() wave;
  final double statusBar;

  SplashTealPainter({
    required this.motion,
    required this.plain,
    required this.height,
    required this.wave,
    required this.statusBar,
  }) : super(repaint: motion);

  /// Radius of the header's bottom corners.
  static const curve = 115.0;
  static const waveHeight = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final cover = plain();
    final launch = Paint()..color = SplashColors.launch.withValues(alpha: cover);
    if (cover < 1) _paintTeal(canvas, size);
    if (cover > 0) canvas.drawRect(Offset.zero & size, launch);
  }

  void _paintTeal(Canvas canvas, Size size) {
    final w = size.width, h = height(), r = math.min(curve, w / 2);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [SplashColors.top, SplashColors.bottom],
        stops: [statusBar / h, 1],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final strength = wave() * waveHeight;
    final path = Path()..moveTo(0, 0);
    void add(double x, double y) =>
        path.lineTo(x, y + strength * math.sin((x / w * 1.3 + motion.value * 1.6) * 2 * math.pi));
    const steps = 32;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi / 2;
      add(r - r * math.cos(a), h - r + r * math.sin(a));
    }
    for (var i = 1; i < steps; i++) {
      add(r + (w - 2 * r) * i / steps, h);
    }
    for (var i = steps; i >= 0; i--) {
      final a = i / steps * math.pi / 2;
      add(w - r + r * math.cos(a), h - r + r * math.sin(a));
    }
    path
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SplashTealPainter old) => true;
}

/// Light passing once over the round logo. The logo's circle is nearly white,
/// so the light has soft teal edges to be seen on it.
class LogoShinePainter extends CustomPainter {
  final Animation<double> shine;
  LogoShinePainter(this.shine) : super(repaint: shine);

  @override
  void paint(Canvas canvas, Size size) {
    final t = shine.value;
    if (t <= 0 || t >= 1) return;
    final rect = Offset.zero & size;
    final edge = SplashColors.top.withValues(alpha: 0.24);
    final clear = SplashColors.top.withValues(alpha: 0);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(1, 0.3),
          colors: [clear, edge, Colors.white.withValues(alpha: 0.9), edge, clear],
          stops: const [0.28, 0.42, 0.5, 0.58, 0.72],
        ).createShader(rect.shift(Offset(size.width * (2.4 * t - 1.2), 0))),
    );
  }

  @override
  bool shouldRepaint(LogoShinePainter old) => old.shine != shine;
}

/// Three rings of light going out from the logo once it is in its place.
class LogoRingsPainter extends CustomPainter {
  final Animation<double> rings;
  final Offset center;
  final double radius;

  LogoRingsPainter({required this.rings, required this.center, required this.radius}) : super(repaint: rings);

  static const _reach = 125.0;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final t = (rings.value - i * 0.16) / 0.68;
      if (t <= 0 || t >= 1) continue;
      canvas.drawCircle(
        center,
        radius + _reach * Curves.easeOutCubic.transform(t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - t) + 0.5
          ..color = Colors.white.withValues(alpha: 0.6 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(LogoRingsPainter old) => old.rings != rings || old.center != center || old.radius != radius;
}
