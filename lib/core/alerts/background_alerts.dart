import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../app/translations/app_translations.dart';
import '../../firebase_options.dart';
import '../constants/app_constants.dart';
import '../services/notification_service.dart';
import '../../data/models/member_model.dart';
import '../utils/time_utils.dart';
import 'alert_runner.dart';

/// The free replacement for server pushes: Android runs this about every
/// 15 minutes, even with the app closed. Android may stretch the gap when
/// the phone is idle to save battery, so alerts can come a little late.
class BackgroundAlerts {
  static const _task = 'family-check';

  /// Call once at startup, before [start].
  static Future<void> init() async {
    if (!Platform.isAndroid) return;
    await Workmanager().initialize(alertsDispatcher);
  }

  /// Start the periodic check (no-op if it's already scheduled).
  static Future<void> start() async {
    if (!Platform.isAndroid) return;
    await Workmanager().registerPeriodicTask(
      _task,
      _task,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  /// Stop it, e.g. when this phone leaves the family.
  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    await Workmanager().cancelByUniqueName(_task);
  }
}

@pragma('vm:entry-point')
void alertsDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      await runBackgroundCheck();
    } catch (e) {
      debugPrint('Background family check failed: $e');
    }
    // Always "success": a failed run simply waits for the next one.
    return true;
  });
}

/// One background check, in its own isolate: nothing from the running app
/// (GetX services, translations) exists here, so set up what's needed.
Future<void> runBackgroundCheck() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final familyId = prefs.getString(StorageKeys.familyId);
  final user = FirebaseAuth.instance.currentUser;
  if (familyId == null || user == null) return;

  // Same language choice as the app: saved, else the phone's.
  final code = prefs.getString(StorageKeys.language) ?? PlatformDispatcher.instance.locale.languageCode;
  Get.addTranslations(AppTranslations().keys);
  Get.locale = AppTranslations.fromCode(code);
  await initializeDateFormatting();

  final notifications = await NotificationService().init();
  // On the patient's phone, rebuild the reminders once a day: medicine
  // courses schedule a few weeks ahead, and a course may have ended.
  final today = TimeUtils.dateKey(DateTime.now());
  final refreshReminders =
      prefs.getString(StorageKeys.role) == MemberRole.patient.name &&
      (prefs.getBool(StorageKeys.remindersEnabled) ?? true) &&
      prefs.getString(StorageKeys.remindersDay) != today;
  await AlertRunner(
    db: FirebaseFirestore.instance,
    prefs: prefs,
    notifications: notifications,
    familyId: familyId,
    uid: user.uid,
  ).runFromServer(
    onData: refreshReminders
        ? (medicines, meals) async {
            await notifications.rescheduleAll(medicines: medicines, meals: meals);
            await prefs.setString(StorageKeys.remindersDay, today);
          }
        : null,
  );
}
