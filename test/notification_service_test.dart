import 'package:dailydose/app/translations/app_translations.dart';
import 'package:dailydose/core/alerts/reminder_planner.dart';
import 'package:dailydose/core/services/notification_service.dart';
import 'package:dailydose/core/utils/time_utils.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

/// Checks which alarms end up set on the phone, with Android's side faked.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final alarms = <int, Map<Object?, Object?>>{};

  // Due in about 12 hours, so nothing depends on when the test runs.
  final slot = (DateTime.now().hour * 60 + 720) % 1440;
  final med = MedicineModel(id: 'm', name: 'Pill', dosage: '5 mg', times: [slot]);
  final p = ReminderPayload.medicine(med, slot);
  final due = slot > DateTime.now().hour * 60 ? DateTime.now() : DateTime.now().add(const Duration(days: 1));
  final day = TimeUtils.dateKey(due);
  int id(String key) => NotificationService.idFor(key);

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    tzdata.initializeTimeZones();
    SharedPreferences.setMockInitialValues({});
    Get.addTranslations(AppTranslations().keys);
    Get.locale = AppTranslations.english;
    alarms.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      final a = c.arguments;
      switch (c.method) {
        case 'zonedSchedule':
          alarms[(a as Map)['id'] as int] = a;
        case 'cancel':
          alarms.remove((a as Map)['id']);
        case 'cancelAll' || 'cancelAllPendingNotifications':
          alarms.clear();
      }
      return null;
    });
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  DateTime ringsAt(String key) => DateTime.parse(alarms[id(key)]!['scheduledDateTime']! as String);

  test('a marked dose stops ringing that day, but still rings the next', () async {
    final n = NotificationService();
    await n.rescheduleAll(medicines: [med], meals: []);
    expect(alarms, contains(id(p.mainKey(day))));
    expect(alarms, contains(id(p.repeatKey(day, 0))));
    expect(TimeUtils.dateKey(ringsAt(p.mainKey(day))), day);

    await n.clearDose(p, day);
    expect(alarms, isNot(contains(id(p.repeatKey(day, 0)))));
    expect(alarms, isNot(contains(id(p.repeatKey(day, 1)))));
    final next = ringsAt(p.mainKey(day));
    expect(TimeUtils.dateKey(TimeUtils.dayBefore(next)), day);
    expect(alarms[id(p.mainKey(day))]!['matchDateTimeComponents'], isNotNull, reason: 'still every day');
  });

  test('clearing during a rebuild waits for it', () async {
    final n = NotificationService();
    final rebuild = n.rescheduleAll(medicines: [med], meals: []);
    await Future.wait([rebuild, n.clearDose(p, day)]);
    expect(alarms, isNot(contains(id(p.repeatKey(day, 0)))));
  });

  test('a stopped medicine is not set again by clearing its dose', () async {
    final n = NotificationService();
    await n.rescheduleAll(medicines: [med], meals: []);
    final log = LogModel(
      id: p.logId(day),
      dateKey: day,
      type: LogType.medicine,
      refId: 'm',
      refName: 'Pill',
      slotMinutes: slot,
      status: LogStatus.taken,
    );
    final stopped = MedicineModel(id: 'm', name: 'Pill', dosage: '', times: [slot], active: false);
    await n.clearMarked(logs: [log], medicines: [stopped], meals: []);
    expect(alarms, isNot(contains(id(p.mainKey(day)))));
  });

  test('"Later" rings in 10 minutes, and survives a rebuild', () async {
    final n = NotificationService();
    await n.rescheduleAll(medicines: [med], meals: []);
    await n.snooze(p, day);
    expect(alarms, contains(id(p.snoozeKey(day))));
    expect(alarms, isNot(contains(id(p.repeatKey(day, 0)))));
    await n.rescheduleAll(medicines: [med], meals: []);
    expect(alarms, contains(id(p.snoozeKey(day))));
    expect(alarms[id(p.snoozeKey(day))]!['title'], 'Still to take: Pill');
    await n.clearDose(p, day);
    expect(alarms, isNot(contains(id(p.snoozeKey(day)))));
  });
}
