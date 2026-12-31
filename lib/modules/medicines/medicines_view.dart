import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/medicine_model.dart';
import '../../widgets/section_header.dart';
import 'medicines_controller.dart';
import '../../widgets/feedback.dart';
import '../../widgets/page_app_bar.dart';
import '../../widgets/avatars.dart';
import '../../widgets/info_card.dart';

class MedicinesView extends GetView<MedicinesController> {
  const MedicinesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pageAppBar(context, 'med_title'.tr),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.medicineForm),
        icon: const Icon(Icons.add),
        label: Text('med_add'.tr),
      ),
      body: Obx(() {
        final active = controller.active;
        final stopped = controller.stopped;
        if (controller.s.medicines.isEmpty) {
          return EmptyState(icon: Icons.medication_outlined, message: 'med_empty'.tr);
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            if (active.isNotEmpty) ...[
              SectionHeader('med_active'.tr, icon: Icons.medication_rounded, trailing: L10n.n(active.length)),
              for (final m in active) ...[_MedicineCard(m: m), const SizedBox(height: 10)],
            ],
            if (stopped.isNotEmpty) ...[
              SectionHeader(
                'med_stopped'.tr,
                icon: Icons.pause_circle_outline_rounded,
                trailing: L10n.n(stopped.length),
              ),
              for (final m in stopped) ...[_MedicineCard(m: m), const SizedBox(height: 10)],
            ],
          ],
        );
      }),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  final MedicineModel m;
  const _MedicineCard({required this.m});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final today = Get.find<MedicinesController>().s.todayKey;
    return Opacity(
      opacity: m.isCurrent(today) ? 1 : 0.6,
      child: InfoCard(
        leading: Hero(tag: 'med-${m.id}', child: IconAvatar.medicine(context, radius: 20)),
        title: m.name,
        subtitles: [m.subtitle, m.courseLabel(today) ?? ''],
        below: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.asNeeded ? m.asNeededLabel : m.times.map(TimeUtils.format).join('  ·  '),
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.primary),
            ),
            if (m.stockLabel case final stock?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  m.isLow ? 'stock_low_label'.trParams({'left': stock}) : stock,
                  style: t.textTheme.bodySmall?.copyWith(
                    color: m.isLow ? AppColors.of(context).missed : t.colorScheme.onSurfaceVariant,
                    fontWeight: m.isLow ? FontWeight.w700 : null,
                  ),
                ),
              ),
          ],
        ),
        onTap: () => Get.toNamed(AppRoutes.medicineDetail, arguments: m.id),
      ),
    );
  }
}
