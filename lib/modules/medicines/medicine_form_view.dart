import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/app_scale.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/medicine_model.dart';
import '../../widgets/feedback.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/page_app_bar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/wrap_text.dart';
import 'medicine_form_controller.dart';

class MedicineFormView extends GetView<MedicineFormController> {
  const MedicineFormView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: pageAppBar(context, controller.isEdit ? 'med_form_edit'.tr : 'med_form_add'.tr),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LabeledField(
            label: 'med_name'.tr,
            controller: controller.nameCtrl,
            hint: 'med_name_hint'.tr,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          LabeledField(label: 'med_dose'.tr, controller: controller.dosageCtrl, hint: 'med_dose_hint'.tr),
          const SizedBox(height: 24),
          Text('med_when'.tr, style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (needed, label) in [(false, 'med_every_day'), (true, 'med_as_needed')])
                  ChoiceChip(
                    label: WrapText(label.tr),
                    selected: controller.asNeeded.value == needed,
                    onSelected: (_) => controller.asNeeded.value = needed,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Obx(() => controller.asNeeded.value ? _gap(context) : _times(context)),
          const SizedBox(height: 24),
          Text('med_food'.tr, style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in FoodTiming.values)
                  ChoiceChip(
                    label: WrapText(f.label),
                    selected: controller.foodTiming.value == f,
                    onSelected: (_) => controller.foodTiming.value = f,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('med_course'.tr, style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Obx(() {
            final days = controller.courseDays;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: WrapText('med_course_ongoing'.tr),
                  selected: days == null,
                  onSelected: (_) => controller.setCourseLength(null),
                ),
                for (final n in MedicineFormController.courseLengths)
                  ChoiceChip(
                    label: WrapText(L10n.tr('med_course_days', {'n': n})),
                    selected: days == n,
                    onSelected: (_) => controller.setCourseLength(n),
                  ),
              ],
            );
          }),
          const SizedBox(height: 12),
          Obx(
            () => TileGroup(
              children: [
                ListTile(
                  leading: AppScale.lead(context, const TileIcon(Icons.play_arrow_rounded)),
                  title: Text('med_starts'.tr),
                  subtitle: Text(
                    controller.startDate.value == null ? 'today'.tr : TimeUtils.shortDate(controller.startDate.value!),
                  ),
                  trailing: const Icon(Icons.edit_calendar_rounded),
                  onTap: () => controller.pickStart(context),
                ),
                ListTile(
                  leading: AppScale.lead(context, const TileIcon(Icons.flag_rounded)),
                  title: Text('med_ends'.tr),
                  subtitle: Text(
                    controller.endDate.value == null
                        ? 'med_course_ongoing'.tr
                        : TimeUtils.shortDate(controller.endDate.value!),
                  ),
                  trailing: const Icon(Icons.edit_calendar_rounded),
                  onTap: () => controller.pickEnd(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('med_stock'.tr, style: t.textTheme.titleMedium),
          const SizedBox(height: 4),
          InfoNote('med_stock_note'.tr),
          const SizedBox(height: 12),
          LabeledField(
            label: 'med_stock_left'.tr,
            controller: controller.stockCtrl,
            hint: 'med_stock_left_hint'.tr,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'med_per_dose'.tr,
            controller: controller.perDoseCtrl,
            hint: 'med_per_dose_hint'.tr,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 24),
          LabeledField(
            label: 'med_prescribed_label'.tr,
            controller: controller.prescribedByCtrl,
            hint: 'med_prescribed_hint'.tr,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          LabeledField(label: 'med_notes'.tr, controller: controller.notesCtrl, hint: 'med_notes_hint'.tr, maxLines: 3),
          Obx(() => FormError(controller.error.value)),
          const SizedBox(height: 24),
          Obx(
            () => FilledButton(
              onPressed: controller.saving.value ? null : controller.save,
              child: Text(controller.isEdit ? 'med_save_changes'.tr : 'med_form_add'.tr),
            ),
          ),
        ],
      ),
    );
  }

  /// Quick presets and the daily times.
  Widget _times(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in MedicineFormController.presets.entries)
            ActionChip(label: WrapText(e.key.tr), onPressed: () => controller.applyPreset(e.value)),
        ],
      ),
      const SizedBox(height: 12),
      Obx(
        () => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in controller.times)
              InputChip(
                avatar: const Icon(Icons.schedule),
                label: WrapText(TimeUtils.format(m)),
                onPressed: () => controller.editTime(context, m),
                onDeleted: () => controller.removeTime(m),
              ),
            ActionChip(
              avatar: const Icon(Icons.add),
              label: WrapText('med_add_time'.tr),
              onPressed: () => controller.addTime(context),
            ),
          ],
        ),
      ),
    ],
  );

  /// The least time between two doses of an "as needed" medicine.
  Widget _gap(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      InfoNote('med_gap_note'.tr),
      const SizedBox(height: 16),
      Text('med_gap'.tr, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Obx(
        () => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in [...MedicineFormController.gapChoices, 0])
              ChoiceChip(
                label: WrapText(h == 0 ? 'need_no_gap'.tr : L10n.tr('need_hours', {'n': h})),
                selected: controller.gapHours.value == h,
                onSelected: (_) => controller.gapHours.value = h,
              ),
          ],
        ),
      ),
    ],
  );
}
