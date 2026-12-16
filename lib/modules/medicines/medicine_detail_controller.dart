import 'package:get/get.dart';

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
    final list = history.logs
        .where((l) => l.type == LogType.medicine && l.refId == id)
        .toList()
      ..sort((a, b) {
        final c = b.dateKey.compareTo(a.dateKey);
        return c != 0 ? c : b.slotMinutes.compareTo(a.slotMinutes);
      });
    return list;
  }

  List<LogModel> get todayLogs =>
      logs.where((l) => l.dateKey == medicines.s.todayKey).toList();

  double? get adherence {
    final l = logs;
    if (l.isEmpty) return null;
    return l.where((x) => x.status == LogStatus.taken).length / l.length;
  }

  Future<void> toggleActive() async {
    final m = medicine;
    if (m != null) await medicines.setActive(m, !m.active);
  }

  Future<void> delete() async {
    final m = medicine;
    if (m != null && await medicines.confirmDelete(m)) Get.back();
  }
}
