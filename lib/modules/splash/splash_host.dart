import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'splash_painters.dart';
import 'splash_screen.dart';

/// Shows the [SplashScreen] when the app starts, then goes over to [child]:
/// with [slide], the app comes up from the bottom like a card; otherwise the
/// splash fades out. It plays once per start, not when coming back to an app
/// that is still running.
///
/// [child] isn't built until the splash stands still, and then loads behind
/// it, so nothing heavy happens while things move.
class SplashHost extends StatefulWidget {
  final Widget child;

  /// Slide the app in (the family's Today screen), or fade to it (onboarding).
  final bool slide;

  /// Whether the first page has its data. The splash waits for it, but no
  /// longer than [patience].
  final bool Function()? isReady;

  const SplashHost({super.key, required this.child, this.slide = true, this.isReady});

  /// How long the splash stays before the app comes in.
  static const duration = Duration(milliseconds: 2000);

  /// The same when the phone is set to reduce motion: nothing to watch.
  static const stillDuration = Duration(milliseconds: 800);
  static const patience = Duration(milliseconds: 500);
  static const slideTime = Duration(milliseconds: 700);
  static const fadeTime = Duration(milliseconds: 300);

  @override
  State<SplashHost> createState() => _SplashHostState();
}

enum _Stage { splash, loading, sliding, fading, gone }

class _SplashHostState extends State<SplashHost> with SingleTickerProviderStateMixin {
  late final _leave = AnimationController(vsync: this);
  late final _eased = CurvedAnimation(parent: _leave, curve: Curves.easeInOutCubic);
  late final _textAway = CurvedAnimation(parent: _leave, curve: const Interval(0, 0.35));
  final _timers = <Timer>[];
  _Stage _stage = _Stage.splash;
  bool _still = false;

  bool get _leaving => _stage == _Stage.sliding || _stage == _Stage.fading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timers.isNotEmpty) return;
    _still = MediaQuery.disableAnimationsOf(context);
    final stay = _still ? SplashHost.stillDuration : SplashHost.duration;
    _timers.add(Timer(_still ? stay ~/ 2 : SplashScreen.motion, () => setState(() => _stage = _Stage.loading)));
    _timers.add(Timer(stay, () => _goWhenReady(SplashHost.patience)));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _eased.dispose();
    _textAway.dispose();
    _leave.dispose();
    super.dispose();
  }

  void _goWhenReady(Duration left) {
    const step = Duration(milliseconds: 50);
    if (left > Duration.zero && !(widget.isReady?.call() ?? true)) {
      _timers.add(Timer(step, () => _goWhenReady(left - step)));
      return;
    }
    final slide = widget.slide && !_still;
    setState(() => _stage = slide ? _Stage.sliding : _Stage.fading);
    _leave.duration = slide ? SplashHost.slideTime : SplashHost.fadeTime;
    // From the next frame, once everything is painted in its new order.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _leave.forward().whenComplete(() {
        if (mounted) setState(() => _stage = _Stage.gone);
      });
    });
  }

  /// The app, moved down while it slides in. The key keeps its state when it
  /// goes from behind the splash to in front of it.
  Widget _app(BuildContext context) {
    final sliding = _stage == _Stage.sliding;
    final icons = Theme.of(context).brightness == Brightness.dark ? Brightness.light : Brightness.dark;
    return AbsorbPointer(
      key: const ValueKey('app'),
      // No taps on something that is still moving.
      absorbing: _leaving,
      child: AnimatedBuilder(
        animation: _eased,
        builder: (context, child) {
          final away = sliding ? 1 - _eased.value : 0.0;
          final corners = BorderRadius.vertical(top: Radius.circular(40 * (away / 0.25).clamp(0, 1)));
          return FractionalTranslation(
            translation: Offset(0, away),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: corners,
                boxShadow: [
                  // A plain edge: blurring something this large is slow.
                  if (away > 0)
                    BoxShadow(color: SplashColors.bottom.withValues(alpha: 0.28), offset: const Offset(0, -3)),
                ],
              ),
              child: ClipRRect(
                borderRadius: corners,
                clipBehavior: away > 0 ? Clip.antiAlias : Clip.none,
                child: child,
              ),
            ),
          );
        },
        // Painted once, then only moved.
        child: RepaintBoundary(
          // The tabs have no app bar to set the status bar's icons, so they
          // would otherwise stay white from the splash.
          child: AnnotatedRegion(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: icons,
              statusBarBrightness: Theme.of(context).brightness,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sliding = _stage == _Stage.sliding;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_stage != _Stage.splash && !sliding) _app(context),
        if (_stage != _Stage.gone)
          // Screen readers skip the page behind the splash, then the splash.
          BlockSemantics(
            key: const ValueKey('splash'),
            blocking: !_leaving,
            child: ExcludeSemantics(
              excluding: _leaving,
              child: FadeTransition(
                opacity: _stage == _Stage.fading ? ReverseAnimation(_eased) : kAlwaysCompleteAnimation,
                child: RepaintBoundary(
                  child: SplashScreen(textOpacity: sliding ? ReverseAnimation(_textAway) : kAlwaysCompleteAnimation),
                ),
              ),
            ),
          ),
        if (sliding) _app(context),
      ],
    );
  }
}
