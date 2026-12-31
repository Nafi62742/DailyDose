import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/time_utils.dart';
import 'grace.dart';

class FamilyModel {
  final String id;
  final String name;
  final String patientName;
  final String joinCode;

  /// The patient's UTC offset, refreshed by the patient's phone on launch.
  /// Every phone uses it (with [timeZone]) to know the patient's local time.
  final int? utcOffsetMinutes;

  /// The patient's real timezone ("Asia/Dhaka"), which follows daylight
  /// saving. Null for families set up before it was stored.
  final String? timeZone;

  /// When a medicine or meal counts as missed.
  final Grace grace;
  final DateTime? createdAt;

  /// Uid of the phone that set the family up.
  final String? createdBy;

  const FamilyModel({
    required this.id,
    required this.name,
    required this.patientName,
    required this.joinCode,
    this.utcOffsetMinutes,
    this.timeZone,
    this.grace = const Grace(),
    this.createdAt,
    this.createdBy,
  });

  factory FamilyModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return FamilyModel(
      id: doc.id,
      name: d['name'] as String? ?? 'Family',
      patientName: d['patientName'] as String? ?? 'Patient',
      joinCode: d['joinCode'] as String? ?? '',
      utcOffsetMinutes: (d['utcOffsetMinutes'] as num?)?.toInt(),
      timeZone: d['timeZone'] as String?,
      // The older `graceMinutes`, one time for both, is no longer used.
      grace: Grace(
        medicine: (d['medicineGraceMinutes'] as num?)?.toInt() ?? AppConstants.medicineGraceMinutes,
        meal: (d['mealGraceMinutes'] as num?)?.toInt() ?? AppConstants.mealGraceMinutes,
      ),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      createdBy: d['createdBy'] as String?,
    );
  }

  /// The wall-clock time where the patient is.
  DateTime get now => TimeUtils.familyNow(utcOffsetMinutes, timeZone);
}
