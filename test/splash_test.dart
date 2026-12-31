import 'package:dailydose/app/theme/app_theme.dart';
import 'package:dailydose/app/translations/app_translations.dart';
import 'package:dailydose/modules/splash/splash_host.dart';
import 'package:dailydose/modules/splash/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _ms = Duration(milliseconds: 1);

/// Counts how often its state is made: moving it around must not restart it.
class _Home extends StatefulWidget {
  const _Home();
  static int starts = 0, taps = 0;
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  void initState() {
    super.initState();
    _Home.starts++;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SizedBox.expand(
      child: TextButton(onPressed: () => _Home.taps++, child: const Text('home')),
    ),
  );
}

Widget _app({
  bool slide = true,
  bool Function()? isReady,
  bool still = false,
  double scale = 1,
  Locale lang = AppTranslations.english,
  ThemeData? theme,
}) => GetMaterialApp(
  theme: theme ?? AppTheme.light,
  translations: AppTranslations(),
  locale: lang,
  home: const _Home(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still, textScaler: TextScaler.linear(scale)),
    child: SplashHost(slide: slide, isReady: isReady, child: child!),
  ),
);

void main() {
  setUp(() {
    Get.reset();
    _Home.starts = _Home.taps = 0;
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('the app loads behind the splash, then slides up', (tester) async {
    phone(tester);
    await tester.pumpWidget(_app());
    await tester.pump(_ms * 1500);
    expect(find.text('home', skipOffstage: false), findsNothing);

    await tester.pump(_ms * 150);
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(SplashScreen), findsOneWidget);
    // The splash is in front: a tap doesn't reach the app.
    await tester.tapAt(const Offset(180, 600));
    expect(_Home.taps, 0);

    await tester.pump(_ms * 400); // 2.05 s
    await tester.pump();
    await tester.pump(_ms * 350);
    expect(tester.getTopLeft(find.byType(_Home)).dy, inExclusiveRange(100, 640));
    // The name is gone before the app slides over it.
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(Column),
            matching: find.descendant(of: find.byType(SplashScreen), matching: find.byType(FadeTransition)),
          )
          .first,
    );
    expect(fade.opacity.value, 0);
    await tester.tapAt(const Offset(180, 730));
    expect(_Home.taps, 0);

    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(tester.getTopLeft(find.byType(_Home)), Offset.zero);
    await tester.tapAt(const Offset(180, 600));
    expect(_Home.taps, 1);
    expect(_Home.starts, 1);
  });

  testWidgets('waits for data, but not forever', (tester) async {
    phone(tester);
    var ready = false;
    await tester.pumpWidget(_app(isReady: () => ready));
    await tester.pump(_ms * 1650);
    await tester.pump(_ms * 700); // 2.35 s: still waiting
    await tester.pump(_ms * 10);
    expect(tester.getTopLeft(find.byType(_Home)).dy, 0, reason: 'still behind the splash');
    expect(find.byType(SplashScreen), findsOneWidget);
    // Never gets ready: goes on anyway.
    for (var i = 0; i < 40; i++) {
      await tester.pump(_ms * 50);
    }
    expect(find.byType(SplashScreen), findsNothing);
    expect(ready, isFalse);
  });

  testWidgets('onboarding fades in without moving', (tester) async {
    phone(tester);
    await tester.pumpWidget(_app(slide: false));
    await tester.pump(_ms * 1650);
    await tester.pump(_ms * 400);
    await tester.pump();
    await tester.pump(_ms * 150);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(tester.getTopLeft(find.byType(_Home)), Offset.zero);
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(_Home.starts, 1);
  });

  testWidgets('reduced motion: a short still splash', (tester) async {
    phone(tester);
    await tester.pumpWidget(_app(still: true));
    final logo = find.descendant(of: find.byType(SplashScreen), matching: find.byType(Image));
    final before = tester.getCenter(logo);
    await tester.pump(_ms * 450);
    expect(tester.getCenter(logo), before);
    await tester.pump(_ms * 400);
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(tester.getTopLeft(find.byType(_Home)), Offset.zero);
  });

  for (final lang in [AppTranslations.english, AppTranslations.bangla]) {
    for (final scale in [0.95, 1.38, 2.0]) {
      testWidgets('name and tagline fit · ${lang.languageCode} · ${scale}x', (tester) async {
        phone(tester);
        await tester.pumpWidget(_app(lang: lang, scale: scale, theme: AppTheme.dark));
        await tester.pump(_ms * 1590);
        expect(tester.takeException(), isNull);
        expect(find.text('splash_tagline'.tr), findsOneWidget);
        expect(tester.getBottomLeft(find.text('splash_tagline'.tr)).dy, lessThan(740));
        for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
          expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
        }
        for (var i = 0; i < 30; i++) {
          await tester.pump(_ms * 50);
        }
      });
    }
  }
}
