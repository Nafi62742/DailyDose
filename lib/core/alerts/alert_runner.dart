import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/family_model.dart';
import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../../data/models/member_model.dart';
import '../constants/app_constants.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../utils/l10n.dart';
import '../utils/time_utils.dart';
import 'alert_planner.dart';

/// Makes [AlertRunner]s for the open app. Registered in main; widget tests
/// (which have no Firebase) leave it out, and the live check is skipped.
class LiveAlerts extends GetxService {
  AlertRunner runnerFor({required String familyId, required String uid}) => AlertRunner(
    db: FirebaseFirestore.instance,
    prefs: Get.find<StorageService>().prefs,
    notifications: Get.find<NotificationService>(),
    familyId: familyId,
    uid: uid,
  );
}

/// Runs [AlertPlanner] against Firestore on this phone: records "missed"
/// entries and shows family alerts. Used by the background check (fresh
/// reads from the server) and by the open app (its live data).
class AlertRunner {
  final FirebaseFirestore db;
  final SharedPreferences prefs;
  final NotificationService notifications;
  final String familyId;
  final String uid;

  AlertRunner({
    required this.db,
    required this.prefs,
    required this.notifications,
    required this.familyId,
    required this.uid,
  });

  DocumentReference<Map<String, dynamic>> get _family => db.collection(Col.families).doc(familyId);

  /// Background check: read the day from the server, then [check].
  /// [onData] gets the fresh medicines, meal times and entries first.
  Future<void> runFromServer({
    Future<void> Function(List<MedicineModel> medicines, List<MealModel> meals, List<LogModel> logs)? onData,
  }) async {
    Future<QuerySnapshot<Map<String, dynamic>>> q(Query<Map<String, dynamic>> query) =>
        query.get(const GetOptions(source: Source.server));
    final familySnap = await _family.get(const GetOptions(source: Source.server));
    if (!familySnap.exists) return;
    final family = FamilyModel.fromDoc(familySnap);
    final now = family.now;
    final firstDay = AlertPlanner.daysToCheck(now, family.graceMinutes).first.$1;
    final results = await Future.wait([
      q(_family.collection(Col.medicines)),
      q(_family.collection(Col.meals)),
      q(_family.collection(Col.logs).where('dateKey', isGreaterThanOrEqualTo: TimeUtils.dateKey(firstDay))),
    ]);
    final meSnap = await _family.collection(Col.members).doc(uid).get(const GetOptions(source: Source.server));
    final medicines = results[0].docs.map(MedicineModel.fromDoc).toList();
    final meals = results[1].docs.map(MealModel.fromDoc).toList();
    final logs = results[2].docs.map(LogModel.fromDoc).toList();
    await onData?.call(medicines, meals, logs);
    await check(
      family: family,
      me: meSnap.exists ? MemberModel.fromDoc(meSnap) : null,
      medicines: medicines,
      meals: meals,
      logs: logs,
    );
  }

  /// Records slots that just became missed, then shows what's new. [logs]
  /// must cover today, and yesterday too while its late doses still count
  /// (see [AlertPlanner.daysToCheck]).
  Future<void> check({
    required FamilyModel family,
    required MemberModel? me,
    required List<MedicineModel> medicines,
    required List<MealModel> meals,
    required List<LogModel> logs,
  }) async {
    final now = family.now;
    final dateKey = TimeUtils.dateKey(now);
    final days = AlertPlanner.daysToCheck(now, family.graceMinutes);
    final keys = {for (final (day, _) in days) TimeUtils.dateKey(day)};
    final current = logs.where((l) => keys.contains(l.dateKey)).toList();

    // 1. Missed slots. Any phone may record them; a transaction makes sure
    //    only the first one does, so the family gets a single alert.
    for (final (day, nowMinutes) in days) {
      final key = TimeUtils.dateKey(day);
      final missed = AlertPlanner.findMissed(
        medicines: medicines,
        meals: meals,
        logs: current,
        dateKey: key,
        nowMinutes: nowMinutes,
        graceMinutes: family.graceMinutes,
        slotInstant: (m) => TimeUtils.familyInstant(day, m, family.utcOffsetMinutes, family.timeZone),
        since: family.createdAt,
      );
      for (final s in missed) {
        final log = await _recordMissed(key, s);
        if (log != null) current.add(log);
      }
    }

    // 2. Alerts this phone hasn't shown yet.
    await prefs.reload();
    final stored = prefs.getStringList(StorageKeys.alertsSeen);
    var seen = stored?.toSet() ?? <String>{};
    if (stored == null) {
      // First run on this phone: start from what's already there instead
      // of announcing the whole day at once.
      seen.addAll(current.map(AlertPlanner.signature));
    } else {
      final alerts = AlertPlanner.plan(logs: current, seen: seen, myUid: uid, now: DateTime.now());
      for (final a in alerts) {
        if (me?.notify ?? true) {
          final (title, body) = alertText(a, family.patientName);
          await notifications.showFamilyUpdate(title, body, id: NotificationService.idFor(a.signatures.join('|')));
        }
        seen.addAll(a.signatures);
      }
    }
    // Pills running out: everyone hears, once a day, until someone refills.
    for (final m in AlertPlanner.lowStock(medicines: medicines, dateKey: dateKey, seen: seen)) {
      final sig = AlertPlanner.lowSignature(dateKey, m.id);
      if (me?.notify ?? true) {
        await notifications.showFamilyUpdate(
          'alert_low_title'.trParams({'name': m.name}),
          'alert_low_body'.trParams({'left': m.stockLabel ?? ''}),
          id: NotificationService.idFor(sig),
        );
      }
      seen.add(sig);
    }
    final yesterday = TimeUtils.dateKey(TimeUtils.dayBefore(now));
    seen = AlertPlanner.prune(seen, [dateKey, yesterday]);
    await prefs.setStringList(StorageKeys.alertsSeen, seen.toList());
  }

  /// Writes the "missed" entry unless the slot already has one (taken,
  /// skipped, or recorded by another phone). Returns it if this phone wrote it.
  Future<LogModel?> _recordMissed(String dateKey, MissedSlot s) async {
    final ref = _family.collection(Col.logs).doc(s.logId(dateKey));
    try {
      return await db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) return null;
        tx.set(ref, {
          'dateKey': dateKey,
          'type': s.type.name,
          'refId': s.refId,
          'refName': s.refName,
          'detail': s.detail,
          'slotMinutes': s.slotMinutes,
          'status': LogStatus.missed.name,
          'at': FieldValue.serverTimestamp(),
          'byUid': systemUid,
          'byName': AppConstants.appName,
        });
        return LogModel(
          id: ref.id,
          dateKey: dateKey,
          type: s.type,
          refId: s.refId,
          refName: s.refName,
          detail: s.detail,
          slotMinutes: s.slotMinutes,
          status: LogStatus.missed,
          at: DateTime.now(),
          byUid: systemUid,
        );
      });
    } catch (e) {
      // Offline: another phone (or this one, later) will record it.
      debugPrint('Could not record missed ${ref.id}: $e');
      return null;
    }
  }

  /// `byUid` of entries the app wrote by itself.
  static const systemUid = 'system';

  /// Title and body in the current language (Get.locale).
  static (String, String) alertText(PlannedAlert a, String patient) {
    final l = a.logs.first;
    final isMeal = l.type == LogType.meal;
    final at = TimeUtils.format(l.slotMinutes);
    final by = l.byName != null && l.byName != patient ? 'alert_marked_by'.trParams({'name': l.byName!}) : '';
    switch (a.kind) {
      case AlertKind.taken:
        final what = !isMeal && l.detail != null ? '${l.refName} ${l.detail}' : l.refName;
        return (
          (isMeal ? 'alert_ate' : 'alert_took').trParams({'patient': patient, 'name': l.refName}),
          '$what · $at${a.late ? 'alert_late'.tr : ''}$by',
        );
      case AlertKind.skipped:
        return ('alert_skipped'.trParams({'patient': patient, 'name': l.refName}), '$at$by');
      case AlertKind.missed:
        final list = a.logs.map((x) => '${x.refName} (${TimeUtils.format(x.slotMinutes)})').join(', ');
        final title = a.logs.length == 1
            ? (isMeal ? 'alert_missed_meal' : 'alert_missed_med').trParams({'patient': patient, 'name': l.refName})
            : L10n.tr('alert_missed_many', {'patient': patient, 'n': a.logs.length});
        return (title, 'alert_missed_body'.trParams({'list': list}));
    }
  }
}
