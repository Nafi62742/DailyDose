import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../../core/utils/app_scale.dart';
import '../../widgets/avatars.dart';
import '../../widgets/feedback.dart';
import '../../widgets/page_app_bar.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/section_header.dart';
import '../history/history_controller.dart';
import 'medicine_detail_controller.dart';

class MedicineDetailView extends GetView<MedicineDetailController> {
  const MedicineDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Obx(() {
      final m = controller.medicine;
      if (m == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      final logs = controller.logs;
      final adherence = controller.adherence;
      final todayLogs = controller.todayLogs;

      return Scaffold(
        appBar: pageAppBar(
          context,
          '',
          actions: [
            IconButton(
              tooltip: 'edit'.tr,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Get.toNamed(AppRoutes.medicineForm, arguments: m),
            ),
            PopupMenuButton<String>(
              onSelected: (v) => v == 'toggle' ? controller.toggleActive() : controller.delete(),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'toggle', child: Text(m.active ? 'med_stop'.tr : 'med_resume'.tr)),
                PopupMenuItem(value: 'delete', child: Text('delete'.tr)),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // ---- Header ----
            Row(
              children: [
                if (!AppScale.stackRows(context)) ...[
                  Hero(tag: 'med-${m.id}', child: IconAvatar.medicine(context, radius: 32)),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Big text: the badge sits above the name instead.
                      if (AppScale.stackRows(context)) ...[
                        Hero(tag: 'med-${m.id}', child: IconAvatar.medicine(context, radius: 32)),
                        const SizedBox(height: 12),
                      ],
                      Text(m.name, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                      if (m.subtitle.isNotEmpty) Text(m.subtitle, style: t.textTheme.bodyLarge),
                      if (m.courseLabel(controller.medicines.s.todayKey) case final course?)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(course, style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.primary)),
                        ),
                      if (!m.active)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'md_status_stopped'.tr,
                            style: t.textTheme.labelLarge?.copyWith(color: AppColors.of(context).late),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            // ---- Schedule (with today's status per dose) ----
            SectionHeader(
              'md_schedule'.tr,
              icon: Icons.schedule_rounded,
              trailing: m.asNeeded
                  ? null
                  : m.times.length == 1
                  ? 'med_once_a_day'.tr
                  : L10n.tr('med_times_a_day', {'n': m.times.length}),
            ),
            TileGroup(
              children: [
                if (m.asNeeded)
                  ListTile(
                    leading: AppScale.lead(context, const TileIcon(Icons.healing_rounded)),
                    title: Text('need_title'.tr),
                    subtitle: Text(m.gapLabel == null ? 'need_no_gap'.tr : 'need_apart'.trParams({'gap': m.gapLabel!})),
                  ),
                for (final time in m.times)
                  ListTile(
                    leading: AppScale.lead(context, const TileIcon(Icons.alarm_rounded)),
                    title: Text(TimeUtils.format(time)),
                    subtitle: Text(m.foodTiming.label),
                    trailing: StatusChip.forLog(
                      context,
                      todayLogs.firstWhereOrNull((l) => l.slotMinutes == time)?.status,
                    ),
                  ),
              ],
            ),

            // ---- Pills left ----
            SectionHeader('md_stock'.tr, icon: Icons.inventory_2_outlined),
            TileGroup(
              children: [
                ListTile(
                  leading: AppScale.lead(
                    context,
                    TileIcon(Icons.medication_liquid_rounded, color: m.isLow ? AppColors.of(context).missed : null),
                  ),
                  title: Text(m.stockLabel ?? 'md_stock_off'.tr),
                  subtitle: Text(
                    !m.tracksStock
                        ? 'md_stock_off_sub'.tr
                        : m.isLow
                        ? 'stock_low'.tr
                        : L10n.tr('md_stock_per_dose', {'n': MedicineModel.count(m.perDose)}),
                    style: m.isLow ? TextStyle(color: AppColors.of(context).missed, fontWeight: FontWeight.w700) : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.tonalIcon(
                      onPressed: controller.refill,
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: Text(m.tracksStock ? 'stock_refill'.tr : 'stock_start'.tr),
                    ),
                  ),
                ),
              ],
            ),

            // ---- Last 14 days ----
            SectionHeader(
              L10n.tr('md_last_days', {'n': HistoryController.days}),
              icon: Icons.insights_rounded,
              trailing: adherence == null ? null : L10n.tr('md_taken_pct', {'pct': (adherence * 100).round()}),
            ),
            if (logs.isEmpty)
              EmptyState(message: 'md_no_logs'.tr)
            else
              _DoseStrip(logs: logs, today: controller.medicines.s.now),

            // ---- Details ----
            if ((m.prescribedBy?.isNotEmpty ?? false) || (m.notes?.isNotEmpty ?? false)) ...[
              SectionHeader('md_details'.tr, icon: Icons.info_outline_rounded),
              TileGroup(
                children: [
                  if (m.prescribedBy?.isNotEmpty ?? false)
                    ListTile(
                      leading: AppScale.lead(context, const TileIcon(Icons.local_hospital_outlined)),
                      title: Text(m.prescribedBy!),
                      subtitle: Text('med_prescribed_label'.tr),
                    ),
                  if (m.notes?.isNotEmpty ?? false)
                    ListTile(
                      leading: AppScale.lead(context, const TileIcon(Icons.sticky_note_2_outlined)),
                      title: Text(m.notes!),
                      subtitle: Text('med_notes'.tr),
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }
}

/// A row of coloured dots, one per logged dose, newest first.
class _DoseStrip extends StatelessWidget {
  final List<LogModel> logs;
  final DateTime today;
  const _DoseStrip({required this.logs, required this.today});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final l in logs)
              Tooltip(
                message: '${TimeUtils.friendlyDay(l.dateKey, today)} · ${TimeUtils.format(l.slotMinutes)}',
                child: Container(
                  width: AppScale.size(context, 22),
                  height: AppScale.size(context, 22),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: l.status.color(context)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
