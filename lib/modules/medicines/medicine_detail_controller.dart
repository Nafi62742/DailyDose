import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/l10n.dart';

import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../history/history_controller.dart';
import 'medicines_controller.dart';

/// One medicine: `Get.arguments` is its id. Reads the live medicine list and
/// the History tab's last-14-days logs, so it needs no queries of its own.
class MedicineDetailController extends GetxController {
  final String id = Get.arguments as String;
  final medicines = Get.find<MedicinesController>();
  final history = Get.find<HistoryController>();

  MedicineModel? get medicine => medicines.byId(id);

  /// This medicine's entries, newest first.
  List<LogModel> get logs {
    final list = history.logs.where((l) => l.type == LogType.medicine && l.refId == id).toList()
      ..sort((a, b) {
        final c = b.dateKey.compareTo(a.dateKey);
        return c != 0 ? c : b.slotMinutes.compareTo(a.slotMinutes);
      });
    return list;
  }

  List<LogModel> get todayLogs => logs.where((l) => l.dateKey == medicines.s.todayKey).toList();

  double? get adherence {
    final l = logs.where((x) => !x.asNeeded).toList();
    if (l.isEmpty) return null;
    return l.where((x) => x.status == LogStatus.taken).length / l.length;
  }

  /// Asks how many pills were bought and adds them (or starts counting).
  Future<void> refill() async {
    final m = medicine;
    if (m == null) return;
    final ctrl = TextEditingController();
    final ok = await Get.dialog<bool>(
      AlertDialog(
        scrollable: true,
        title: Text(m.tracksStock ? 'stock_refill_title'.tr : 'stock_start_title'.tr),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(hintText: 'stock_refill_hint'.tr),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
          FilledButton(onPressed: () => Get.back(result: true), child: Text('save'.tr)),
        ],
      ),
    );
    final amount = L10n.parseNumber(ctrl.text);
    ctrl.dispose();
    if (ok != true || amount == null || amount <= 0) return;
    final s = medicines.s;
    // Not counted yet (or already run out): this is the new count.
    final set = !m.tracksStock || m.stock! < 0;
    await s.medicineRepo.refill(s.familyId, m.id, amount, set: set);
  }

  Future<void> toggleActive() async {
    final m = medicine;
    if (m != null) await medicines.setActive(m, !m.active);
  }

  Future<void> delete() async {
    final m = medicine;
    if (m == null || !await medicines.confirmDelete(m)) return;
    // Leave first: offline, the delete only finishes once back online.
    Get.back();
    await medicines.delete(m);
  }
}
