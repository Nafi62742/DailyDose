import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

enum MemberRole {
  /// The person taking the medicine. Their phone gets the local reminders.
  patient,

  /// Family who watch over the patient. Their phones get push updates.
  caregiver;

  static MemberRole parse(String? v) =>
      v == 'patient' ? MemberRole.patient : MemberRole.caregiver;

  String get label => 'role_$name'.tr;
}

class MemberModel {
  final String uid;
  final String name;
  final MemberRole role;

  /// Whether this member wants push updates about the patient.
  final bool notify;

  /// Language for this member's pushes ('en' / 'bn').
  final String lang;

  const MemberModel({
    required this.uid,
    required this.name,
    required this.role,
    this.notify = true,
    this.lang = 'en',
  });

  factory MemberModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return MemberModel(
      uid: doc.id,
      name: d['name'] as String? ?? 'Member',
      role: MemberRole.parse(d['role'] as String?),
      notify: d['notify'] as bool? ?? true,
      lang: d['lang'] as String? ?? 'en',
    );
  }
}
