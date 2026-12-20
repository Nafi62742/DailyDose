import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_theme.dart';
import '../core/utils/app_scale.dart';
import '../core/utils/schedule_builder.dart';
import '../core/utils/time_utils.dart';
import '../data/models/log_model.dart';
import 'avatars.dart';
import 'dose_actions.dart';
import 'status_chip.dart';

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
    final (color, label) = slot.state.style(context, meal: isMeal);
    final chip = StatusChip(color: color, label: label);
    final log = slot.log;
    final who = log?.byName;
    final when = log?.at != null ? TimeUtils.clock(log!.at!.toLocal()) : null;
    final actionable = onTaken != null;
    // Lines under the title start where the title does: avatar + gap.
    // Big text: the avatar goes above the title instead, and nothing indents.
    final stacked = AppScale.stackRows(context);
    final indent = stacked ? 0.0 : IconAvatar.scaledRadius(context) * 2 + 14;
    // With big text the status chip moves under the title, so the title
    // keeps the full width instead of being squeezed beside it.
    final chipBelow = AppScale.of(context) > 1.3;

    return Card(
      color: slot.needsAttention
          ? AppColors.of(context).missed.withValues(alpha: 0.08)
          : t.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!stacked) ...[IconAvatar.forType(context, slot.type), const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (stacked) ...[IconAvatar.forType(context, slot.type), const SizedBox(height: 8)],
                      Text(slot.title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      Text(
                        [TimeUtils.format(slot.minutes), if (slot.detail != null) slot.detail!].join(' · '),
                        style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                      if (chipBelow) ...[const SizedBox(height: 6), chip],
                    ],
                  ),
                ),
                if (!chipBelow) ...[const SizedBox(width: 8), chip],
              ],
            ),
            if (slot.isDone && (who != null || when != null))
              Padding(
                padding: EdgeInsets.only(left: indent, top: 6),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      [
                        if (who != null) 'slot_by'.trParams({'name': who}),
                        if (when != null) 'slot_at'.trParams({'time': when}),
                      ].join(' · '),
                      style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                    ),
                    if (actionable && onUndo != null) TextButton(onPressed: onUndo, child: Text('undo'.tr)),
                  ],
                ),
              ),
            if (actionable && !slot.isDone)
              Padding(
                padding: EdgeInsets.only(left: indent, top: 10),
                child: DoseActions(
                  meal: isMeal,
                  onTaken: () => onTaken!(LogStatus.taken),
                  onSkip: () => onTaken!(LogStatus.skipped),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
