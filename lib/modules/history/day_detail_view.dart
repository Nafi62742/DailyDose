import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/l10n.dart';
import '../../core/utils/schedule_builder.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/log_model.dart';
import '../../widgets/feedback.dart';
import '../../widgets/page_app_bar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/slot_tile.dart';
import '../today/today_controller.dart';
import 'history_controller.dart';

/// One past day (`Get.arguments` is its dateKey), split into Medicines and
/// Meals. Reuses the History tab's controller.
class DayDetailView extends GetView<HistoryController> {
  const DayDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final key = Get.arguments as String;
    final today = Get.find<TodayController>();
    return Scaffold(
      appBar: pageAppBar(context, TimeUtils.friendlyDay(key, controller.s.now)),
      body: Obx(() {
        final day = controller.day(key);
        if (day == null) return EmptyState(message: 'hist_nothing'.tr);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            for (final (type, title, icon) in [
              (LogType.medicine, 'day_medicines', Icons.medication_rounded),
              (LogType.meal, 'day_meals', Icons.restaurant_rounded),
            ])
              if (day.ofType(type).isNotEmpty) ...[
                SectionHeader(
                  title.tr,
                  icon: icon,
                  trailing:
                      '${L10n.n(day.ofType(type).where((x) => x.state == SlotState.taken).length)}'
                      '/${L10n.n(day.ofType(type).length)}',
                ),
                for (final slot in day.ofType(type))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    // Yesterday can still be put right, e.g. a dose taken but
                    // not marked.
                    child: key == today.yesterdayKey
                        ? SlotTile(
                            slot: slot,
                            onTaken: (status) => today.mark(slot, status, day: key),
                            onUndo: () => today.undo(slot, day: key),
                          )
                        : SlotTile(slot: slot),
                  ),
              ],
          ],
        );
      }),
    );
  }
}
