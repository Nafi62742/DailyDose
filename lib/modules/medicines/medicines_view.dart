import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/medicine_model.dart';
import '../../widgets/section_header.dart';
import 'medicines_controller.dart';

class MedicinesView extends GetView<MedicinesController> {
  const MedicinesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('med_title'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.medicineForm),
        icon: const Icon(Icons.add),
        label: Text('med_add'.tr),
      ),
      body: Obx(() {
        final active = controller.active;
        final stopped = controller.stopped;
        if (controller.s.medicines.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text('med_empty'.tr, textAlign: TextAlign.center),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            if (active.isNotEmpty) ...[
              SectionHeader('med_active'.tr,
                  icon: Icons.medication_rounded, trailing: L10n.n(active.length)),
              for (final m in active) ...[_MedicineCard(m: m), const SizedBox(height: 10)],
            ],
            if (stopped.isNotEmpty) ...[
              SectionHeader('med_stopped'.tr,
                  icon: Icons.pause_circle_outline_rounded, trailing: L10n.n(stopped.length)),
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
    return Opacity(
      opacity: m.active ? 1 : 0.6,
      child: Card(
        color: t.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(AppRoutes.medicineDetail, arguments: m.id),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Row(children: [
              Hero(
                tag: 'med-${m.id}',
                child: CircleAvatar(
                  backgroundColor: t.colorScheme.secondaryContainer,
                  child: Icon(Icons.medication_rounded, color: t.colorScheme.onSecondaryContainer),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.name, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  if (m.subtitle.isNotEmpty) Text(m.subtitle, style: t.textTheme.bodyMedium),
                  const SizedBox(height: 6),
                  Text(
                    m.times.map(TimeUtils.format).join('  ·  '),
                    style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.primary),
                  ),
                ]),
              ),
              const Icon(Icons.chevron_right),
            ]),
          ),
        ),
      ),
    );
  }
}
