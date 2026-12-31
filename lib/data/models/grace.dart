import 'dart:math';

import '../../core/constants/app_constants.dart';
import 'log_model.dart';

/// How many minutes after its time something counts as missed. Medicines and
/// meals differ: a late lunch is normal, a late dose is not.
class Grace {
  final int medicine;
  final int meal;

  const Grace({this.medicine = AppConstants.medicineGraceMinutes, this.meal = AppConstants.mealGraceMinutes});

  int of(LogType type) => type == LogType.meal ? meal : medicine;

  int get longest => max(medicine, meal);
}
