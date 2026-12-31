import '../../data/models/grace.dart';
import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../utils/time_utils.dart';

/// A dose or meal whose time + grace period passed with nothing marked.
class MissedSlot {
  final LogType type;
  final String refId;
  final String refName;
  final String? detail;
  final int slotMinutes;

  const MissedSlot({
    required this.type,
    required this.refId,
    required this.refName,
    required this.slotMinutes,
    this.detail,
  });

  String logId(String dateKey) => LogModel.docId(dateKey, type, refId, slotMinutes);
}

/// What one phone should tell its owner.
class PlannedAlert {
  /// Signatures (`logId:status`) this alert covers; also its identity.
  final List<String> signatures;
  final AlertKind kind;
  final List<LogModel> logs;

  /// For taken/skipped: the entry replaced an earlier "missed" one.
  final bool late;

  const PlannedAlert({required this.signatures, required this.kind, required this.logs, this.late = false});
}

enum AlertKind { taken, skipped, missed }

/// Decides, without Firebase, what a phone records and shows. Every phone in
/// the family runs this (in the background every ~15 minutes, and live while
/// the app is open). That replaces the paid Cloud Functions server: phones
/// check the schedule themselves and record "missed" entries, so the app
/// runs entirely on Firebase's free plan.
class AlertPlanner {
  /// Only flag slots whose deadline passed in this window. Long enough that
  /// a phone whose background check Android delayed still catches up, short
  /// enough that joining at 6 PM doesn't flag that morning's doses.
  static const lookback = Duration(hours: 6);

  /// Don't announce entries older than this (e.g. after a phone was off).
  static const maxAlertAge = Duration(hours: 6);

  static String signature(LogModel l) => '${l.id}:${l.status.name}';

  /// The days to check at [now], each with the minutes passed since that
  /// day's midnight. Just after midnight that includes yesterday (at 00:15,
  /// 1455 minutes), whose late doses only run out of grace the next day.
  static List<(DateTime, int)> daysToCheck(DateTime now, Grace grace) {
    final minutes = now.hour * 60 + now.minute;
    return [
      if (minutes < lookback.inMinutes + grace.longest) (TimeUtils.dayBefore(now), minutes + 24 * 60),
      (now, minutes),
    ];
  }

  /// Slots of [dateKey] that are past `time + grace` with no entry.
  /// [slotInstant] turns a slot's minutes into the real moment it happened
  /// (in the patient's timezone), to skip what was only added, moved or
  /// resumed later, and anything from before the family itself was set up ([since]).
  /// [nowMinutes] counts from [dateKey]'s midnight; see [daysToCheck].
  static List<MissedSlot> findMissed({
    required List<MedicineModel> medicines,
    required List<MealModel> meals,
    required List<LogModel> logs,
    required String dateKey,
    required int nowMinutes,
    required Grace grace,
    required DateTime Function(int minutes) slotInstant,
    DateTime? since,
  }) {
    final taken = {for (final l in logs) l.id};
    final out = <MissedSlot>[];
    void consider(MissedSlot s, bool Function(DateTime at) wasDue) {
      final deadline = s.slotMinutes + grace.of(s.type);
      // Same rule as the Today screen: still "due" up to and including the deadline.
      if (deadline >= nowMinutes || deadline <= nowMinutes - lookback.inMinutes) return;
      if (taken.contains(s.logId(dateKey))) return;
      final at = slotInstant(s.slotMinutes);
      if (!wasDue(at) || (since?.isAfter(at) ?? false)) return;
      out.add(s);
    }

    for (final m in medicines.where((m) => m.runsOn(dateKey))) {
      for (final t in m.times) {
        consider(
          MissedSlot(
            type: LogType.medicine,
            refId: m.id,
            refName: m.name,
            detail: m.dosage.isEmpty ? null : m.dosage,
            slotMinutes: t,
          ),
          (at) => m.wasDue(t, at),
        );
      }
    }
    for (final meal in meals) {
      consider(
        MissedSlot(type: LogType.meal, refId: meal.id, refName: meal.name, slotMinutes: meal.timeMinutes),
        meal.wasDue,
      );
    }
    return out;
  }

  /// Alerts for entries this phone hasn't announced yet ([seen] holds the
  /// signatures it has). Your own taken/skipped marks are never announced
  /// back to you; missed ones go to everyone, the patient included.
  static List<PlannedAlert> plan({
    required List<LogModel> logs,
    required Set<String> seen,
    required String myUid,
    required DateTime now,
  }) {
    final out = <PlannedAlert>[];
    final missed = <LogModel>[];
    for (final l in logs) {
      final sig = signature(l);
      if (seen.contains(sig)) continue;
      if (l.at != null && now.difference(l.at!) > maxAlertAge) continue;
      if (l.status == LogStatus.missed) {
        missed.add(l);
        continue;
      }
      if (l.byUid == myUid) continue;
      out.add(
        PlannedAlert(
          signatures: [sig],
          kind: l.status == LogStatus.taken ? AlertKind.taken : AlertKind.skipped,
          logs: [l],
          late: seen.contains('${l.id}:${LogStatus.missed.name}'),
        ),
      );
    }
    if (missed.isNotEmpty) {
      missed.sort((a, b) => a.slotMinutes.compareTo(b.slotMinutes));
      out.add(PlannedAlert(signatures: [for (final l in missed) signature(l)], kind: AlertKind.missed, logs: missed));
    }
    return out;
  }

  /// Signature of [dateKey]'s "running low" alert for a medicine. Dated,
  /// so the reminder comes back once a day until someone refills.
  static String lowSignature(String dateKey, String medicineId) => '${dateKey}_low_$medicineId';

  /// Current medicines running low that this phone hasn't warned about today.
  static List<MedicineModel> lowStock({
    required List<MedicineModel> medicines,
    required String dateKey,
    required Set<String> seen,
  }) => medicines.where((m) => m.isCurrent(dateKey) && m.isLow && !seen.contains(lowSignature(dateKey, m.id))).toList();

  /// [seen] trimmed to entries of the given days, so it doesn't grow forever.
  static Set<String> prune(Set<String> seen, List<String> keepDateKeys) =>
      seen.where((s) => keepDateKeys.any(s.startsWith)).toSet();
}
