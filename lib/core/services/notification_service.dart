import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/theme/app_theme.dart';
import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../alerts/reminder_actions.dart';
import '../alerts/reminder_planner.dart';
import '../constants/app_constants.dart';
import '../utils/time_utils.dart';
import '../utils/zones.dart';

/// Local, offline reminders on the patient's phone ("Time for Metformin"),
/// plus family alerts, which each phone works out itself (see AlertRunner).
///
/// [ReminderPlanner] decides which alarms there should be; this sets them.
/// They fire without the app or the network, and are rebuilt from scratch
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

  /// Changes to the alarms run one after another, so a rebuild and a dose
  /// marked at the same moment can't undo each other.
  Future<void> _queue = Future.value();
  Future<void> _inTurn(Future<void> Function() change) {
    final next = _queue.then((_) => change());
    _queue = next.catchError((Object e) => debugPrint('Changing reminders failed: $e'));
    return _queue;
  }

  /// Sets every alarm again from scratch. [done]: see [ReminderPlanner.plan].
  Future<void> rescheduleAll({
    required List<MedicineModel> medicines,
    required List<MealModel> meals,
    Set<String> done = const {},
  }) {
    // Copies: the lists are live, and this may wait its turn.
    final meds = [...medicines], food = [...meals];
    return _inTurn(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      // Pending alarms only: alerts already on screen stay there.
      await _plugin.cancelAllPendingNotifications();
      // Doses unmarked since then may ring again.
      await prefs.setStringList(StorageKeys.clearedDoses, [..._cleared(prefs).where(done.contains)]);
      final mode = await _mode();
      // This runs on the patient's phone, so its own clock is the patient's.
      final planned = ReminderPlanner.plan(
        medicines: meds,
        meals: food,
        now: DateTime.now(),
        done: done,
        snoozes: _snoozes(prefs),
        repeat: prefs.getBool(StorageKeys.repeatReminders) ?? true,
      );
      for (final r in planned) {
        await _set(r, mode);
      }
    });
  }

  /// A dose was taken or skipped: takes its reminder off the screen and stops
  /// the ones still to come that day. Does nothing if that was done before.
  /// [keepDaily] is false when the medicine isn't taken at this time any more.
  Future<void> clearDose(ReminderPayload p, String day, {bool keepDaily = true}) => _inTurn(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final cleared = _cleared(prefs);
    if (cleared.contains(p.logId(day))) return;
    await prefs.setStringList(StorageKeys.clearedDoses, [...cleared, p.logId(day)]);
    await _saveSnoozes(prefs, _snoozes(prefs).where((s) => s.payload.logId(s.day) != p.logId(day)));
    for (final key in p.keysFor(day)) {
      await _plugin.cancel(id: idFor(key));
    }
    if (!p.daily) return;
    await _plugin.cancel(id: idFor(p.mainKey(day)));
    if (!keepDaily || !(prefs.getBool(StorageKeys.remindersEnabled) ?? true)) return;
    // Cancelling a repeating alarm stops every day, so set it again at once,
    // starting after [day].
    final now = DateTime.now();
    final date = TimeUtils.parseDateKey(day);
    var at = DateTime(date.year, date.month, date.day + 1, 0, p.slotMinutes);
    while (!at.isAfter(now)) {
      at = DateTime(at.year, at.month, at.day + 1, at.hour, at.minute);
    }
    await _set(PlannedReminder(key: p.mainKey(day), at: at, everyDay: true, payload: p), await _mode());
  });

  /// The "Later" button: rings again in [ReminderPlanner.snoozeFor], instead
  /// of the dose's own repeats.
  Future<void> snooze(ReminderPayload p, String day) => _inTurn(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final s = Snooze(p, day, DateTime.now().add(ReminderPlanner.snoozeFor));
    await _saveSnoozes(prefs, [..._snoozes(prefs).where((o) => o.payload.logId(o.day) != p.logId(day)), s]);
    for (var n = 0; n < ReminderPlanner.repeatAfter.length; n++) {
      await _plugin.cancel(id: idFor(p.repeatKey(day, n)));
    }
    await _set(PlannedReminder(key: p.snoozeKey(day), at: s.at, payload: p, kind: ReminderKind.snooze), await _mode());
  });

  /// Stops the reminders of every dose in [logs] that is taken or skipped,
  /// for marks made in the app or on another phone.
  Future<void> clearMarked({
    required List<LogModel> logs,
    required List<MedicineModel> medicines,
    required List<MealModel> meals,
  }) async {
    final today = TimeUtils.dateKey(DateTime.now());
    for (final l in logs.where((l) => l.status != LogStatus.missed)) {
      final meal = l.type == LogType.meal ? meals.where((m) => m.id == l.refId).firstOrNull : null;
      final med = l.type == LogType.medicine ? medicines.where((m) => m.id == l.refId).firstOrNull : null;
      final payload = med != null
          ? ReminderPayload.medicine(med, l.slotMinutes)
          : ReminderPayload(type: l.type, refId: l.refId, name: l.refName, slotMinutes: l.slotMinutes);
      final still =
          meal?.timeMinutes == l.slotMinutes ||
          (med != null && med.isCurrent(today) && med.times.contains(l.slotMinutes));
      // A meal has one alarm whatever its time: don't stop it for an old time.
      if (l.type == LogType.meal && !still) continue;
      await clearDose(payload, l.dateKey, keepDaily: still);
    }
  }

  static List<String> _cleared(SharedPreferences prefs) => prefs.getStringList(StorageKeys.clearedDoses) ?? const [];

  /// Doses put off and not rung yet.
  static List<Snooze> _snoozes(SharedPreferences prefs) => [
    for (final s in prefs.getStringList(StorageKeys.snoozes) ?? const <String>[])
      if (Snooze.decode(s) case final snooze? when snooze.at.isAfter(DateTime.now())) snooze,
  ];

  static Future<void> _saveSnoozes(SharedPreferences prefs, Iterable<Snooze> all) =>
      prefs.setStringList(StorageKeys.snoozes, [for (final s in all) s.encode()]);

  Future<AndroidScheduleMode> _mode() async {
    final exact = !Platform.isAndroid || (await _android?.canScheduleExactNotifications() ?? false);
    return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> cancelAll() => _inTurn(() => _plugin.cancelAll());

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

  Future<void> _set(PlannedReminder r, AndroidScheduleMode mode) async {
    final p = r.payload;
    final meal = p.type == LogType.meal;
    final title = r.kind == ReminderKind.main
        ? (meal ? 'notif_meal_time' : 'notif_time_for')
        : (meal ? 'notif_meal_time' : 'notif_still');
    final at = r.at;
    try {
      await _plugin.zonedSchedule(
        id: idFor(r.key),
        scheduledDate: tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute, at.second),
        title: title.trParams({'name': p.name}),
        body: meal ? 'notif_meal_body'.tr : p.body,
        androidScheduleMode: mode,
        matchDateTimeComponents: r.everyDay ? DateTimeComponents.time : null,
        payload: p.encode(),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            AppConstants.reminderChannelId,
            AppConstants.reminderChannelName,
            icon: '@drawable/ic_notification',
            color: BrandColors.teal,
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.reminder,
            actions: [
              AndroidNotificationAction(
                ReminderPayload.takenAction,
                (meal ? 'notif_action_ate' : 'notif_action_taken').tr,
              ),
              AndroidNotificationAction(ReminderPayload.snoozeAction, 'notif_action_later'.tr),
            ],
          ),
          iOS: const DarwinNotificationDetails(interruptionLevel: InterruptionLevel.timeSensitive),
        ),
      );
    } catch (e) {
      debugPrint('Failed to schedule reminder ${r.key}: $e');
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
