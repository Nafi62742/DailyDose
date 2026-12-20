import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/zones.dart';
import '../models/family_model.dart';
import '../models/meal_model.dart';
import '../models/member_model.dart';
import 'firestore_paths.dart';

/// The family doc, its join code, and membership.
class FamilyRepository with FirestorePaths {
  /// Creates a family, seeds default meal times (named in the creator's
  /// language), and adds the creator as the first member.
  Future<String> createFamily({
    required String uid,
    required String memberName,
    required MemberRole role,
    required String patientName,
    required String lang,
  }) async {
    final ref = db.collection(Col.families).doc();
    final code = await _uniqueCode();
    final batch = db.batch();
    batch.set(ref, {
      'name': patientName,
      'patientName': patientName,
      'joinCode': code,
      'graceMinutes': AppConstants.defaultGraceMinutes,
      if (role == MemberRole.patient) ..._patientClock(),
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(ref.collection(Col.members).doc(uid), _member(memberName, role, lang));
    for (final (key, minutes) in MealModel.defaults) {
      batch.set(ref.collection(Col.meals).doc(), {'name': key.tr, 'timeMinutes': minutes});
    }
    batch.set(db.collection(Col.joinCodes).doc(code), {'familyId': ref.id});
    await batch.commit();
    return ref.id;
  }

  /// Looks up a join code and adds this phone as a member. Returns the
  /// family id, or null if the code doesn't exist.
  Future<String?> joinFamily({
    required String code,
    required String uid,
    required String memberName,
    required MemberRole role,
    required String lang,
  }) async {
    final codeDoc = await db.collection(Col.joinCodes).doc(code.trim().toUpperCase()).get();
    final fid = codeDoc.data()?['familyId'] as String?;
    if (fid == null) return null;
    await familyCol(fid, Col.members).doc(uid).set(_member(memberName, role, lang));
    if (role == MemberRole.patient) await updatePatientClock(fid);
    return fid;
  }

  Future<void> leaveFamily(String fid, String uid) => familyCol(fid, Col.members).doc(uid).delete();

  /// Called by the patient's phone on every launch so every phone follows
  /// the patient's real local time (daylight saving, travel).
  Future<void> updatePatientClock(String fid) => familyDoc(fid).update(_patientClock());

  static Map<String, dynamic> _patientClock() => {
    'utcOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
    if (Zones.deviceZone != null) 'timeZone': Zones.deviceZone,
  };

  Future<void> updateFamily(String fid, Map<String, dynamic> data) => familyDoc(fid).update(data);

  Stream<FamilyModel> watchFamily(String fid) => familyDoc(fid).snapshots().map(FamilyModel.fromDoc);

  Stream<List<MemberModel>> watchMembers(String fid) =>
      familyCol(fid, Col.members).snapshots().map((s) => s.docs.map(MemberModel.fromDoc).toList());

  Future<void> updateMember(String fid, String uid, Map<String, dynamic> data) =>
      familyCol(fid, Col.members).doc(uid).update(data);

  Map<String, dynamic> _member(String name, MemberRole role, String lang) => {
    'name': name,
    'role': role.name,
    'notify': true,
    'lang': lang,
    'joinedAt': FieldValue.serverTimestamp(),
  };

  /// 6 characters from an alphabet without look-alikes (0/O, 1/I/L), so the
  /// code is easy to read out over the phone.
  Future<String> _uniqueCode() async {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    while (true) {
      final code = List.generate(6, (_) => alphabet[rnd.nextInt(alphabet.length)]).join();
      final exists = await db.collection(Col.joinCodes).doc(code).get();
      if (!exists.exists) return code;
    }
  }
}
