import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/time_utils.dart';
import '../../data/models/medicine_model.dart';
import 'medicine_form_controller.dart';

class MedicineFormView extends GetView<MedicineFormController> {
  const MedicineFormView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(controller.isEdit ? 'med_form_edit'.tr : 'med_form_add'.tr)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: controller.nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'med_name'.tr, hintText: 'med_name_hint'.tr),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller.dosageCtrl,
            decoration: InputDecoration(labelText: 'med_dose'.tr, hintText: 'med_dose_hint'.tr),
          ),
          const SizedBox(height: 24),
          Text('med_when'.tr, style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in MedicineFormController.presets.entries)
              ActionChip(label: Text(e.key.tr), onPressed: () => controller.applyPreset(e.value)),
          ]),
          const SizedBox(height: 12),
          Obx(() => Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in controller.times)
                  InputChip(
                    avatar: const Icon(Icons.schedule, size: 18),
                    label: Text(TimeUtils.format(m)),
                    onPressed: () => controller.editTime(context, m),
                    onDeleted: () => controller.removeTime(m),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: Text('med_add_time'.tr),
                  onPressed: () => controller.addTime(context),
                ),
              ])),
          const SizedBox(height: 24),
          Text('med_food'.tr, style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          Obx(() => Wrap(spacing: 8, runSpacing: 8, children: [
                for (final f in FoodTiming.values)
                  ChoiceChip(
                    label: Text(f.label),
                    selected: controller.foodTiming.value == f,
                    onSelected: (_) => controller.foodTiming.value = f,
                  ),
              ])),
          const SizedBox(height: 24),
          TextField(
            controller: controller.prescribedByCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'med_prescribed_label'.tr, hintText: 'med_prescribed_hint'.tr),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller.notesCtrl,
            maxLines: 3,
            decoration: InputDecoration(labelText: 'med_notes'.tr, hintText: 'med_notes_hint'.tr),
          ),
          Obx(() => controller.error.value == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(controller.error.value!, style: TextStyle(color: t.colorScheme.error)),
                )),
          const SizedBox(height: 24),
          Obx(() => FilledButton(
                onPressed: controller.saving.value ? null : controller.save,
                child: Text(controller.isEdit ? 'med_save_changes'.tr : 'med_form_add'.tr),
              )),
        ],
      ),
    );
  }
}
