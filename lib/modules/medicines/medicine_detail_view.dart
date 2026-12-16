import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/log_model.dart';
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
        appBar: AppBar(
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
            Row(children: [
              Hero(
                tag: 'med-${m.id}',
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: t.colorScheme.secondaryContainer,
                  child: Icon(Icons.medication_rounded, size: 32, color: t.colorScheme.onSecondaryContainer),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.name, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  if (m.subtitle.isNotEmpty) Text(m.subtitle, style: t.textTheme.bodyLarge),
                  if (!m.active)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('md_status_stopped'.tr,
                          style: t.textTheme.labelLarge?.copyWith(color: StatusColors.late)),
                    ),
                ]),
              ),
            ]),

            // ---- Schedule (with today's status per dose) ----
            SectionHeader('md_schedule'.tr,
                icon: Icons.schedule_rounded,
                trailing: m.times.length == 1
                    ? 'med_once_a_day'.tr
                    : L10n.tr('med_times_a_day', {'n': m.times.length})),
            TileGroup(children: [
              for (final time in m.times)
                ListTile(
                  leading: const TileIcon(Icons.alarm_rounded),
                  title: Text(TimeUtils.format(time)),
                  subtitle: Text(m.foodTiming.label),
                  trailing: _TodayChip(log: todayLogs.firstWhereOrNull((l) => l.slotMinutes == time)),
                ),
            ]),

            // ---- Last 14 days ----
            SectionHeader(
              L10n.tr('md_last_days', {'n': HistoryController.days}),
              icon: Icons.insights_rounded,
              trailing: adherence == null ? null : L10n.tr('md_taken_pct', {'pct': (adherence * 100).round()}),
            ),
            if (logs.isEmpty)
              Padding(padding: const EdgeInsets.all(16), child: Text('md_no_logs'.tr))
            else
              _DoseStrip(logs: logs, today: controller.medicines.s.now),

            // ---- Details ----
            if ((m.prescribedBy?.isNotEmpty ?? false) || (m.notes?.isNotEmpty ?? false)) ...[
              SectionHeader('md_details'.tr, icon: Icons.info_outline_rounded),
              TileGroup(children: [
                if (m.prescribedBy?.isNotEmpty ?? false)
                  ListTile(
                    leading: const TileIcon(Icons.local_hospital_outlined),
                    title: Text(m.prescribedBy!),
                    subtitle: Text('med_prescribed_label'.tr),
                  ),
                if (m.notes?.isNotEmpty ?? false)
                  ListTile(
                    leading: const TileIcon(Icons.sticky_note_2_outlined),
                    title: Text(m.notes!),
                    subtitle: Text('med_notes'.tr),
                  ),
              ]),
            ],
          ],
        ),
      );
    });
  }
}

class _TodayChip extends StatelessWidget {
  final LogModel? log;
  const _TodayChip({required this.log});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (log?.status) {
      LogStatus.taken => (StatusColors.taken, 'st_taken'.tr),
      LogStatus.skipped => (StatusColors.skipped, 'st_skipped'.tr),
      LogStatus.missed => (StatusColors.missed, 'st_missed'.tr),
      null => (Theme.of(context).colorScheme.outline, '—'),
    };
    return Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600));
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
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final l in logs)
            Tooltip(
              message: '${TimeUtils.friendlyDay(l.dateKey, today)} · ${TimeUtils.format(l.slotMinutes)}',
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: switch (l.status) {
                    LogStatus.taken => StatusColors.taken,
                    LogStatus.skipped => StatusColors.skipped,
                    LogStatus.missed => StatusColors.missed,
                  },
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
