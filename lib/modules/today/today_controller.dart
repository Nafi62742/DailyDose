import 'dart:async';

import 'package:get/get.dart';

import '../../core/utils/schedule_builder.dart';
import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../shell/session_controller.dart';

class TodayController extends GetxController {
  final s = Get.find<SessionController>();

  final logs = <LogModel>[].obs;
  final slots = <ScheduleSlot>[].obs;
  String _boundKey = '';
  StreamSubscription<List<LogModel>>? _sub;
  Timer? _tick;

  @override
  void onInit() {
    super.onInit();
    _bindDay();
    everAll([s.medicines, s.meals, logs, s.family], (_) => _rebuild());
    // Re-evaluate due/late states every minute, and roll over at midnight.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _rebuild());
  }

  void _bindDay() {
    _boundKey = s.todayKey;
    _sub?.cancel();
    _sub = s.logRepo.watchDay(s.familyId, _boundKey).listen(logs.assignAll);
  }

  void _rebuild() {
    // The family doc carries the patient's timezone; once it arrives (or at
    // midnight) the day key may change.
    if (s.todayKey != _boundKey) {
      _bindDay();
      return;
    }
    final now = s.now;
    slots.assignAll(
      buildSchedule(
        medicines: s.medicines,
        meals: s.meals,
        logs: logs,
        nowMinutes: now.hour * 60 + now.minute,
        graceMinutes: s.family.value?.graceMinutes ?? 30,
        day: _boundKey,
      ),
    );
  }

  List<(DaySection, List<ScheduleSlot>)> get sections => groupBySection(slots);

  int get doneCount => slots.where((x) => x.isDone).length;
  int get attentionCount => slots.where((x) => x.needsAttention).length;

  /// The medicine behind [slot] if its pills are counted.
  MedicineModel? _counted(ScheduleSlot slot) =>
      slot.type == LogType.medicine ? s.medicines.firstWhereOrNull((m) => m.id == slot.refId && m.tracksStock) : null;

  Future<void> mark(ScheduleSlot slot, LogStatus status) => s.logRepo.mark(
    fid: s.familyId,
    dateKey: _boundKey,
    type: slot.type,
    refId: slot.refId,
    refName: slot.title,
    detail: slot.detail,
    slotMinutes: slot.minutes,
    status: status,
    byUid: s.uid,
    byName: s.myName.value,
    stockChange: _counted(slot)?.stockChange(slot.log?.status, status) ?? 0,
  );

  Future<void> undo(ScheduleSlot slot) async {
    final log = slot.log;
    if (log == null) return;
    await s.logRepo.clear(
      s.familyId,
      log.id,
      stockChange: _counted(slot)?.stockChange(log.status, null) ?? 0,
      medicineId: slot.refId,
    );
  }

  /// Current medicines whose pills are about to run out.
  List<MedicineModel> get lowStock => s.medicines.where((m) => m.isCurrent(s.todayKey) && m.isLow).toList();

  @override
  void onClose() {
    _sub?.cancel();
    _tick?.cancel();
    super.onClose();
  }
}
