import 'dart:async';

import 'package:get/get.dart';

import '../../core/alerts/alert_runner.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/as_needed.dart';
import '../../core/utils/schedule_builder.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/grace.dart';
import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../shell/session_controller.dart';

class TodayController extends GetxController {
  final s = Get.find<SessionController>();

  final logs = <LogModel>[].obs;
  final slots = <ScheduleSlot>[].obs;

  /// Just after midnight: yesterday evening's doses that can still be marked.
  final lastNight = <ScheduleSlot>[].obs;

  /// Medicines taken only when needed. Not in [slots]: they are never due.
  final asNeeded = <AsNeededState>[].obs;

  /// Entries just written by [takeNow], until they show up in [logs], so a
  /// double tap counts once.
  final _justTaken = <String>{};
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
    final grace = s.family.value?.grace ?? const Grace();
    slots.assignAll(
      buildSchedule(
        medicines: s.medicines,
        meals: s.meals,
        logs: logs.where((l) => l.dateKey == _boundKey && !l.asNeeded).toList(),
        nowMinutes: now.hour * 60 + now.minute,
        grace: grace,
        day: _boundKey,
      ),
    );
    asNeeded.assignAll([
      for (final m in s.medicines)
        if (m.asNeeded && m.runsOn(_boundKey)) AsNeededState.of(m, logs, now: DateTime.now(), todayKey: _boundKey),
    ]);
    lastNight.assignAll(
      lastNightSlots(
        medicines: s.medicines,
        meals: s.meals,
        logs: logs,
        now: now,
        midnight: DateTime.now().subtract(Duration(hours: now.hour, minutes: now.minute, seconds: now.second)),
        grace: grace,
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

  /// Records a dose of an "as needed" medicine at this moment.
  void takeNow(MedicineModel m) {
    final now = s.now;
    final day = TimeUtils.dateKey(now), minutes = now.hour * 60 + now.minute;
    final id = LogModel.docId(day, LogType.medicine, m.id, minutes);
    // Already recorded this very minute.
    if (logs.any((l) => l.id == id) || !_justTaken.add(id)) return;
    s.logRepo.mark(
      fid: s.familyId,
      dateKey: day,
      type: LogType.medicine,
      refId: m.id,
      refName: m.name,
      detail: m.subtitle.isEmpty ? null : m.subtitle,
      slotMinutes: minutes,
      status: LogStatus.taken,
      byUid: s.uid,
      byName: s.myName.value,
      stockChange: m.tracksStock ? m.stockChange(null, LogStatus.taken) : 0,
      takenAt: DateTime.now(),
    );
  }

  Future<void> undoAsNeeded(LogModel log) {
    _justTaken.remove(log.id);
    final m = s.medicines.firstWhereOrNull((m) => m.id == log.refId && m.tracksStock);
    return s.logRepo.clear(
      s.familyId,
      log.id,
      stockChange: m?.stockChange(LogStatus.taken, null) ?? 0,
      medicineId: log.refId,
    );
  }

  /// [moment] on the family's clock: "2:10 PM", with the day if not today.
  String familyTime(DateTime moment) {
    final now = s.now;
    final there = now.add(moment.difference(DateTime.now()));
    final time = TimeUtils.clock(there), day = TimeUtils.dateKey(there);
    return day == TimeUtils.dateKey(now) ? time : '${TimeUtils.friendlyDay(day, now)} · $time';
  }

  Future<void> undo(ScheduleSlot slot, {String? day}) async {
    final log = slot.log;
    if (log == null) return;
    // It was never due, so without the entry there is nothing to miss.
    if (log.asNeeded) return undoAsNeeded(log);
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
