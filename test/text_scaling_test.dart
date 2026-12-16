import 'package:dailydose/app/theme/app_theme.dart';
import 'package:dailydose/app/translations/app_translations.dart';
import 'package:dailydose/core/utils/app_scale.dart';
import 'package:dailydose/core/utils/schedule_builder.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/widgets/app_nav_bar.dart';
import 'package:dailydose/widgets/section_header.dart';
import 'package:dailydose/widgets/slot_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Renders the busiest widgets on a small phone at every text size,
/// including the largest the app allows, in both languages. Any clipped
/// layout shows up as a RenderFlex overflow error and fails the test.
void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    Get.addTranslations(AppTranslations().keys);
  });

  group('AppScale', () {
    test('clamps the phone font setting and the total', () {
      MediaQueryData mq(double sys, double width) =>
          MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(sys));
      double s(double sys, double w, TextSizeOption o) => AppScale.scaler(mq(sys, w), o).scale(1);

      expect(s(1, 390, TextSizeOption.normal), closeTo(1.08, 1e-9));
      expect(s(1, 320, TextSizeOption.normal), closeTo(0.9 * 1.08, 1e-9)); // small phone
      expect(s(1, 800, TextSizeOption.normal), closeTo(1.2 * 1.08, 1e-9)); // tablet
      expect(s(3, 390, TextSizeOption.normal), closeTo(1.6 * 1.08, 1e-9)); // system clamp
      expect(s(3, 800, TextSizeOption.extraLarge), 2.0); // total clamp
    });
  });

  // Largest possible scale, plus each option at the default phone setting.
  final scales = <double>{2.0, for (final o in TextSizeOption.values) o.factor};

  for (final lang in [AppTranslations.english, AppTranslations.bangla]) {
    for (final scale in scales) {
      testWidgets('no overflow · ${lang.languageCode} · ${scale}x', (tester) async {
        Get.locale = lang;
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        const late = ScheduleSlot(
          type: LogType.medicine,
          refId: 'm',
          title: 'Metformin 500 mg extended release',
          detail: '1 tablet · after food',
          minutes: 8 * 60,
          state: SlotState.late,
        );
        const meal = ScheduleSlot(
          type: LogType.meal,
          refId: 'b',
          title: 'Breakfast',
          minutes: 8 * 60,
          state: SlotState.upcoming,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: MediaQueryData(size: const Size(360, 740), textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SlotTile(slot: late, onTaken: (_) {}),
                    const SizedBox(height: 8),
                    SlotTile(slot: meal, onTaken: (_) {}),
                    SectionHeader('sec_morning'.tr, trailing: '2/3'),
                    TileGroup(
                      children: [
                        ListTile(
                          leading: const TileIcon(Icons.translate_rounded),
                          title: Text('fam_text_size'.tr),
                          subtitle: Text('fam_notifications_sub'.tr),
                        ),
                      ],
                    ),
                  ],
                ),
                bottomNavigationBar: AppNavBar(
                  selectedIndex: 0,
                  onSelected: (_) {},
                  items: [
                    AppNavItem(icon: Icons.today, selectedIcon: Icons.today, label: 'tab_today'.tr, badge: 3),
                    AppNavItem(icon: Icons.medication, selectedIcon: Icons.medication, label: 'tab_medicines'.tr),
                    AppNavItem(icon: Icons.history, selectedIcon: Icons.history, label: 'tab_history'.tr),
                    AppNavItem(icon: Icons.group, selectedIcon: Icons.group, label: 'tab_family'.tr),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
