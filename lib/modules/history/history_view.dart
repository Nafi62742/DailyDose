import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/app_scale.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import 'history_controller.dart';

class HistoryView extends GetView<HistoryController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('hist_title'.tr)),
      body: Obx(() {
        final days = controller.summaries;
        final compact = AppScale.of(context) > 1.25;
        final adherence = controller.medicineAdherence;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Row(children: [
              Expanded(
                child: _Stat(
                  label: 'hist_taken_pct'.tr,
                  value: adherence == null ? '—' : '${L10n.n((adherence * 100).round())}%',
                  color: StatusColors.taken,
                  icon: Icons.check_circle_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  label: L10n.tr('hist_missed_days', {'n': HistoryController.days}),
                  value: L10n.n(controller.missedCount),
                  color: StatusColors.missed,
                  icon: Icons.warning_amber_rounded,
                ),
              ),
            ]),
            const SizedBox(height: 16),
            SegmentedButton<HistoryFilter>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: HistoryFilter.all, label: Text('filter_all'.tr)),
                ButtonSegment(
                    value: HistoryFilter.medicines,
                    label: Text('filter_medicines'.tr),
                    // Icons go at big text sizes so the three labels still fit.
                    icon: compact ? null : const Icon(Icons.medication_outlined)),
                ButtonSegment(
                    value: HistoryFilter.meals,
                    label: Text('filter_meals'.tr),
                    icon: compact ? null : const Icon(Icons.restaurant_outlined)),
              ],
              selected: {controller.filter.value},
              onSelectionChanged: (s) => controller.filter.value = s.first,
            ),
            const SizedBox(height: 12),
            if (days.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text('hist_nothing'.tr, textAlign: TextAlign.center),
              ),
            for (final d in days) ...[
              _DayCard(day: d, today: controller.s.now),
              const SizedBox(height: 10),
            ],
          ],
        );
      }),
    );
  }
}

class _DayCard extends StatelessWidget {
  final DaySummary day;
  final DateTime today;
  const _DayCard({required this.day, required this.today});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final total = day.slots.length;
    return Card(
      color: t.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(AppRoutes.dayDetail, arguments: day.dateKey),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(children: [
            Icon(
              day.missed > 0 ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
              color: day.missed > 0 ? StatusColors.missed : StatusColors.taken,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(TimeUtils.friendlyDay(day.dateKey, today),
                    style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  L10n.tr('hist_summary', {'done': day.done, 'skipped': day.skipped, 'missed': day.missed}),
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                // Proportional bar: taken / skipped / missed.
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 6,
                    child: Row(children: [
                      if (day.done > 0) Expanded(flex: day.done, child: Container(color: StatusColors.taken)),
                      if (day.skipped > 0)
                        Expanded(flex: day.skipped, child: Container(color: StatusColors.skipped)),
                      if (day.missed > 0) Expanded(flex: day.missed, child: Container(color: StatusColors.missed)),
                      if (total == 0) const Spacer(),
                    ]),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _Stat({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: color.withValues(alpha: 0.10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(value, style: t.textTheme.headlineMedium?.copyWith(color: color, fontWeight: FontWeight.bold)),
          Text(label, style: t.textTheme.bodyMedium),
        ]),
      ),
    );
  }
}
