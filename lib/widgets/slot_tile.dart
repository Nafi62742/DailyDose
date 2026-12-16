import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_theme.dart';
import '../core/utils/app_scale.dart';
import '../core/utils/schedule_builder.dart';
import '../core/utils/time_utils.dart';
import '../data/models/log_model.dart';

/// One medicine dose or meal. With [onTaken] it shows big "Taken / Skip"
/// buttons (Today tab); without, it's a read-only row (History tab).
class SlotTile extends StatelessWidget {
  final ScheduleSlot slot;
  final void Function(LogStatus status)? onTaken;
  final VoidCallback? onUndo;

  const SlotTile({super.key, required this.slot, this.onTaken, this.onUndo});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final isMeal = slot.type == LogType.meal;
    final (color, label) = _status(context);
    final log = slot.log;
    final who = log?.byName;
    final when = log?.at != null ? TimeUtils.clock(log!.at!.toLocal()) : null;
    final actionable = onTaken != null;
    // Lines under the title start where the title does: avatar + gap.
    final indent = AppScale.size(context, 22) * 2 + 14;

    return Card(
      color: slot.needsAttention
          ? StatusColors.missed.withValues(alpha: 0.08)
          : t.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: AppScale.size(context, 22),
              backgroundColor: isMeal ? t.colorScheme.tertiaryContainer : t.colorScheme.secondaryContainer,
              child: Icon(
                isMeal ? Icons.restaurant_rounded : Icons.medication_rounded,
                color: isMeal ? t.colorScheme.onTertiaryContainer : t.colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(slot.title,
                    style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                Text(
                  [TimeUtils.format(slot.minutes), if (slot.detail != null) slot.detail!].join(' · '),
                  style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ]),
            ),
            _Chip(color: color, label: label),
          ]),
          if (slot.isDone && (who != null || when != null))
            Padding(
              padding: EdgeInsets.only(left: indent, top: 6),
              child: Row(children: [
                Expanded(
                  child: Text(
                    [
                      if (who != null) 'slot_by'.trParams({'name': who}),
                      if (when != null) 'slot_at'.trParams({'time': when}),
                    ].join(' · '),
                    style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ),
                if (actionable && onUndo != null)
                  TextButton(onPressed: onUndo, child: Text('undo'.tr)),
              ]),
            ),
          if (actionable && !slot.isDone)
            Padding(
              padding: EdgeInsets.only(left: indent, top: 10),
              child: LayoutBuilder(builder: (context, box) {
                final taken = FilledButton.icon(
                  onPressed: () => onTaken!(LogStatus.taken),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(isMeal ? 'btn_ate'.tr : 'btn_taken'.tr),
                );
                final skip = OutlinedButton(
                  onPressed: () => onTaken!(LogStatus.skipped),
                  child: Text('btn_skip'.tr),
                );
                // Side by side while they fit; with big text (or a narrow
                // phone) stack them full-width so neither label is cut off.
                final roomy = box.maxWidth / AppScale.of(context) >= 215;
                return roomy
                    ? Row(children: [Expanded(child: taken), const SizedBox(width: 8), skip])
                    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        taken,
                        const SizedBox(height: 8),
                        skip,
                      ]);
              }),
            ),
        ]),
      ),
    );
  }

  (Color, String) _status(BuildContext context) => switch (slot.state) {
        SlotState.taken => (StatusColors.taken, (slot.type == LogType.meal ? 'st_ate' : 'st_taken').tr),
        SlotState.skipped => (StatusColors.skipped, 'st_skipped'.tr),
        SlotState.missed => (StatusColors.missed, 'st_missed'.tr),
        SlotState.late => (StatusColors.late, 'st_late'.tr),
        SlotState.due => (Theme.of(context).colorScheme.primary, 'st_due'.tr),
        SlotState.upcoming => (Theme.of(context).colorScheme.outline, 'st_later'.tr),
      };
}

class _Chip extends StatelessWidget {
  final Color color;
  final String label;
  const _Chip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w600)),
      );
}
