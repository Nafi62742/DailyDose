import '../../core/constants/app_constants.dart';
import '../models/meal_model.dart';
import 'firestore_paths.dart';

/// The family's daily meal times.
class MealRepository with FirestorePaths {
  Stream<List<MealModel>> watchAll(String fid) => familyCol(fid, Col.meals)
      .orderBy('timeMinutes')
      .snapshots()
      .map((s) => s.docs.map(MealModel.fromDoc).toList());

  /// Creates the meal when its id is empty, otherwise overwrites it.
  Future<void> save(String fid, MealModel meal) {
    final col = familyCol(fid, Col.meals);
    return meal.id.isEmpty ? col.add(meal.toMap()) : col.doc(meal.id).set(meal.toMap());
  }

  Future<void> delete(String fid, String id) => familyCol(fid, Col.meals).doc(id).delete();
}
