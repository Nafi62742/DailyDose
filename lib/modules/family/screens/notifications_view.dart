import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_scale.dart';
import '../../../data/models/grace.dart';
import '../../../data/models/log_model.dart';
import '../../../widgets/page_app_bar.dart';
import '../../../widgets/wrap_text.dart';
import '../../../widgets/section_header.dart';
import '../family_controller.dart';

class NotificationsView extends GetView<FamilyController> {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = controller.s;
    return Scaffold(
      appBar: pageAppBar(context, 'fam_notifications'.tr),
      body: Obx(() {
        final grace = s.family.value?.grace ?? const Grace();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            SectionHeader('fam_section_settings'.tr, icon: Icons.phone_android_rounded),
            TileGroup(
              children: [
                if (s.isPatient)
                  SwitchListTile(
                    secondary: AppScale.lead(context, const TileIcon(Icons.alarm_rounded)),
                    title: Text('fam_reminders'.tr),
                    subtitle: Text('fam_reminders_sub'.tr),
                    value: controller.remindersOn.value,
                    onChanged: controller.setReminders,
                  ),
                if (s.isPatient && controller.remindersOn.value)
                  SwitchListTile(
                    secondary: AppScale.lead(context, const TileIcon(Icons.repeat_rounded)),
                    title: Text('fam_repeat'.tr),
                    subtitle: Text('fam_repeat_sub'.tr),
                    value: controller.repeatOn.value,
                    onChanged: controller.setRepeat,
                  ),
                SwitchListTile(
                  secondary: AppScale.lead(context, const TileIcon(Icons.campaign_rounded)),
                  title: Text('fam_updates'.tr),
                  subtitle: Text(
                    s.isPatient
                        ? 'fam_updates_sub_patient'.tr
                        : 'fam_updates_sub_family'.trParams({'name': s.patientName}),
                  ),
                  value: controller.myNotify,
                  onChanged: controller.setNotify,
                ),
              ],
            ),
            SectionHeader('fam_grace'.tr, icon: Icons.timer_outlined),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text('fam_grace_sub'.tr, style: Theme.of(context).textTheme.bodyMedium),
            ),
            for (final (type, label) in const [
              (LogType.medicine, 'filter_medicines'),
              (LogType.meal, 'filter_meals'),
            ]) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                child: Text(label.tr, style: Theme.of(context).textTheme.titleMedium),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in FamilyController.graceOptions[type]!)
                    ChoiceChip(
                      label: WrapText(FamilyController.graceLabel(m)),
                      selected: grace.of(type) == m,
                      onSelected: (_) => controller.setGrace(type, m),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ],
        );
      }),
    );
  }
}
