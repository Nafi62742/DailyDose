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
      'medicineGraceMinutes': AppConstants.medicineGraceMinutes,
      'mealGraceMinutes': AppConstants.mealGraceMinutes,
      if (role == MemberRole.patient) ..._patientClock(),
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(ref.collection(Col.members).doc(uid), _member(memberName, role, lang, code));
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
    final id = code.trim().toUpperCase();
    final codeDoc = await db.collection(Col.joinCodes).doc(id).get();
    final fid = codeDoc.data()?['familyId'] as String?;
    if (fid == null) return null;
    await familyCol(fid, Col.members).doc(uid).set(_member(memberName, role, lang, id));
    if (role == MemberRole.patient) await updatePatientClock(fid);
    return fid;
  }

  Future<void> leaveFamily(String fid, String uid) => familyCol(fid, Col.members).doc(uid).delete();

  /// Deletes the family and everything in it, for everyone. Needs internet.
  /// If it is cut off halfway, this phone is still a member and can run it
  /// again: the family, its code and the members go last, in one step.
  Future<void> deleteFamily(String fid, String joinCode) async {
    const online = GetOptions(source: Source.server);
    // Medicines and meals first, so no phone records "missed" doses for them
    // while the entries are being deleted.
    for (final name in [Col.medicines, Col.meals, Col.logs]) {
      while (true) {
        final page = await familyCol(fid, name).limit(400).get(online);
        if (page.docs.isEmpty) break;
        final batch = db.batch();
        for (final d in page.docs) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    final members = await familyCol(fid, Col.members).get(online);
    final batch = db.batch();
    for (final d in members.docs) {
      batch.delete(d.reference);
    }
    if (joinCode.isNotEmpty) batch.delete(db.collection(Col.joinCodes).doc(joinCode));
    batch.delete(familyDoc(fid));
    await batch.commit();
  }

  /// Gives the family a new join code; the old one stops working. With
  /// [removeUid] that member is removed in the same step: they know the old
  /// code, so it must change too. Needs internet. Only for the patient or
  /// whoever set the family up (see firestore.rules).
  Future<void> changeCode(String fid, String oldCode, {String? removeUid}) async {
    final code = await _uniqueCode();
    final batch = db.batch();
    batch.set(db.collection(Col.joinCodes).doc(code), {'familyId': fid});
    if (oldCode.isNotEmpty) batch.delete(db.collection(Col.joinCodes).doc(oldCode));
    batch.update(familyDoc(fid), {'joinCode': code});
    if (removeUid != null) batch.delete(familyCol(fid, Col.members).doc(removeUid));
    await batch.commit().timeout(const Duration(seconds: 15));
  }

  /// Whether this phone is no longer in the family: removed, the family
  /// deleted, or a restored phone with a new account. Asked of the server,
  /// since it decides if a phone's reminders stop. Throws when offline.
  Future<bool> isOut(String fid, String uid, String? joinCode) async {
    try {
      final me = await familyCol(fid, Col.members).doc(uid).get(const GetOptions(source: Source.server));
      return !me.exists;
    } on FirebaseException catch (e) {
      // Older rules don't let a phone look itself up once it is out.
      if (e.code != 'permission-denied') rethrow;
      return joinCode != null && joinCode.isNotEmpty && await isDeleted(fid, joinCode);
    }
  }

  /// Whether the family was deleted, by asking the server for its code. Being
  /// refused the family isn't proof enough: this decides if a phone's
  /// medicine reminders stop. Throws when offline.
  Future<bool> isDeleted(String fid, String joinCode) async {
    final doc = await db.collection(Col.joinCodes).doc(joinCode).get(const GetOptions(source: Source.server));
    return doc.data()?['familyId'] != fid;
  }

  /// Called by the patient's phone on every launch so every phone follows
  /// the patient's real local time (daylight saving, travel).
  Future<void> updatePatientClock(String fid) => familyDoc(fid).update(_patientClock());

  static Map<String, dynamic> _patientClock() => {
    'utcOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
    if (Zones.deviceZone != null) 'timeZone': Zones.deviceZone,
  };

  Future<void> updateFamily(String fid, Map<String, dynamic> data) => familyDoc(fid).update(data);

  Stream<FamilyModel> watchFamily(String fid) =>
      familyDoc(fid).snapshots().where((d) => d.exists).map(FamilyModel.fromDoc);

  Stream<List<MemberModel>> watchMembers(String fid) =>
      familyCol(fid, Col.members).snapshots().map((s) => s.docs.map(MemberModel.fromDoc).toList());

  Future<void> updateMember(String fid, String uid, Map<String, dynamic> data) =>
      familyCol(fid, Col.members).doc(uid).update(data);

  /// [code] proves to firestore.rules that this phone knows the current one.
  Map<String, dynamic> _member(String name, MemberRole role, String lang, String code) => {
    'code': code,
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
