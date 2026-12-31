import 'dart:async';

import 'package:get/get.dart';

import '../../core/utils/schedule_builder.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/grace.dart';
import '../../data/models/log_model.dart';
import '../shell/session_controller.dart';

enum HistoryFilter { all, medicines, meals }

class DaySummary {
  final String dateKey;
  final List<ScheduleSlot> slots;
  const DaySummary(this.dateKey, this.slots);

  int count(SlotState s) => slots.where((x) => x.state == s).length;
  int get done => count(SlotState.taken);
  int get missed => count(SlotState.missed);
  int get skipped => count(SlotState.skipped);

  List<ScheduleSlot> ofType(LogType t) => slots.where((x) => x.type == t).toList();
}

/// The last [days] days, built from logs only: past days show what actually
/// happened (taken / skipped / missed by the server), not today's medicine
/// list projected backwards.
class HistoryController extends GetxController {
  static const days = 14;
  final s = Get.find<SessionController>();

  final logs = <LogModel>[].obs;
  final filter = HistoryFilter.all.obs;
  StreamSubscription<List<LogModel>>? _sub;
  String _fromKey = '';

  @override
  void onInit() {
    super.onInit();
    _bind();
    ever(s.family, (_) => _bind());
  }

  void _bind() {
    final from = TimeUtils.dateKey(s.now.subtract(const Duration(days: days - 1)));
    if (from == _fromKey) return;
    _fromKey = from;
    _sub?.cancel();
    _sub = s.logRepo.watchSince(s.familyId, from).listen(logs.assignAll);
  }

  List<LogModel> get _filtered => switch (filter.value) {
    HistoryFilter.all => logs,
    HistoryFilter.medicines => logs.where((l) => l.type == LogType.medicine).toList(),
    HistoryFilter.meals => logs.where((l) => l.type == LogType.meal).toList(),
  };

  /// Unfiltered — the day screen shows medicines and meals side by side.
  DaySummary? day(String dateKey) {
    final l = logs.where((x) => x.dateKey == dateKey).toList();
    return l.isEmpty ? null : _summarize(dateKey, l);
  }

  List<DaySummary> get summaries {
    final byDay = <String, List<LogModel>>{};
    for (final l in _filtered) {
      byDay.putIfAbsent(l.dateKey, () => []).add(l);
    }
    final keys = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final k in keys) _summarize(k, byDay[k]!)];
  }

  DaySummary _summarize(String key, List<LogModel> l) =>
      DaySummary(key, buildSchedule(medicines: const [], meals: const [], logs: l, nowMinutes: null, grace: const Grace()));

  /// Share of scheduled medicine doses that were taken, over the window.
  double? get medicineAdherence {
    final meds = logs.where((l) => l.type == LogType.medicine && !l.asNeeded).toList();
    if (meds.isEmpty) return null;
    return meds.where((l) => l.status == LogStatus.taken).length / meds.length;
  }

  int get missedCount => _filtered.where((l) => l.status == LogStatus.missed).length;

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
