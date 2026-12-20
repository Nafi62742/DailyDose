import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import 'log_model.dart';

enum FoodTiming {
  any,
  before,
  with_,
  after;

  static FoodTiming parse(String? v) => switch (v) {
    'before' => FoodTiming.before,
    'with' => FoodTiming.with_,
    'after' => FoodTiming.after,
    _ => FoodTiming.any,
  };

  String get value => this == FoodTiming.with_ ? 'with' : name;

  String get label => 'food_$value'.tr;
}

class MedicineModel {
  final String id;
  final String name;

  /// Free text, e.g. "500 mg", "1 tablet", "10 ml".
  final String dosage;

  /// Daily dose times, minutes since midnight, sorted.
  final List<int> times;
  final FoodTiming foodTiming;
  final String? prescribedBy;
  final String? notes;

  /// Inactive medicines are kept for history but no longer scheduled.
  final bool active;
  final DateTime? createdAt;

  /// First and last day of a course (`yyyy-MM-dd`, the patient's days), e.g.
  /// a week of antibiotics. Null means no limit on that side.
  final String? startDate;
  final String? endDate;

  /// Pills (or doses) left; null when the family doesn't count them.
  final double? stock;

  /// How much one dose uses up, e.g. 1 tablet, or 0.5 for half a tablet.
  final double perDose;

  const MedicineModel({
    required this.id,
    required this.name,
    required this.dosage,
    required this.times,
    this.foodTiming = FoodTiming.any,
    this.prescribedBy,
    this.notes,
    this.active = true,
    this.createdAt,
    this.startDate,
    this.endDate,
    this.stock,
    this.perDose = 1,
  });

  factory MedicineModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final times = ((d['times'] as List?) ?? const []).map((e) => (e as num).toInt()).toList()..sort();
    return MedicineModel(
      id: doc.id,
      name: d['name'] as String? ?? '',
      dosage: d['dosage'] as String? ?? '',
      times: times,
      foodTiming: FoodTiming.parse(d['foodTiming'] as String?),
      prescribedBy: d['prescribedBy'] as String?,
      notes: d['notes'] as String?,
      active: d['active'] as bool? ?? true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      startDate: d['startDate'] as String?,
      endDate: d['endDate'] as String?,
      stock: (d['stock'] as num?)?.toDouble(),
      perDose: (d['perDose'] as num?)?.toDouble() ?? 1,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'dosage': dosage,
    'times': [...times]..sort(),
    'foodTiming': foodTiming.value,
    'prescribedBy': prescribedBy,
    'notes': notes,
    'active': active,
    'startDate': startDate,
    'endDate': endDate,
    'stock': stock,
    'perDose': perDose,
  };

  bool get tracksStock => stock != null;

  /// Pills used in a day at the current schedule.
  double get perDay => times.length * perDose;

  /// Whole days the pills left will last, or null when not counted.
  int? get daysLeft => stock == null || perDay <= 0 ? null : (stock! / perDay).floor().clamp(0, 9999);

  /// Warn when about [lowDays] days are left.
  static const lowDays = 3;

  bool get isLow => stock != null && stock! <= perDay * lowDays;

  /// How [stock] changes when a dose's entry goes from [from] to [to]
  /// (null = no entry): taking it uses [perDose], undoing gives it back.
  double stockChange(LogStatus? from, LogStatus? to) {
    double used(LogStatus? s) => s == LogStatus.taken ? perDose : 0;
    return used(from) - used(to);
  }

  /// "12" or "7.5": a pill count without a pointless ".0".
  static String count(double v) => L10n.n(v == v.roundToDouble() ? v.round() : double.parse(v.toStringAsFixed(1)));

  /// "12 left · about 4 days", or null when not counted.
  String? get stockLabel {
    if (stock == null) return null;
    final left = 'stock_left'.trParams({'n': count(stock! < 0 ? 0 : stock!)});
    final days = daysLeft;
    return days == null ? left : '$left · ${L10n.tr('stock_days', {'n': days})}';
  }

  /// Whether doses are due on [dateKey]: not stopped, and inside the course.
  /// (`yyyy-MM-dd` strings sort like the dates they are.)
  bool runsOn(String dateKey) =>
      active &&
      (startDate == null || dateKey.compareTo(startDate!) >= 0) &&
      (endDate == null || dateKey.compareTo(endDate!) <= 0);

  /// The course ended before [today].
  bool isFinished(String today) => endDate != null && today.compareTo(endDate!) > 0;

  /// The course hasn't started yet on [today].
  bool startsLater(String today) => startDate != null && today.compareTo(startDate!) < 0;

  /// Listed under "Taking now": not stopped and not finished.
  bool isCurrent(String today) => active && !isFinished(today);

  /// "Until 27 Dec", "Starts 25 Dec", "Finished 27 Dec", or null.
  String? courseLabel(String today) {
    if (isFinished(today)) return 'med_finished_on'.trParams({'date': TimeUtils.shortDate(endDate!)});
    final until = endDate == null ? null : 'med_until'.trParams({'date': TimeUtils.shortDate(endDate!)});
    if (startsLater(today)) {
      final starts = 'med_starts_on'.trParams({'date': TimeUtils.shortDate(startDate!)});
      return until == null ? starts : '$starts · $until';
    }
    return until;
  }

  String get subtitle =>
      [if (dosage.isNotEmpty) dosage, if (foodTiming != FoodTiming.any) foodTiming.label].join(' · ');
}
