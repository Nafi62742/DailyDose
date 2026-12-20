import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_theme.dart';
import '../core/utils/schedule_builder.dart';
import '../data/models/log_model.dart';

/// Colour and label for a slot's state: the one mapping used by the Today
/// list, History and the medicine page.
extension SlotStateStyle on SlotState {
  (Color, String) style(BuildContext context, {bool meal = false}) => switch (this) {
    SlotState.taken => (AppColors.of(context).taken, (meal ? 'st_ate' : 'st_taken').tr),
    SlotState.skipped => (AppColors.of(context).skipped, 'st_skipped'.tr),
    SlotState.missed => (AppColors.of(context).missed, 'st_missed'.tr),
    SlotState.late => (AppColors.of(context).late, 'st_late'.tr),
    SlotState.due => (Theme.of(context).colorScheme.primary, 'st_due'.tr),
    SlotState.upcoming => (Theme.of(context).colorScheme.outline, 'st_later'.tr),
  };
}

extension LogStatusStyle on LogStatus {
  Color color(BuildContext context) => switch (this) {
    LogStatus.taken => AppColors.of(context).taken,
    LogStatus.skipped => AppColors.of(context).skipped,
    LogStatus.missed => AppColors.of(context).missed,
  };

  String label({bool meal = false}) => switch (this) {
    LogStatus.taken => (meal ? 'st_ate' : 'st_taken').tr,
    LogStatus.skipped => 'st_skipped'.tr,
    LogStatus.missed => 'st_missed'.tr,
  };
}

/// Small tinted pill with a status word ("Taken", "Late", …).
class StatusChip extends StatelessWidget {
  final Color color;
  final String label;
  const StatusChip({super.key, required this.color, required this.label});

  /// For a dose that may not have a log yet: shows "—" in grey.
  factory StatusChip.forLog(BuildContext context, LogStatus? status, {Key? key}) => status == null
      ? StatusChip(key: key, color: Theme.of(context).colorScheme.outline, label: '—')
      : StatusChip(key: key, color: status.color(context), label: status.label());

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
    ),
  );
}
