import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

/// Firestore layout shared by every repository:
///
/// ```
/// joinCodes/{CODE}                  { familyId }
/// families/{fid}                    { name, patientName, joinCode, utcOffsetMinutes, timeZone,
///                                     medicineGraceMinutes, mealGraceMinutes, createdBy }
///   members/{uid}                   { name, role, notify, lang, fcmToken }
///   medicines/{id}                  { name, dosage, times[], timesSince{}, foodTiming, prescribedBy, notes, active,
///                                     stoppedAt, resumedAt }
///   meals/{id}                      { name, timeMinutes, since }
///   logs/{date_type_ref_slot}       { dateKey, type, refId, refName, slotMinutes, status, at, byUid, byName }
/// ```
mixin FirestorePaths {
  FirebaseFirestore get db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> familyDoc(String fid) => db.collection(Col.families).doc(fid);

  CollectionReference<Map<String, dynamic>> familyCol(String fid, String col) => familyDoc(fid).collection(col);
}
