import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_scale.dart';
import '../../../app/routes/app_routes.dart';
import '../../../data/models/member_model.dart';
import '../../../widgets/avatars.dart';
import '../../../widgets/page_app_bar.dart';
import '../../../widgets/section_header.dart';
import '../../../widgets/wrap_text.dart';
import '../family_controller.dart';
import '../family_view.dart';

class MembersView extends GetView<FamilyController> {
  const MembersView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = controller.s;
    return Scaffold(
      appBar: pageAppBar(context, 'fam_members'.tr),
      body: Obx(() {
        final members = s.members.sortedForDisplay();
        final patients = members.where((m) => m.role == MemberRole.patient).toList();
        final family = members.where((m) => m.role != MemberRole.patient).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            for (final (title, icon, group) in [
              ('role_patient', Icons.favorite_rounded, patients),
              ('role_caregiver', Icons.family_restroom_rounded, family),
            ])
              if (group.isNotEmpty) ...[
                SectionHeader(title.tr, icon: icon),
                TileGroup(
                  children: [
                    for (final m in group)
                      ListTile(
                        leading: AppScale.lead(context, InitialAvatar(m.name)),
                        title: Text(m.uid == s.uid ? 'fam_you'.trParams({'name': m.name}) : m.name),
                        subtitle: Text(m.role.label),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(m.notify ? Icons.notifications_active_outlined : Icons.notifications_off_outlined),
                            if (controller.canDeleteFamily && m.uid != s.uid)
                              IconButton(
                                tooltip: 'fam_remove_btn'.tr,
                                onPressed: controller.changingCode.value ? null : () => controller.removeMember(m),
                                icon: const Icon(Icons.person_remove_outlined),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.invite),
              icon: const Icon(Icons.qr_code_2_rounded),
              label: WrapText('fam_add_member'.tr),
            ),
          ],
        );
      }),
    );
  }
}
