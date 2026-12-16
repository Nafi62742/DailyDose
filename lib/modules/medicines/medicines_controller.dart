import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/medicine_model.dart';
import '../shell/session_controller.dart';

class MedicinesController extends GetxController {
  final s = Get.find<SessionController>();

  List<MedicineModel> get active => s.medicines.where((m) => m.active).toList();
  List<MedicineModel> get stopped => s.medicines.where((m) => !m.active).toList();

  MedicineModel? byId(String id) => s.medicines.firstWhereOrNull((m) => m.id == id);

  Future<void> setActive(MedicineModel m, bool active) =>
      s.medicineRepo.setActive(s.familyId, m.id, active);

  /// Asks first; returns true if the medicine was deleted.
  Future<bool> confirmDelete(MedicineModel m) async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: Text('med_delete_title'.trParams({'name': m.name})),
      content: Text('med_delete_body'.tr),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text('delete'.tr)),
      ],
    ));
    if (ok != true) return false;
    await s.medicineRepo.delete(s.familyId, m.id);
    return true;
  }
}
