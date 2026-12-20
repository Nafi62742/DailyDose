import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_palettes.dart';
import '../../../core/services/text_size_service.dart';
import '../../../core/services/theme_service.dart';
import '../../../core/utils/app_scale.dart';
import '../../../widgets/avatars.dart';
import '../../../widgets/dose_actions.dart';
import '../../../widgets/feedback.dart';
import '../../../widgets/language_picker.dart';
import '../../../widgets/page_app_bar.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/wrap_text.dart';

/// Family → Preferences: everything a person can set for this phone, in one
/// place. Theme, text size and language apply straight away; notifications
/// open their own screen because they also hold family-wide settings.
class PreferencesView extends StatelessWidget {
  const PreferencesView({super.key});

  static const _themeIcons = {
    ThemeMode.system: Icons.brightness_auto_rounded,
    ThemeMode.light: Icons.light_mode_rounded,
    ThemeMode.dark: Icons.dark_mode_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeService>();
    final ts = Get.find<TextSizeService>();
    return Scaffold(
      appBar: pageAppBar(context, 'fam_preferences'.tr),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          // ---- Theme ----
          SectionHeader('fam_theme'.tr, icon: Icons.contrast_rounded),
          TileGroup(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: WrapText('theme_colours'.tr, style: Theme.of(context).textTheme.titleSmall),
              ),
              const Padding(padding: EdgeInsets.fromLTRB(12, 0, 12, 16), child: _PalettePicker()),
            ],
          ),
          const SizedBox(height: 12),
          TileGroup(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: WrapText('theme_brightness'.tr, style: Theme.of(context).textTheme.titleSmall),
              ),
              Obx(
                () => RadioGroup<ThemeMode>(
                  groupValue: theme.mode.value,
                  onChanged: (m) => m == null ? null : theme.change(m),
                  child: Column(
                    children: [
                      for (final m in ThemeMode.values)
                        RadioListTile<ThemeMode>(
                          value: m,
                          // Icons give way to the words at very large text.
                          secondary: AppScale.of(context) > 1.3 ? null : Icon(_themeIcons[m]),
                          title: WrapText(ThemeService.key(m).tr),
                          subtitle: m == ThemeMode.system ? WrapText('theme_system_sub'.tr) : null,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // ---- Text size ----
          SectionHeader('fam_text_size'.tr, icon: Icons.format_size_rounded),
          const _Preview(),
          const SizedBox(height: 8),
          TileGroup(
            children: [
              Obx(
                () => RadioGroup<TextSizeOption>(
                  groupValue: ts.option.value,
                  onChanged: (o) => o == null ? null : ts.change(o),
                  child: Column(
                    children: [
                      for (final o in TextSizeOption.values)
                        RadioListTile<TextSizeOption>(
                          value: o,
                          // Each option is drawn at its own size, relative to
                          // the current one, so the choice is visible.
                          title: WrapText(o.key.tr),
                        ).scaledBy(o.factor / ts.option.value.factor),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InfoNote('ts_auto_note'.tr),

          // ---- Language ----
          SectionHeader('fam_language'.tr, icon: Icons.translate_rounded),
          const TileGroup(children: [LanguageOptions()]),

          // ---- Notifications ----
          SectionHeader('fam_notifications'.tr, icon: Icons.notifications_active_rounded),
          TileGroup(
            children: [
              NavTile(
                icon: Icons.notifications_active_rounded,
                title: 'fam_notifications'.tr,
                subtitle: 'fam_notifications_sub'.tr,
                onTap: () => Get.toNamed(AppRoutes.notifications),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InfoNote('pref_note'.tr),
        ],
      ),
    );
  }
}

/// Round swatches, one per palette: the left half is the main colour, the
/// right half the meal colour. Like Remindly's theme picker.
class _PalettePicker extends StatelessWidget {
  const _PalettePicker();

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeService>();
    return Obx(
      () => Wrap(
        spacing: 4,
        runSpacing: 12,
        children: [
          for (final p in AppPalette.all)
            _Swatch(palette: p, selected: theme.palette.value == p, onTap: () => theme.changePalette(p)),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.palette, required this.selected, required this.onTap});

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dot = AppScale.size(context, 52);
    final name = palette.key.tr;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? 'pal_selected'.trParams({'name': name}) : name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          // Wide enough for the longest name at normal size; longer names
          // and bigger text wrap under the dot.
          width: dot + 28,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: dot,
                  height: dot,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: selected ? t.colorScheme.onSurface : Colors.transparent, width: 3),
                  ),
                  child: ClipOval(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Stretch: an empty ColoredBox is 0 high otherwise.
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: ColoredBox(color: palette.main)),
                            Expanded(child: ColoredBox(color: palette.meal)),
                          ],
                        ),
                        if (selected) Icon(Icons.check_rounded, color: Colors.white, size: dot * 0.45),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                WrapText(
                  name,
                  textAlign: TextAlign.center,
                  style: t.textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? t.colorScheme.onSurface : t.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension on Widget {
  /// Draws this widget's text at [factor] times the current text size.
  Widget scaledBy(double factor) => Builder(
    builder: (context) {
      final mq = MediaQuery.of(context);
      return MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(1) * factor)),
        child: this,
      );
    },
  );
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ts_preview'.tr.toUpperCase(),
              style: t.textTheme.labelMedium?.copyWith(color: t.colorScheme.primary, letterSpacing: 0.8),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconAvatar.medicine(context),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ts_sample_title'.tr, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      Text(
                        'ts_sample_sub'.tr,
                        style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DoseActions(onTaken: () {}, onSkip: () {}),
          ],
        ),
      ),
    );
  }
}
