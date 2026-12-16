import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/time_utils.dart';
import '../../data/models/medicine_model.dart';
import '../../widgets/feedback.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/page_app_bar.dart';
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
}
