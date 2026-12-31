import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../widgets/app_logo.dart';
import 'splash_painters.dart';

/// The logo and name while the app starts. The first frame is the same as the
/// phone's launch screen: the round logo in the middle of one plain teal.
/// Light passes over the logo while it shrinks and moves up, rings of light go
/// out from it, and the teal rolls up into a curved header with the name below.
class SplashScreen extends StatefulWidget {
  /// Fades the name and tagline out while the app slides over them.
  final Animation<double> textOpacity;

  const SplashScreen({super.key, this.textOpacity = kAlwaysCompleteAnimation});

  /// The round logo, also used by flutter_native_splash (pubspec.yaml).
  static const logoAsset = 'assets/images/splash_logo.png';

  /// How long things move. After that the splash stands still.
  static const motion = Duration(milliseconds: 1600);

  /// The logo's radius on the phone's launch screen: the largest circle
  /// Android shows there is 192 wide.
  static const launchRadius = 96.0;

  /// Reads the logo's picture before the first frame, so the logo doesn't
  /// blink when Flutter takes over from the launch screen.
  static Future<void> loadLogo() {
    final done = Completer<void>();
    final stream = const AssetImage(logoAsset).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void finish() {
      if (!done.isCompleted) done.complete();
      stream.removeListener(listener);
    }

    listener = ImageStreamListener((image, _) {
      image.dispose();
      finish();
    }, onError: (_, _) => finish());
    stream.addListener(listener);
    return done.future;
  }

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, duration: SplashScreen.motion);

  Animation<double> _part(int from, int to, Curve curve) {
    final all = SplashScreen.motion.inMilliseconds;
    return CurvedAnimation(
      parent: _motion,
      curve: Interval(from / all, to / all, curve: curve),
    );
  }

  late final _gradient = _part(0, 300, Curves.easeInOutCubic);
  late final _shine = _part(50, 550, Curves.easeInOut);
  late final _moveUp = _part(200, 800, Curves.easeInOutCubic);
  late final _rings = _part(700, 1450, Curves.linear);
  late final _rollUp = _part(800, 1600, Curves.easeInOutSine);
  late final _name = _part(1250, 1550, Curves.easeOutCubic);
  late final _tagline = _part(1350, 1600, Curves.easeOutCubic);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
    } else if (_motion.isDismissed) {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final header = top + size.height * 0.36;
    // Capped so the logo still shrinks, not grows, on a tablet.
    final radius = math.min(size.width * 0.1575, 76.0);
    // Where the logo's centre ends up: just below the header's edge.
    final end = header + radius * 0.2;

    return AnnotatedRegion(
      // White status bar icons on the teal.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Material(
        color: t.brightness == Brightness.dark ? t.colorScheme.surface : Colors.white,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Never scrolled; it only keeps very large text from overflowing.
            SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(28, end + radius + 20, 28, 0),
              child: FadeTransition(
                opacity: widget.textOpacity,
                child: Column(
                  children: [
                    _RiseIn(
                      animation: _name,
                      // One word, so it shrinks to fit instead of breaking.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Wordmark(style: t.textTheme.headlineLarge?.copyWith(fontSize: 36)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _RiseIn(
                      animation: _tagline,
                      child: Text(
                        'splash_tagline'.tr,
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            CustomPaint(
              painter: SplashTealPainter(
                motion: _motion,
                plain: () => 1 - _gradient.value,
                // Starts tall enough that its curve and wave are off screen.
                height: () => lerpDouble(
                  top + size.height + SplashTealPainter.curve + SplashTealPainter.waveHeight,
                  header,
                  _rollUp.value,
                )!,
                wave: () => math.sin(_rollUp.value * math.pi),
                statusBar: top,
              ),
            ),
            CustomPaint(
              painter: LogoRingsPainter(rings: _rings, center: Offset(size.width / 2, end), radius: radius),
            ),
            AnimatedBuilder(
              animation: _moveUp,
              builder: (context, logo) => Positioned(
                left: size.width / 2 - radius,
                top: lerpDouble(size.height / 2, end, _moveUp.value)! - radius,
                width: radius * 2,
                height: radius * 2,
                child: Transform.scale(
                  scale: lerpDouble(SplashScreen.launchRadius / radius, 1, _moveUp.value)!,
                  child: logo,
                ),
              ),
              child: CustomPaint(
                foregroundPainter: LogoShinePainter(_shine),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      SplashScreen.logoAsset,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                    ),
                    // Not on the launch screen, so it fades in.
                    FadeTransition(
                      opacity: _moveUp,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(BorderSide(color: SplashColors.logoEdge)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades its child in while it rises a little into its place.
class _RiseIn extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;
  const _RiseIn({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.translate(offset: Offset(0, 26 * (1 - animation.value)), child: child),
      child: child,
    ),
  );
}
