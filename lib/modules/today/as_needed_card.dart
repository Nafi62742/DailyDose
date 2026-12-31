import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../core/utils/as_needed.dart';
import '../../core/utils/l10n.dart';
import '../../widgets/avatars.dart';
import '../../widgets/feedback.dart';
import '../../widgets/info_card.dart';
import 'today_controller.dart';

/// Records a dose, asking first when the minimum gap hasn't passed. It can
/// still be recorded then: the list must show what was really taken. Returns
/// whether it was.
Future<bool> takeAsNeeded(TodayController today, AsNeededState item) async {
  final m = item.medicine;
  if (item.waitUntil case final until?) {
    final ok = await confirmDialog(
      title: 'need_early_title'.trParams({'name': m.name}),
      body: 'need_early_body'.trParams({
        'last': today.familyTime(item.lastAt!),
        'gap': m.gapLabel!,
        'next': today.familyTime(until),
      }),
      confirmLabel: 'need_early_yes'.tr,
    );
    if (!ok) return false;
  }
  today.takeNow(m);
  return true;
}

/// One "as needed" medicine on Today: when it was last taken, whether to wait,
/// and a button to record a dose now.
class AsNeededCard extends StatelessWidget {
  final AsNeededState item;
  const AsNeededCard(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final today = Get.find<TodayController>();
    final m = item.medicine, last = item.last, wait = item.waitUntil;
    final late = AppColors.of(context).late, taken = AppColors.of(context).taken;
    return InfoCard(
      leading: IconAvatar.medicine(context),
      title: m.name,
      subtitles: [
        m.subtitle,
        last == null ? 'need_none_lately'.tr : 'need_last'.trParams({'time': today.familyTime(item.lastAt!)}),
        if (item.takenToday > 0) L10n.tr('need_today', {'n': item.takenToday}),
      ],
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                wait == null ? Icons.check_circle_outline_rounded : Icons.hourglass_top_rounded,
                size: 20,
                color: wait == null ? taken : late,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  wait != null
                      ? 'need_wait'.trParams({'time': today.familyTime(wait)})
                      : m.gapLabel == null
                      ? 'need_no_gap'.tr
                      : 'need_ok'.trParams({'gap': m.gapLabel!}),
                  style: t.textTheme.bodyMedium?.copyWith(
                    color: wait == null ? null : late,
                    fontWeight: wait == null ? null : FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (wait == null)
            FilledButton(onPressed: () => takeAsNeeded(today, item), child: Text('need_take'.tr))
          else
            OutlinedButton(onPressed: () => takeAsNeeded(today, item), child: Text('need_take'.tr)),
          if (last != null && last.asNeeded && last.dateKey == today.s.todayKey)
            TextButton(onPressed: () => today.undoAsNeeded(last), child: Text('need_undo'.tr)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    );
  }
}
