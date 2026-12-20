import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/theme/app_theme.dart';
import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../alerts/reminder_actions.dart';
import '../constants/app_constants.dart';
import '../utils/time_utils.dart';
import '../utils/zones.dart';

/// Local, offline reminders on the patient's phone ("Time for Metformin"),
/// plus family alerts, which each phone works out itself (see AlertRunner).
///
/// Reminders repeat daily via `matchDateTimeComponents: time`, so they keep
/// firing without the app or the network. They're rebuilt from scratch
/// whenever the medicine list or meal times change.
class NotificationService extends GetxService {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<NotificationService> init() async {
    await Zones.init();
    // Reminders follow the phone's real timezone, so they keep their clock
    // time when daylight saving starts or ends.
    final zone = Zones.find(Zones.deviceZone);
    final offset = DateTime.now().timeZoneOffset;
    if (zone != null) {
      tz.setLocalLocation(zone);
    } else if (offset.inMinutes % 60 == 0) {
      // Couldn't read the zone: approximate it from the current offset.
      // Etc/GMT signs are inverted (Etc/GMT-6 is UTC+6).
      final h = offset.inHours;
      final name = h == 0 ? 'Etc/UTC' : 'Etc/GMT${h > 0 ? '-' : '+'}${h.abs()}';
      tz.setLocalLocation(tz.getLocation(name));
    } else {
      // Half-hour zones (e.g. India): find any zone with this exact offset.
      for (final l in tz.timeZoneDatabase.locations.values) {
        if (l.currentTimeZone.offset == offset) {
          tz.setLocalLocation(l);
          break;
        }
      }
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      // The "Taken" / "Ate" button on a reminder. With the app closed,
      // Android runs the background handler in a fresh isolate.
      onDidReceiveNotificationResponse: recordReminderAction,
      onDidReceiveBackgroundNotificationResponse: onReminderActionInBackground,
    );

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.reminderChannelId,
        AppConstants.reminderChannelName,
        description: 'Reminds the patient to take medicine and eat',
        importance: Importance.max,
      ),
    );
    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.familyChannelId,
        AppConstants.familyChannelName,
        description: 'Updates when the patient takes or misses medicine or meals',
        importance: Importance.high,
      ),
    );
    return this;
  }

  /// Notification permission (Android 13+ / iOS). Exact alarms are asked
  /// for separately, only on the patient's phone, where they matter.
  Future<void> requestPermission() async {
    if (Platform.isAndroid) {
      await _android?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  Future<void> requestExactAlarms() async {
    if (!Platform.isAndroid) return;
    final can = await _android?.canScheduleExactNotifications() ?? true;
    if (!can) await _android?.requestExactAlarmsPermission();
  }

  Future<void> rescheduleAll({required List<MedicineModel> medicines, required List<MealModel> meals}) async {
    // Pending alarms only: alerts already on screen stay there.
    await _plugin.cancelAllPendingNotifications();
    final canExact = Platform.isAndroid ? await _android?.canScheduleExactNotifications() ?? false : true;
    final mode = canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;

    // This runs on the patient's phone, so its own date is the patient's.
    final today = TimeUtils.dateKey(DateTime.now());
    for (final m in medicines.where((m) => m.active && !m.isFinished(today))) {
      final title = 'notif_time_for'.trParams({'name': m.name});
      final body = [m.subtitle, if (m.notes?.isNotEmpty ?? false) m.notes!].where((s) => s.isNotEmpty).join(' — ');
      final first = m.startsLater(today) ? m.startDate! : today;
      String payload(int t) => ReminderPayload(
        type: LogType.medicine,
        refId: m.id,
        name: m.name,
        detail: m.subtitle.isEmpty ? null : m.subtitle,
        slotMinutes: t,
      ).encode();
      final action = 'notif_action_taken'.tr;
      for (final t in m.times) {
        if (m.endDate == null) {
          // No end: one repeating alarm, first ringing on the start day.
          await _scheduleDaily(
            id: idFor('med:${m.id}:$t'),
            minutes: t,
            title: title,
            body: body,
            mode: mode,
            from: first,
            payload: payload(t),
            action: action,
          );
          continue;
        }
        // A course: one alarm per day, so they stop on the end date. Long
        // courses get the next [_courseWindow] days; the app and the
        // background check reschedule daily, so the window keeps moving.
        var day = TimeUtils.parseDateKey(first);
        final end = TimeUtils.parseDateKey(m.endDate!);
        for (var i = 0; i < _courseWindow && !day.isAfter(end); i++) {
          final key = TimeUtils.dateKey(day);
          await _scheduleOnce(
            id: idFor('med:${m.id}:$t:$key'),
            day: day,
            minutes: t,
            title: title,
            body: body,
            mode: mode,
            payload: payload(t),
            action: action,
          );
          day = DateTime(day.year, day.month, day.day + 1);
        }
      }
    }
    for (final meal in meals) {
      await _scheduleDaily(
        id: idFor('meal:${meal.id}'),
        minutes: meal.timeMinutes,
        title: 'notif_meal_time'.trParams({'name': meal.name}),
        body: 'notif_meal_body'.tr,
        mode: mode,
        payload: ReminderPayload(
          type: LogType.meal,
          refId: meal.id,
          name: meal.name,
          slotMinutes: meal.timeMinutes,
        ).encode(),
        action: 'notif_action_ate'.tr,
      );
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  /// A family alert ("Mom took Metformin"). The same [id] replaces the
  /// earlier notification, so an alert shown twice appears once.
  /// [timeout] hides it again by itself (Android), for short confirmations.
  Future<void> showFamilyUpdate(String? title, String? body, {required int id, Duration? timeout}) => _plugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        AppConstants.familyChannelId,
        AppConstants.familyChannelName,
        icon: '@drawable/ic_notification',
        color: BrandColors.teal,
        importance: Importance.high,
        priority: Priority.high,
        timeoutAfter: timeout?.inMilliseconds,
      ),
      iOS: const DarwinNotificationDetails(),
    ),
  );

  /// Days of a course scheduled ahead (Android allows ~500 alarms in all).
  static const _courseWindow = 21;

  Future<void> _scheduleDaily({
    required int id,
    required int minutes,
    required String title,
    required String body,
    required AndroidScheduleMode mode,
    String? from,
    required String payload,
    required String action,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    final t = TimeUtils.fromMinutes(minutes);
    final start = from == null ? now : TimeUtils.parseDateKey(from);
    var when = tz.TZDateTime(tz.local, start.year, start.month, start.day, t.hour, t.minute);
    while (!when.isAfter(now)) {
      when = tz.TZDateTime(tz.local, when.year, when.month, when.day + 1, t.hour, t.minute);
    }
    await _schedule(
      id: id,
      when: when,
      title: title,
      body: body,
      mode: mode,
      repeatDaily: true,
      payload: payload,
      action: action,
    );
  }

  Future<void> _scheduleOnce({
    required int id,
    required DateTime day,
    required int minutes,
    required String title,
    required String body,
    required AndroidScheduleMode mode,
    required String payload,
    required String action,
  }) async {
    final t = TimeUtils.fromMinutes(minutes);
    final when = tz.TZDateTime(tz.local, day.year, day.month, day.day, t.hour, t.minute);
    if (!when.isAfter(tz.TZDateTime.now(tz.local))) return;
    await _schedule(
      id: id,
      when: when,
      title: title,
      body: body,
      mode: mode,
      repeatDaily: false,
      payload: payload,
      action: action,
    );
  }

  Future<void> _schedule({
    required int id,
    required tz.TZDateTime when,
    required String title,
    required String body,
    required AndroidScheduleMode mode,
    required bool repeatDaily,
    required String payload,
    required String action,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: when,
        title: title,
        body: body,
        androidScheduleMode: mode,
        matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
        payload: payload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            AppConstants.reminderChannelId,
            AppConstants.reminderChannelName,
            icon: '@drawable/ic_notification',
            color: BrandColors.teal,
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.reminder,
            actions: [AndroidNotificationAction(ReminderPayload.takenAction, action)],
          ),
          iOS: const DarwinNotificationDetails(interruptionLevel: InterruptionLevel.timeSensitive),
        ),
      );
    } catch (e) {
      debugPrint('Failed to schedule reminder $id: $e');
    }
  }

  /// Stable 31-bit id from a string key (Dart's String.hashCode is not
  /// guaranteed stable across runs, so use FNV-1a).
  static int idFor(String key) {
    var h = 0x811c9dc5;
    for (final c in key.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h & 0x7FFFFFFF;
  }
}
