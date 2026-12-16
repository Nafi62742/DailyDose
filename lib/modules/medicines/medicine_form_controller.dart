import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/time_utils.dart';
import '../../data/models/medicine_model.dart';
import '../shell/session_controller.dart';

/// Shared by add and edit: `Get.arguments` is the medicine when editing.
class MedicineFormController extends GetxController {
  final s = Get.find<SessionController>();
  final MedicineModel? editing = Get.arguments as MedicineModel?;

  final nameCtrl = TextEditingController();
  final dosageCtrl = TextEditingController();
  final prescribedByCtrl = TextEditingController();
  final notesCtrl = TextEditingController();
  final times = <int>[].obs;
  final foodTiming = FoodTiming.any.obs;
  final saving = false.obs;
  final error = RxnString();

  bool get isEdit => editing != null;

  /// Quick presets for the common "1-0-1"-style prescriptions.
  /// Keys are translation keys.
  static const presets = <String, List<int>>{
    'preset_once': [8 * 60],
    'preset_twice': [8 * 60, 20 * 60],
    'preset_thrice': [8 * 60, 14 * 60, 20 * 60],
    'preset_night': [22 * 60],
  };

  @override
  void onInit() {
    super.onInit();
    final m = editing;
    if (m != null) {
      nameCtrl.text = m.name;
      dosageCtrl.text = m.dosage;
      prescribedByCtrl.text = m.prescribedBy ?? '';
      notesCtrl.text = m.notes ?? '';
      times.assignAll(m.times);
      foodTiming.value = m.foodTiming;
    } else {
      times.assignAll([8 * 60]);
    }
  }

  void applyPreset(List<int> preset) => times.assignAll(preset);

  Future<void> addTime(BuildContext context) async {
    final picked = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (picked == null) return;
    final m = TimeUtils.toMinutes(picked);
    if (!times.contains(m)) times.add(m);
    times.sort();
  }

  Future<void> editTime(BuildContext context, int old) async {
    final picked = await showTimePicker(context: context, initialTime: TimeUtils.fromMinutes(old));
    if (picked == null) return;
    times.remove(old);
    final m = TimeUtils.toMinutes(picked);
    if (!times.contains(m)) times.add(m);
    times.sort();
  }

  void removeTime(int m) => times.remove(m);

  Future<void> save() async {
    error.value = null;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      error.value = 'err_med_name'.tr;
      return;
    }
    if (times.isEmpty) {
      error.value = 'err_med_times'.tr;
      return;
    }
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final m = MedicineModel(
      id: editing?.id ?? '',
      name: name,
      dosage: dosageCtrl.text.trim(),
      times: [...times],
      foodTiming: foodTiming.value,
      prescribedBy: opt(prescribedByCtrl),
      notes: opt(notesCtrl),
      active: editing?.active ?? true,
    );
    saving.value = true;
    try {
      if (isEdit) {
        await s.medicineRepo.update(s.familyId, m);
      } else {
        await s.medicineRepo.create(s.familyId, m, addedBy: s.myName.value);
      }
      Get.back();
    } catch (e) {
      error.value = 'err_save'.trParams({'error': '$e'});
    } finally {
      saving.value = false;
    }
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    dosageCtrl.dispose();
    prescribedByCtrl.dispose();
    notesCtrl.dispose();
    super.onClose();
  }
}
