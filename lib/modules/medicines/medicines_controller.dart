import 'package:get/get.dart';

import '../../data/models/medicine_model.dart';
import '../../widgets/feedback.dart';
import '../shell/session_controller.dart';

class MedicinesController extends GetxController {
  final s = Get.find<SessionController>();

  /// Stopped by hand, or a course whose end date has passed.
  List<MedicineModel> get active => s.medicines.where((m) => m.isCurrent(s.todayKey)).toList();
  List<MedicineModel> get stopped => s.medicines.where((m) => !m.isCurrent(s.todayKey)).toList();

  MedicineModel? byId(String id) => s.medicines.firstWhereOrNull((m) => m.id == id);

  Future<void> setActive(MedicineModel m, bool active) => s.medicineRepo.setActive(s.familyId, m.id, active);

  /// Asks first; returns true if the medicine was deleted.
  Future<bool> confirmDelete(MedicineModel m) async {
    final ok = await confirmDialog(
      title: 'med_delete_title'.trParams({'name': m.name}),
      body: 'med_delete_body'.tr,
      confirmLabel: 'delete'.tr,
    );
    if (!ok) return false;
    await s.medicineRepo.delete(s.familyId, m.id);
    return true;
  }
}
