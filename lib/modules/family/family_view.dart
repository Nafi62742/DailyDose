import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/services/text_size_service.dart';
import '../../app/theme/app_theme.dart';
import '../../core/services/theme_service.dart';
import '../../core/utils/l10n.dart';
import '../../data/models/member_model.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/avatars.dart';
import '../../widgets/feedback.dart';
import '../../widgets/info_card.dart';
import '../../widgets/page_app_bar.dart';
import '../../widgets/section_header.dart';
import 'family_controller.dart';

/// Hub: a profile card, then tiles that open each sub-screen.
class FamilyView extends GetView<FamilyController> {
  const FamilyView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = controller.s;
    return Scaffold(
      appBar: pageAppBar(context, 'tab_family'.tr),
      body: Obx(() {
        final family = s.family.value;
        final langLabel = s.language.code.value == 'bn' ? 'বাংলা' : 'English';
        final textSize = Get.find<TextSizeService>();
        final theme = Get.find<ThemeService>();
        final hero = AppColors.of(context);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // ---- Profile ----
            InfoCard(
              color: hero.hero,
              padding: const EdgeInsets.all(20),
              leading: InitialAvatar(
                s.myName.value,
                radius: 28,
                background: hero.onHero.withValues(alpha: 0.18),
                foreground: hero.onHero,
              ),
              title: s.myName.value,
              titleStyle: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: hero.onHero),
              subtitles: ['${s.storage.role.label} · ${family?.patientName ?? ''}'],
              subtitleStyle: t.textTheme.bodyMedium?.copyWith(color: hero.onHero),
              trailing: Icon(Icons.edit_outlined, color: hero.onHero),
              onTap: controller.editName,
            ),

            // ---- Family ----
            SectionHeader('fam_section_family'.tr),
            TileGroup(
              children: [
                NavTile(
                  icon: Icons.person_add_alt_1_rounded,
                  title: 'fam_invite'.tr,
                  subtitle: family?.joinCode ?? 'fam_invite_sub'.tr,
                  onTap: () => Get.toNamed(AppRoutes.invite),
                ),
                NavTile(
                  icon: Icons.groups_rounded,
                  title: 'fam_members'.tr,
                  subtitle: L10n.tr('fam_members_count', {'n': s.members.length}),
                  onTap: () => Get.toNamed(AppRoutes.members),
                ),
                NavTile(
                  icon: Icons.restaurant_rounded,
                  title: 'fam_meal_times'.tr,
                  subtitle: L10n.tr('fam_meals_count', {'n': s.meals.length}),
                  onTap: () => Get.toNamed(AppRoutes.mealTimes),
                ),
              ],
            ),

            // ---- Settings ----
            SectionHeader('fam_section_settings'.tr),
            TileGroup(
              children: [
                NavTile(
                  icon: Icons.tune_rounded,
                  title: 'fam_preferences'.tr,
                  subtitle: [
                    ThemeService.key(theme.mode.value).tr,
                    textSize.option.value.key.tr,
                    langLabel,
                  ].join(' · '),
                  onTap: () => Get.toNamed(AppRoutes.preferences),
                ),
              ],
            ),
            const SizedBox(height: 24),

            OutlinedButton.icon(
              onPressed: controller.leave,
              style: OutlinedButton.styleFrom(
                foregroundColor: t.colorScheme.error,
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.logout),
              label: Text('fam_leave'.tr),
            ),
            const SizedBox(height: 8),
            if (controller.canDeleteFamily)
              TextButton.icon(
                onPressed: controller.deleteFamily,
                style: TextButton.styleFrom(foregroundColor: t.colorScheme.error),
                icon: const Icon(Icons.delete_forever_outlined),
                label: Text('fam_delete'.tr),
              )
            else
              InfoNote('fam_delete_who'.tr),
            const SizedBox(height: 24),
            const Center(child: LogoMark(size: 40)),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'fam_version'.trParams({'v': controller.version.value}),
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        );
      }),
    );
  }
}

extension MemberRoleSort on List<MemberModel> {
  /// Patient first, then everyone else by name.
  List<MemberModel> sortedForDisplay() =>
      [...this]..sort((a, b) => a.role == b.role ? a.name.compareTo(b.name) : (a.role == MemberRole.patient ? -1 : 1));
}
