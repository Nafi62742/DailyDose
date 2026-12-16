import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class FamilyModel {
  final String id;
  final String name;
  final String patientName;
  final String joinCode;

  /// The patient's UTC offset, refreshed by the patient's phone on launch.
  /// The server's missed-dose check uses it to know the patient's local time.
  final int? utcOffsetMinutes;
  final int graceMinutes;

  const FamilyModel({
    required this.id,
    required this.name,
    required this.patientName,
    required this.joinCode,
    this.utcOffsetMinutes,
    this.graceMinutes = AppConstants.defaultGraceMinutes,
  });

  factory FamilyModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return FamilyModel(
      id: doc.id,
      name: d['name'] as String? ?? 'Family',
      patientName: d['patientName'] as String? ?? 'Patient',
      joinCode: d['joinCode'] as String? ?? '',
      utcOffsetMinutes: (d['utcOffsetMinutes'] as num?)?.toInt(),
      graceMinutes:
          (d['graceMinutes'] as num?)?.toInt() ?? AppConstants.defaultGraceMinutes,
    );
  }
}
