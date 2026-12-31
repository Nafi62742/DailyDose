import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/l10n.dart';
import '../../core/utils/net_error.dart';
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

  /// Optional pill count: how many are left now, and how many one dose uses.
  final stockCtrl = TextEditingController();
  final perDoseCtrl = TextEditingController();

  /// The count as first shown, to tell whether the person changed it.
  String _shownStock = '';
  final times = <int>[].obs;
  final foodTiming = FoodTiming.any.obs;

  /// Taken only when needed, instead of at [times].
  final asNeeded = false.obs;

  /// Hours between two doses: null until chosen, 0 for no minimum. Never
  /// guessed: a wrong gap could do harm.
  final gapHours = RxnInt();
  static const gapChoices = [2, 3, 4, 6, 8, 12, 24];

  /// Course dates (`yyyy-MM-dd`); null start = from today, null end = no end.
  final startDate = RxnString();
  final endDate = RxnString();

  /// Quick course lengths, in days ("For 7 days" ends 6 days after the start).
  static const courseLengths = [5, 7, 10, 14];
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
      asNeeded.value = m.asNeeded;
      if (m.asNeeded) gapHours.value = (m.minGapMinutes ?? 0) ~/ 60;
      startDate.value = m.startDate;
      endDate.value = m.endDate;
      if (m.stock != null) stockCtrl.text = MedicineModel.count(m.stock! < 0 ? 0 : m.stock!);
      _shownStock = stockCtrl.text;
      if (m.perDose != 1) perDoseCtrl.text = MedicineModel.count(m.perDose);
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

  String get _today => s.todayKey;

  /// The course's first day: the chosen start, else today.
  String get effectiveStart => startDate.value ?? _today;

  /// Days in the course (start and end included), or null with no end date.
  int? get courseDays {
    final end = endDate.value;
    if (end == null) return null;
    return TimeUtils.parseDateKey(end).difference(TimeUtils.parseDateKey(effectiveStart)).inDays + 1;
  }

  void setCourseLength(int? days) {
    endDate.value = days == null
        ? null
        : TimeUtils.dateKey(TimeUtils.parseDateKey(effectiveStart).add(Duration(days: days - 1)));
  }

  Future<String?> _pickDay(BuildContext context, String initial, {String? first}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: TimeUtils.parseDateKey(initial),
      firstDate: TimeUtils.parseDateKey(first ?? '2020-01-01'),
      lastDate: DateTime(2100),
    );
    return picked == null ? null : TimeUtils.dateKey(picked);
  }

  Future<void> pickStart(BuildContext context) async {
    final length = courseDays;
    final picked = await _pickDay(context, effectiveStart);
    if (picked == null) return;
    startDate.value = picked == _today ? null : picked;
    // Keep the same course length when the start moves.
    if (length != null) setCourseLength(length);
  }

  Future<void> pickEnd(BuildContext context) async {
    final picked = await _pickDay(context, endDate.value ?? effectiveStart, first: effectiveStart);
    if (picked != null) endDate.value = picked;
  }

  Future<void> save() async {
    error.value = null;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      error.value = 'err_med_name'.tr;
      return;
    }
    if (asNeeded.value && gapHours.value == null) {
      error.value = 'err_med_gap'.tr;
      return;
    }
    if (!asNeeded.value && times.isEmpty) {
      error.value = 'err_med_times'.tr;
      return;
    }
    if (endDate.value != null && endDate.value!.compareTo(effectiveStart) < 0) {
      error.value = 'err_med_dates'.tr;
      return;
    }
    final stock = stockCtrl.text.trim().isEmpty ? null : L10n.parseNumber(stockCtrl.text);
    final perDose = perDoseCtrl.text.trim().isEmpty ? 1.0 : L10n.parseNumber(perDoseCtrl.text);
    if ((stockCtrl.text.trim().isNotEmpty && (stock == null || stock < 0)) || perDose == null || perDose <= 0) {
      error.value = 'err_med_stock'.tr;
      return;
    }
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final m = MedicineModel(
      id: editing?.id ?? '',
      name: name,
      dosage: dosageCtrl.text.trim(),
      times: asNeeded.value ? const [] : [...times],
      timesSince: asNeeded.value
          ? const {}
          : MedicineModel.timesSinceFor(editing, times, now: DateTime.now(), today: _today),
      asNeeded: asNeeded.value,
      minGapMinutes: asNeeded.value && gapHours.value! > 0 ? gapHours.value! * 60 : null,
      foodTiming: foodTiming.value,
      prescribedBy: opt(prescribedByCtrl),
      notes: opt(notesCtrl),
      active: editing?.active ?? true,
      startDate: startDate.value,
      endDate: endDate.value,
      stock: stock,
      perDose: perDose,
    );
    saving.value = true;
    try {
      await savedOrQueued(
        isEdit
            ? s.medicineRepo.update(s.familyId, m, stockChanged: stockCtrl.text.trim() != _shownStock)
            : s.medicineRepo.create(s.familyId, m, addedBy: s.myName.value),
      );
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
    stockCtrl.dispose();
    perDoseCtrl.dispose();
    super.onClose();
  }
}
