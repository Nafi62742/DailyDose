import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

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
  });

  factory MedicineModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final times = ((d['times'] as List?) ?? const [])
        .map((e) => (e as num).toInt())
        .toList()
      ..sort();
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
      };

  String get subtitle => [
        if (dosage.isNotEmpty) dosage,
        if (foodTiming != FoodTiming.any) foodTiming.label,
      ].join(' · ');
}
