import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/log_model.dart';
import 'firestore_paths.dart';

/// Taken / skipped / missed entries, one per scheduled item per day.
class LogRepository with FirestorePaths {
  Stream<List<LogModel>> watchDay(String fid, String dateKey) => familyCol(fid, Col.logs)
      .where('dateKey', isEqualTo: dateKey)
      .snapshots()
      .map((s) => s.docs.map(LogModel.fromDoc).toList());

  Stream<List<LogModel>> watchSince(String fid, String fromDateKey) =>
      familyCol(fid, Col.logs)
          .where('dateKey', isGreaterThanOrEqualTo: fromDateKey)
          .snapshots()
          .map((s) => s.docs.map(LogModel.fromDoc).toList());

  /// Writes (or overwrites) the entry for one slot; the doc id is
  /// deterministic, see [LogModel.docId].
  Future<void> mark({
    required String fid,
    required String dateKey,
    required LogType type,
    required String refId,
    required String refName,
    String? detail,
    required int slotMinutes,
    required LogStatus status,
    required String byUid,
    required String byName,
  }) =>
      familyCol(fid, Col.logs).doc(LogModel.docId(dateKey, type, refId, slotMinutes)).set({
        'dateKey': dateKey,
        'type': type.name,
        'refId': refId,
        'refName': refName,
        'detail': detail,
        'slotMinutes': slotMinutes,
        'status': status.name,
        'at': FieldValue.serverTimestamp(),
        'byUid': byUid,
        'byName': byName,
      });

  Future<void> clear(String fid, String logId) => familyCol(fid, Col.logs).doc(logId).delete();
}
