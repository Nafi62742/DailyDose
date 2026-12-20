import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/translations/app_translations.dart';
import '../../data/models/family_model.dart';
import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../../data/repositories/log_repository.dart';
import '../../firebase_options.dart';
import '../constants/app_constants.dart';
import '../services/notification_service.dart';
import '../utils/time_utils.dart';

/// What a reminder is about, carried in the notification so its button can
/// record the right dose or meal without opening the app.
class ReminderPayload {
  static const takenAction = 'taken';

  final LogType type;
  final String refId;
  final String name;
  final String? detail;
  final int slotMinutes;

  const ReminderPayload({
    required this.type,
    required this.refId,
    required this.name,
    required this.slotMinutes,
    this.detail,
  });

  String encode() =>
      jsonEncode({'type': type.name, 'refId': refId, 'name': name, 'detail': detail, 'slot': slotMinutes});

  static ReminderPayload? decode(String? s) {
    if (s == null) return null;
    try {
      final d = jsonDecode(s) as Map<String, dynamic>;
      return ReminderPayload(
        type: LogType.parse(d['type'] as String?),
        refId: d['refId'] as String,
        name: d['name'] as String? ?? '',
        detail: d['detail'] as String?,
        slotMinutes: (d['slot'] as num).toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  /// The day a tap belongs to: a 11:30 PM dose tapped at 12:10 AM is
  /// yesterday's, not tomorrow's.
  static String dayFor(DateTime familyNow, int slotMinutes) {
    final nowMinutes = familyNow.hour * 60 + familyNow.minute;
    final day = slotMinutes > nowMinutes + 60 ? familyNow.subtract(const Duration(days: 1)) : familyNow;
    return TimeUtils.dateKey(day);
  }
}

/// Android calls this in a background isolate when the app isn't running.
@pragma('vm:entry-point')
void onReminderActionInBackground(NotificationResponse response) {
  unawaited(recordReminderAction(response));
}

/// Records "Taken" / "Ate" from a reminder's button, like tapping it on
/// the Today screen: same entry, same pill count change. Works offline too:
/// Firestore keeps the write and sends it when the phone is back online.
Future<void> recordReminderAction(NotificationResponse response) async {
  if (response.actionId != ReminderPayload.takenAction) return;
  final p = ReminderPayload.decode(response.payload);
  if (p == null) return;
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final fid = prefs.getString(StorageKeys.familyId);
    final user = FirebaseAuth.instance.currentUser;
    if (fid == null || user == null) return;

    final db = FirebaseFirestore.instance;
    final family = db.collection(Col.families).doc(fid);
    Future<DocumentSnapshot<Map<String, dynamic>>?> read(DocumentReference<Map<String, dynamic>> ref) async {
      try {
        return await ref.get().timeout(const Duration(seconds: 8));
      } catch (_) {
        // Offline with nothing cached: go on without it.
        return null;
      }
    }

    final familySnap = await read(family);
    final now = familySnap?.exists == true ? FamilyModel.fromDoc(familySnap!).now : DateTime.now();
    final dateKey = ReminderPayload.dayFor(now, p.slotMinutes);

    // The entry it replaces and the pill count, so taking it twice (here and
    // in the app) doesn't use up two pills.
    final logSnap = await read(
      family.collection(Col.logs).doc(LogModel.docId(dateKey, p.type, p.refId, p.slotMinutes)),
    );
    final previous = logSnap?.exists == true ? LogModel.fromDoc(logSnap!).status : null;
    var stockChange = 0.0;
    if (p.type == LogType.medicine) {
      final medSnap = await read(family.collection(Col.medicines).doc(p.refId));
      if (medSnap?.exists == true) {
        final m = MedicineModel.fromDoc(medSnap!);
        if (m.tracksStock) stockChange = m.stockChange(previous, LogStatus.taken);
      }
    }

    final write = LogRepository().mark(
      fid: fid,
      dateKey: dateKey,
      type: p.type,
      refId: p.refId,
      refName: p.name,
      detail: p.detail,
      slotMinutes: p.slotMinutes,
      status: LogStatus.taken,
      byUid: user.uid,
      byName: prefs.getString(StorageKeys.memberName) ?? '',
      stockChange: stockChange,
    );
    // Offline the write is saved on the phone at once but only "finishes"
    // after syncing, so don't wait for it forever.
    await write.timeout(const Duration(seconds: 10), onTimeout: () {});

    // A short "Done" note, so Mom knows the tap worked.
    await _setUpLanguage(prefs);
    final notifications = Get.isRegistered<NotificationService>()
        ? Get.find<NotificationService>()
        : await NotificationService().init();
    await notifications.showFamilyUpdate(
      (p.type == LogType.meal ? 'notif_marked_ate' : 'notif_marked_taken').trParams({'name': p.name}),
      null,
      id: NotificationService.idFor('done:${p.refId}:${p.slotMinutes}'),
      timeout: const Duration(seconds: 10),
    );
  } catch (e) {
    debugPrint('Reminder action failed: $e');
  }
}

/// Translations exist in the app's isolate; a background one sets them up.
Future<void> _setUpLanguage(SharedPreferences prefs) async {
  if (Get.translations.isNotEmpty) return;
  final code = prefs.getString(StorageKeys.language) ?? PlatformDispatcher.instance.locale.languageCode;
  Get.addTranslations(AppTranslations().keys);
  Get.locale = AppTranslations.fromCode(code);
  await initializeDateFormatting();
}
