import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/app_scale.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../widgets/choice_segments.dart';
import '../../widgets/feedback.dart';
import '../../widgets/info_card.dart';
import '../../widgets/page_app_bar.dart';
import 'history_controller.dart';

class HistoryView extends GetView<HistoryController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pageAppBar(context, 'hist_title'.tr),
      body: Obx(() {
        final days = controller.summaries;
        final adherence = controller.medicineAdherence;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            // Stat cards share a row, but stack once the big numbers and
            // labels wouldn't fit side by side.
            _StatRow(
              children: [
                _Stat(
                  label: 'hist_taken_pct'.tr,
                  value: adherence == null ? '—' : '${L10n.n((adherence * 100).round())}%',
                  color: AppColors.of(context).taken,
                  icon: Icons.check_circle_rounded,
                ),
                _Stat(
                  label: L10n.tr('hist_missed_days', {'n': HistoryController.days}),
                  value: L10n.n(controller.missedCount),
                  color: AppColors.of(context).missed,
                  icon: Icons.warning_amber_rounded,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ChoiceSegments<HistoryFilter>(
              choices: [
                Choice(HistoryFilter.all, 'filter_all'.tr),
                Choice(HistoryFilter.medicines, 'filter_medicines'.tr, icon: Icons.medication_outlined),
                Choice(HistoryFilter.meals, 'filter_meals'.tr, icon: Icons.restaurant_outlined),
              ],
              selected: controller.filter.value,
              onChanged: (f) => controller.filter.value = f,
            ),
            const SizedBox(height: 12),
            if (days.isEmpty) EmptyState(icon: Icons.insights_outlined, message: 'hist_nothing'.tr),
            for (final d in days) ...[_DayCard(day: d, today: controller.s.now), const SizedBox(height: 10)],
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
    return InfoCard(
      leading: Icon(
        day.missed > 0 ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
        color: day.missed > 0 ? AppColors.of(context).missed : AppColors.of(context).taken,
        size: AppScale.size(context, 24),
      ),
      title: TimeUtils.friendlyDay(day.dateKey, today),
      subtitles: [
        L10n.tr('hist_summary', {'done': day.done, 'skipped': day.skipped, 'missed': day.missed}),
      ],
      subtitleStyle: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
      // Proportional bar: taken / skipped / missed.
      below: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 6,
          child: Row(
            children: [
              if (day.done > 0)
                Expanded(
                  flex: day.done,
                  child: Container(color: AppColors.of(context).taken),
                ),
              if (day.skipped > 0)
                Expanded(
                  flex: day.skipped,
                  child: Container(color: AppColors.of(context).skipped),
                ),
              if (day.missed > 0)
                Expanded(
                  flex: day.missed,
                  child: Container(color: AppColors.of(context).missed),
                ),
              if (total == 0) const Spacer(),
            ],
          ),
        ),
      ),
      onTap: () => Get.toNamed(AppRoutes.dayDetail, arguments: day.dateKey),
    );
  }
}

/// Two stat cards side by side, stacked when the text is too big for that.
class _StatRow extends StatelessWidget {
  final List<Widget> children;
  const _StatRow({required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.maxWidth / AppScale.of(context) >= 300;
      if (!side) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 12), children[i]],
          ],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: children[i]),
            ],
          ],
        ),
      );
    },
  );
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: t.textTheme.headlineMedium?.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
            Text(label, style: t.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
