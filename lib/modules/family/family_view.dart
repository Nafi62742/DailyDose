import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/services/text_size_service.dart';
import '../../core/utils/l10n.dart';
import '../../data/models/member_model.dart';
import '../../widgets/app_logo.dart';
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
      appBar: AppBar(title: Text('tab_family'.tr)),
      body: Obx(() {
        final family = s.family.value;
        final langLabel = s.language.code.value == 'bn' ? 'বাংলা' : 'English';
        final textSize = Get.find<TextSizeService>();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // ---- Profile ----
            Card(
              color: t.colorScheme.primaryContainer,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: controller.editName,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: t.colorScheme.primary,
                      child: Text(
                        s.myName.value.isEmpty ? '?' : s.myName.value.characters.first.toUpperCase(),
                        style: t.textTheme.titleLarge?.copyWith(color: t.colorScheme.onPrimary),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.myName.value,
                            style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                        Text(
                          '${s.storage.role.label} · ${family?.patientName ?? ''}',
                          style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onPrimaryContainer),
                        ),
                      ]),
                    ),
                    Icon(Icons.edit_outlined, color: t.colorScheme.onPrimaryContainer),
                  ]),
                ),
              ),
            ),

            // ---- Family ----
            SectionHeader('fam_section_family'.tr),
            TileGroup(children: [
              _HubTile(
                icon: Icons.person_add_alt_1_rounded,
                title: 'fam_invite'.tr,
                subtitle: family?.joinCode ?? 'fam_invite_sub'.tr,
                route: AppRoutes.invite,
              ),
              _HubTile(
                icon: Icons.groups_rounded,
                title: 'fam_members'.tr,
                subtitle: L10n.tr('fam_members_count', {'n': s.members.length}),
                route: AppRoutes.members,
              ),
              _HubTile(
                icon: Icons.restaurant_rounded,
                title: 'fam_meal_times'.tr,
                subtitle: L10n.tr('fam_meals_count', {'n': s.meals.length}),
                route: AppRoutes.mealTimes,
              ),
            ]),

            // ---- Settings ----
            SectionHeader('fam_section_settings'.tr),
            TileGroup(children: [
              _HubTile(
                icon: Icons.notifications_active_rounded,
                title: 'fam_notifications'.tr,
                subtitle: 'fam_notifications_sub'.tr,
                route: AppRoutes.notifications,
              ),
              _HubTile(
                icon: Icons.translate_rounded,
                title: 'fam_language'.tr,
                subtitle: langLabel,
                route: AppRoutes.language,
              ),
              _HubTile(
                icon: Icons.format_size_rounded,
                title: 'fam_text_size'.tr,
                subtitle: textSize.option.value.key.tr,
                route: AppRoutes.textSize,
              ),
            ]),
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
            const SizedBox(height: 24),
            const Center(child: LogoMark(size: 40)),
            const SizedBox(height: 8),
            Center(
              child: Text('fam_version'.trParams({'v': controller.version.value}),
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            ),
          ],
        );
      }),
    );
  }
}

class _HubTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  const _HubTile({required this.icon, required this.title, required this.subtitle, required this.route});

  @override
  Widget build(BuildContext context) => ListTile(
        leading: TileIcon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Get.toNamed(route),
      );
}

extension MemberRoleSort on List<MemberModel> {
  /// Patient first, then everyone else by name.
  List<MemberModel> sortedForDisplay() => [...this]
    ..sort((a, b) => a.role == b.role
        ? a.name.compareTo(b.name)
        : (a.role == MemberRole.patient ? -1 : 1));
}
