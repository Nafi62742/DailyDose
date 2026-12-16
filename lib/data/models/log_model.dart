import 'package:cloud_firestore/cloud_firestore.dart';

enum LogType {
  medicine,
  meal;

  static LogType parse(String? v) => v == 'meal' ? LogType.meal : LogType.medicine;
}

enum LogStatus {
  /// Medicine taken / meal eaten.
  taken,

  /// Deliberately skipped (e.g. doctor said so, not hungry).
  skipped,

  /// Written by the server when the grace period passed with no entry.
  missed;

  static LogStatus parse(String? v) => switch (v) {
        'skipped' => LogStatus.skipped,
        'missed' => LogStatus.missed,
        _ => LogStatus.taken,
      };
}

/// One entry per scheduled item per day. The document id is deterministic
/// (see [LogModel.docId]) so marking the same dose twice overwrites instead
/// of duplicating, and the server's "missed" check can tell whether a slot
/// has an entry with a single document read.
class LogModel {
  final String id;
  final String dateKey;
  final LogType type;
  final String refId;
  final String refName;
  final String? detail;
  final int slotMinutes;
  final LogStatus status;
  final DateTime? at;
  final String? byUid;
  final String? byName;
  final String? note;

  const LogModel({
    required this.id,
    required this.dateKey,
    required this.type,
    required this.refId,
    required this.refName,
    required this.slotMinutes,
    required this.status,
    this.detail,
    this.at,
    this.byUid,
    this.byName,
    this.note,
  });

  static String docId(String dateKey, LogType type, String refId, int slot) =>
      '${dateKey}_${type.name}_${refId}_$slot';

  factory LogModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return LogModel(
      id: doc.id,
      dateKey: d['dateKey'] as String? ?? '',
      type: LogType.parse(d['type'] as String?),
      refId: d['refId'] as String? ?? '',
      refName: d['refName'] as String? ?? '',
      detail: d['detail'] as String?,
      slotMinutes: (d['slotMinutes'] as num?)?.toInt() ?? 0,
      status: LogStatus.parse(d['status'] as String?),
      at: (d['at'] as Timestamp?)?.toDate(),
      byUid: d['byUid'] as String?,
      byName: d['byName'] as String?,
      note: d['note'] as String?,
    );
  }
}
