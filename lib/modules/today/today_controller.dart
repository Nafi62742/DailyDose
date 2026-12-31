import 'dart:async';

import 'package:get/get.dart';

import '../../core/alerts/alert_runner.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/schedule_builder.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../shell/session_controller.dart';

class TodayController extends GetxController {
  final s = Get.find<SessionController>();

  final logs = <LogModel>[].obs;
  final slots = <ScheduleSlot>[].obs;

  /// Just after midnight: yesterday evening's doses that can still be marked.
  final lastNight = <ScheduleSlot>[].obs;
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
    // Yesterday's too, for [lastNight].
    _sub = s.logRepo.watchSince(s.familyId, yesterdayKey).listen(logs.assignAll, onError: (_) {});
  }

  String get yesterdayKey => TimeUtils.dateKey(TimeUtils.dayBefore(s.now));

  void _rebuild() {
    // The family doc carries the patient's timezone; once it arrives (or at
    // midnight) the day key may change.
    if (s.todayKey != _boundKey) {
      _bindDay();
      return;
    }
    final now = s.now;
    final grace = s.family.value?.graceMinutes ?? 30;
    slots.assignAll(
      buildSchedule(
        medicines: s.medicines,
        meals: s.meals,
        logs: logs.where((l) => l.dateKey == _boundKey).toList(),
        nowMinutes: now.hour * 60 + now.minute,
        graceMinutes: grace,
        day: _boundKey,
      ),
    );
    lastNight.assignAll(
      lastNightSlots(
        medicines: s.medicines,
        meals: s.meals,
        logs: logs,
        now: now,
        midnight: DateTime.now().subtract(Duration(hours: now.hour, minutes: now.minute, seconds: now.second)),
        graceMinutes: grace,
        since: s.family.value?.createdAt,
      ),
    );
  }

  List<(DaySection, List<ScheduleSlot>)> get sections => groupBySection(slots);

  int get doneCount => slots.where((x) => x.isDone).length;
  int get attentionCount => [...slots, ...lastNight].where((x) => x.needsAttention).length;

  /// The day to give [mark] for a slot of either list: null for today's.
  String? dayOf(ScheduleSlot slot) => lastNight.contains(slot) ? yesterdayKey : null;

  /// The medicine behind [slot] if its pills are counted.
  MedicineModel? _counted(ScheduleSlot slot) =>
      slot.type == LogType.medicine ? s.medicines.firstWhereOrNull((m) => m.id == slot.refId && m.tracksStock) : null;

  /// [day] is given when marking a dose of an earlier day.
  Future<void> mark(ScheduleSlot slot, LogStatus status, {String? day}) => s.logRepo.mark(
    fid: s.familyId,
    dateKey: day ?? _boundKey,
    type: slot.type,
    refId: slot.refId,
    refName: slot.title,
    detail: slot.detail,
    slotMinutes: slot.minutes,
    status: status,
    // "Missed" is only set by undoing, and is never someone's own mark.
    byUid: status == LogStatus.missed ? AlertRunner.systemUid : s.uid,
    byName: status == LogStatus.missed ? AppConstants.appName : s.myName.value,
    stockChange: _counted(slot)?.stockChange(slot.log?.status, status) ?? 0,
  );

  Future<void> undo(ScheduleSlot slot, {String? day}) async {
    final log = slot.log;
    if (log == null) return;
    // An earlier day's dose goes back to missed: with no entry at all it would
    // vanish from History.
    if (day != null) return mark(slot, LogStatus.missed, day: day);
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
