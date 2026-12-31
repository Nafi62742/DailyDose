import 'package:cloud_firestore/cloud_firestore.dart';

class MealModel {
  final String id;
  final String name;
  final int timeMinutes;

  /// When [timeMinutes] was set, by the clock of the phone that set it; null
  /// for the meals a family starts with.
  final DateTime? since;

  const MealModel({required this.id, required this.name, required this.timeMinutes, this.since});

  factory MealModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return MealModel(
      id: doc.id,
      name: d['name'] as String? ?? 'Meal',
      timeMinutes: (d['timeMinutes'] as num?)?.toInt() ?? 0,
      since: (d['since'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'timeMinutes': timeMinutes,
    'since': since == null ? null : Timestamp.fromDate(since!),
  };

  /// This meal with a new name or time; only a new time changes [since].
  MealModel edited({required String name, required int timeMinutes, required DateTime now}) =>
      MealModel(id: id, name: name, timeMinutes: timeMinutes, since: timeMinutes == this.timeMinutes ? since : now);

  /// Whether the meal was really due at the moment [at], not set afterwards.
  bool wasDue(DateTime at) => !(since?.isAfter(at) ?? false);

  /// Seeded into every new family (named in the creator's language);
  /// editable from Family → Meal times. Values are translation keys.
  static const defaults = [
    ('meal_breakfast', 8 * 60),
    ('meal_lunch', 13 * 60 + 30),
    ('meal_snack', 17 * 60),
    ('meal_dinner', 21 * 60),
  ];
}
