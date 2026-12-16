import 'package:cloud_firestore/cloud_firestore.dart';

class MealModel {
  final String id;
  final String name;
  final int timeMinutes;

  const MealModel({required this.id, required this.name, required this.timeMinutes});

  factory MealModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return MealModel(
      id: doc.id,
      name: d['name'] as String? ?? 'Meal',
      timeMinutes: (d['timeMinutes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'timeMinutes': timeMinutes};

  /// Seeded into every new family (named in the creator's language);
  /// editable from Family → Meal times. Values are translation keys.
  static const defaults = [
    ('meal_breakfast', 8 * 60),
    ('meal_lunch', 13 * 60 + 30),
    ('meal_snack', 17 * 60),
    ('meal_dinner', 21 * 60),
  ];
}
