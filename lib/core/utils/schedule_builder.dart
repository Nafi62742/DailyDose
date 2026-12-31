import '../../data/models/grace.dart';
import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../alerts/alert_planner.dart';
import 'time_utils.dart';

/// Where a scheduled item stands right now.
enum SlotState { upcoming, due, late, taken, skipped, missed }

/// One row of the day's checklist: a single medicine dose or a meal.
class ScheduleSlot {
  final LogType type;
  final String refId;
  final String title;
  final String? detail;
  final int minutes;
  final LogModel? log;
  final SlotState state;

  const ScheduleSlot({
    required this.type,
    required this.refId,
    required this.title,
    required this.minutes,
    required this.state,
    this.detail,
    this.log,
  });

  bool get isDone => state == SlotState.taken || state == SlotState.skipped;
  bool get needsAttention => state == SlotState.late || state == SlotState.missed;
}

/// Builds one day's checklist from the medicine list, meal times and that
/// day's logs. Pure function, so it's unit-tested without Firebase.
///
/// [nowMinutes] is null for a past day (nothing is upcoming), otherwise the
/// current minutes since midnight in the patient's timezone. [day] is the
/// `yyyy-MM-dd` key of the day being built, for medicine courses.
List<ScheduleSlot> buildSchedule({
  required List<MedicineModel> medicines,
  required List<MealModel> meals,
  required List<LogModel> logs,
  required int? nowMinutes,
  required Grace grace,
  String? day,
}) {
  final byId = {for (final l in logs) l.id: l};
  final dateKey = day ?? (logs.isEmpty ? '' : logs.first.dateKey);
  final slots = <ScheduleSlot>[];

  SlotState stateFor(LogModel? log, LogType type, int minutes) {
    if (log != null) {
      return switch (log.status) {
        LogStatus.taken => SlotState.taken,
        LogStatus.skipped => SlotState.skipped,
        LogStatus.missed => SlotState.missed,
      };
    }
    if (nowMinutes == null) return SlotState.missed;
    if (nowMinutes < minutes - 15) return SlotState.upcoming;
    if (nowMinutes <= minutes + grace.of(type)) return SlotState.due;
    return SlotState.late;
  }

  LogModel? find(LogType type, String refId, int minutes) {
    // Logs carry their own refId + slot, so match on those rather than the
    // doc id (dateKey may be unknown when there are no logs yet).
    if (dateKey.isNotEmpty) {
      final hit = byId[LogModel.docId(dateKey, type, refId, minutes)];
      if (hit != null) return hit;
    }
    for (final l in logs) {
      if (l.type == type && l.refId == refId && l.slotMinutes == minutes) return l;
    }
    return null;
  }

  // A course (start/end dates) only shows on its own days.
  for (final m in medicines.where((m) => dateKey.isEmpty ? m.active : m.runsOn(dateKey))) {
    for (final t in m.times) {
      final log = find(LogType.medicine, m.id, t);
      slots.add(
        ScheduleSlot(
          type: LogType.medicine,
          refId: m.id,
          title: m.name,
          detail: m.subtitle.isEmpty ? null : m.subtitle,
          minutes: t,
          log: log,
          state: stateFor(log, LogType.medicine, t),
        ),
      );
    }
  }
  for (final meal in meals) {
    final log = find(LogType.meal, meal.id, meal.timeMinutes);
    slots.add(
      ScheduleSlot(
        type: LogType.meal,
        refId: meal.id,
        title: meal.name,
        minutes: meal.timeMinutes,
        log: log,
        state: stateFor(log, LogType.meal, meal.timeMinutes),
      ),
    );
  }

  // Logs for items that were since deleted/deactivated still count on the
  // day they happened, so history stays truthful.
  final shown = slots.where((s) => s.log != null).map((s) => s.log!.id).toSet();
  for (final l in logs.where((l) => !shown.contains(l.id))) {
    slots.add(
      ScheduleSlot(
        type: l.type,
        refId: l.refId,
        title: l.refName,
        detail: l.detail,
        minutes: l.slotMinutes,
        log: l,
        state: stateFor(l, l.type, l.slotMinutes),
      ),
    );
  }

  // Meals before medicines at the same time ("after food" reads naturally).
  slots.sort((a, b) {
    final c = a.minutes.compareTo(b.minutes);
    if (c != 0) return c;
    return a.type == b.type ? a.title.compareTo(b.title) : (a.type == LogType.meal ? -1 : 1);
  });
  return slots;
}

/// Yesterday evening's doses and meals that can still be marked, shown on
/// Today for a few hours after midnight: those nobody marked, and those marked
/// since midnight, so a wrong tap can be undone.
///
/// [now] is the family's clock and [midnight] the real moment its day began.
/// Things added or moved after their own time ([since] for the family)
/// weren't due.
List<ScheduleSlot> lastNightSlots({
  required List<MedicineModel> medicines,
  required List<MealModel> meals,
  required List<LogModel> logs,
  required DateTime now,
  required DateTime midnight,
  required Grace grace,
  DateTime? since,
}) {
  final days = AlertPlanner.daysToCheck(now, grace);
  if (days.length < 2) return const [];
  final (day, nowMinutes) = days.first;
  final key = TimeUtils.dateKey(day);
  bool wasDue(ScheduleSlot s, DateTime at) => s.type == LogType.meal
      ? meals.any((m) => m.id == s.refId && m.wasDue(at))
      : medicines.any((m) => m.id == s.refId && m.wasDue(s.minutes, at));
  return buildSchedule(
    medicines: medicines,
    meals: meals,
    logs: logs.where((l) => l.dateKey == key).toList(),
    nowMinutes: nowMinutes,
    grace: grace,
    day: key,
  ).where((s) {
    final log = s.log;
    if (s.minutes < 18 * 60 || (log?.asNeeded ?? false)) return false;
    // No time yet: marked a moment ago, not confirmed by the server.
    if (s.isDone) return log?.at == null || !log!.at!.isBefore(midnight);
    if (log != null) return true;
    final due = midnight.subtract(Duration(minutes: 24 * 60 - s.minutes));
    return wasDue(s, due) && !(since?.isAfter(due) ?? false);
  }).toList();
}

/// Parts of the day the Today screen groups items into.
enum DaySection {
  morning, // 04:00–11:59
  afternoon, // 12:00–16:59
  evening, // 17:00–20:59
  night; // 21:00–03:59

  static DaySection of(int minutes) {
    final h = (minutes ~/ 60) % 24;
    if (h >= 4 && h < 12) return morning;
    if (h >= 12 && h < 17) return afternoon;
    if (h >= 17 && h < 21) return evening;
    return night;
  }

  String get key => 'sec_$name';
}

/// Slots grouped by [DaySection], in day order, skipping empty sections.
/// Night slots after midnight (e.g. 1 AM) sort before morning by time, so
/// they're kept together at the end with the rest of the night.
List<(DaySection, List<ScheduleSlot>)> groupBySection(List<ScheduleSlot> slots) => [
  for (final s in DaySection.values)
    if (slots.any((x) => DaySection.of(x.minutes) == s))
      (s, slots.where((x) => DaySection.of(x.minutes) == s).toList()),
];
