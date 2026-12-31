import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';

/// Where an "as needed" medicine stands: when it was last taken, and when the
/// next dose may be. Pure, so it's unit-tested without Firebase.
class AsNeededState {
  final MedicineModel medicine;

  /// The newest dose, or null if none was found.
  final LogModel? last;
  final DateTime? lastAt;

  /// The first moment the minimum gap allows another dose; null when there is
  /// nothing to wait for.
  final DateTime? waitUntil;
  final int takenToday;

  const AsNeededState({required this.medicine, this.last, this.lastAt, this.waitUntil, this.takenToday = 0});

  /// [logs] must reach back at least as far as the longest gap (a day). [now]
  /// is the real moment, not the family's clock: gaps must stay right when the
  /// patient changes timezone.
  factory AsNeededState.of(MedicineModel m, List<LogModel> logs, {required DateTime now, required String todayKey}) {
    // Scheduled doses count too: the medicine may have been a daily one until
    // today.
    DateTime? time(LogModel l) => l.takenAt ?? l.at;
    final doses = logs.where((l) => l.refId == m.id && l.status == LogStatus.taken && time(l) != null).toList()
      ..sort((a, b) => time(b)!.compareTo(time(a)!));
    final last = doses.firstOrNull;
    final lastAt = last == null ? null : time(last);
    final gap = m.minGapMinutes;
    final next = lastAt == null || gap == null ? null : lastAt.add(Duration(minutes: gap));
    return AsNeededState(
      medicine: m,
      last: last,
      lastAt: lastAt,
      waitUntil: next != null && next.isAfter(now) ? next : null,
      takenToday: doses.where((l) => l.dateKey == todayKey).length,
    );
  }
}
