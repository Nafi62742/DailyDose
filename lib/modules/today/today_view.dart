import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/medicine_model.dart';
import '../../widgets/info_card.dart';
import '../shell/main_shell_controller.dart';
import '../../core/utils/app_scale.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../widgets/section_header.dart';
import '../../widgets/slot_tile.dart';
import 'as_needed_card.dart';
import 'today_controller.dart';
import 'voice_sheet.dart';
import '../../widgets/feedback.dart';

class TodayView extends GetView<TodayController> {
  const TodayView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = controller.s;
    return Scaffold(
      // For the patient, who may find speaking easier than reading and tapping.
      floatingActionButton: Obx(
        () => s.isPatient && (controller.slots.isNotEmpty || controller.asNeeded.isNotEmpty)
            ? FloatingActionButton.extended(
                // The Medicines tab has a button too, on the same page.
                heroTag: 'voice',
                onPressed: VoiceSheet.open,
                icon: const Icon(Icons.mic_rounded),
                label: Text('voice_button'.tr),
              )
            : const SizedBox.shrink(),
      ),
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final slots = controller.slots;
          final loading = !s.medicinesLoaded.value || !s.mealsLoaded.value;
          final greeting = s.isPatient
              ? 'today_hi'.trParams({'name': s.myName.value})
              : 'today_patient_day'.trParams({'name': s.patientName});

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        TimeUtils.longDate(s.now),
                        style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(greeting, style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _ProgressCard(
                    done: controller.doneCount,
                    total: slots.length,
                    attention: controller.attentionCount,
                  ),
                ),
              ),
              if (controller.lowStock.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _LowStockCard(medicines: controller.lowStock),
                  ),
                ),
              if (!loading && controller.lastNight.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader(
                      'sec_last_night'.tr,
                      icon: Icons.nights_stay_rounded,
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: controller.lastNight.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final slot = controller.lastNight[i], day = controller.yesterdayKey;
                      return SlotTile(
                        slot: slot,
                        onTaken: (status) => controller.mark(slot, status, day: day),
                        onUndo: () => controller.undo(slot, day: day),
                      );
                    },
                  ),
                ),
              ],
              if (loading)
                const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              else if (slots.isEmpty && controller.asNeeded.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.medication_outlined,
                    message: 'today_nothing'.tr,
                    action: FilledButton.icon(
                      onPressed: () => Get.toNamed(AppRoutes.medicineForm),
                      icon: const Icon(Icons.add),
                      label: Text('today_add_medicine'.tr),
                    ),
                  ),
                )
              else ...[
                for (final (section, items) in controller.sections) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SectionHeader(
                        section.key.tr,
                        icon: sectionIcons[section],
                        trailing: '${L10n.n(items.where((x) => x.isDone).length)}/${L10n.n(items.length)}',
                        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => SlotTile(
                        slot: items[i],
                        onTaken: (status) => controller.mark(items[i], status),
                        onUndo: () => controller.undo(items[i]),
                      ),
                    ),
                  ),
                ],
                if (controller.asNeeded.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SectionHeader(
                        'need_title'.tr,
                        icon: Icons.healing_rounded,
                        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: controller.asNeeded.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => AsNeededCard(controller.asNeeded[i]),
                    ),
                  ),
                ],
              ],
              // Room to scroll the last item clear of the Speak button.
              SliverToBoxAdapter(child: SizedBox(height: s.isPatient ? AppScale.size(context, 88) : 24)),
            ],
          );
        }),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final int done;
  final int total;
  final int attention;
  const _ProgressCard({required this.done, required this.total, required this.attention});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final pct = total == 0 ? 0.0 : done / total;
    final c = AppColors.of(context);
    final on = c.onHero;
    return Card(
      color: c.hero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: AppScale.size(context, 64),
              height: AppScale.size(context, 64),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: pct,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: on,
                    backgroundColor: on.withValues(alpha: 0.2),
                  ),
                  Padding(
                    // FittedBox keeps "100%" inside the ring at any text size.
                    padding: const EdgeInsets.all(12),
                    child: FittedBox(
                      child: Text(
                        '${L10n.n((pct * 100).round())}%',
                        style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: on),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    L10n.tr('today_done_of', {'done': done, 'total': total}),
                    style: t.textTheme.titleLarge?.copyWith(color: on, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    attention > 0
                        ? L10n.tr('today_attention', {'n': attention})
                        : total > 0 && done == total
                        ? 'today_all_done'.tr
                        : 'today_on_track'.tr,
                    style: t.textTheme.bodyMedium?.copyWith(color: on),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Running low: Metformin, 4 left". Taps through to buy more / refill.
class _LowStockCard extends StatelessWidget {
  final List<MedicineModel> medicines;
  const _LowStockCard({required this.medicines});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return InfoCard(
      color: AppColors.of(context).missed.withValues(alpha: 0.08),
      leading: Icon(Icons.inventory_2_outlined, color: AppColors.of(context).missed, size: 28),
      title: 'stock_low_today'.tr,
      titleStyle: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.of(context).missed),
      subtitles: [for (final m in medicines) '${m.name}: ${m.stockLabel ?? ''}'],
      onTap: () => medicines.length == 1
          ? Get.toNamed(AppRoutes.medicineDetail, arguments: medicines.single.id)
          : Get.find<MainShellController>().changeTab(1),
    );
  }
}
