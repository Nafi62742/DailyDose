import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/medicine_model.dart';
import 'firestore_paths.dart';

/// The family's prescription list.
class MedicineRepository with FirestorePaths {
  Stream<List<MedicineModel>> watchAll(String fid) =>
      familyCol(fid, Col.medicines).orderBy('name').snapshots().map((s) => s.docs.map(MedicineModel.fromDoc).toList());

  Future<void> create(String fid, MedicineModel m, {required String addedBy}) =>
      familyCol(fid, Col.medicines).add({...m.toMap(), 'createdAt': FieldValue.serverTimestamp(), 'addedBy': addedBy});

  /// Saves an edit. The pill count is only written when [stockChanged]:
  /// doses taken while the form was open have already lowered it.
  Future<void> update(String fid, MedicineModel m, {required bool stockChanged}) {
    final data = m.toMap();
    if (!stockChanged) data.remove('stock');
    return familyCol(fid, Col.medicines).doc(m.id).update(data);
  }

  /// The phone's clock, not the server's: offline, the change is sent later.
  Future<void> setActive(String fid, String id, bool active) => familyCol(
    fid,
    Col.medicines,
  ).doc(id).update({'active': active, active ? 'resumedAt' : 'stoppedAt': Timestamp.now()});

  /// Adds pills after buying more (or sets the count when [set] is true).
  Future<void> refill(String fid, String id, double amount, {bool set = false}) =>
      familyCol(fid, Col.medicines).doc(id).update({'stock': set ? amount : FieldValue.increment(amount)});

  Future<void> delete(String fid, String id) => familyCol(fid, Col.medicines).doc(id).delete();
}
