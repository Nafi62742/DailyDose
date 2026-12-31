import 'dart:convert';

import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../utils/time_utils.dart';

/// What a reminder is about, carried in the notification so its buttons can
/// record or put off the right dose or meal without opening the app.
class ReminderPayload {
  static const takenAction = 'taken';
  static const snoozeAction = 'snooze';

  final LogType type;
  final String refId;
  final String name;
  final String? detail;

  /// The notification's text, to show the reminder again.
  final String? body;
  final int slotMinutes;

  /// Rings every day by one repeating alarm (no end date).
  final bool daily;

  const ReminderPayload({
    required this.type,
    required this.refId,
    required this.name,
    required this.slotMinutes,
    this.detail,
    this.body,
    this.daily = true,
  });

  factory ReminderPayload.medicine(MedicineModel m, int slot) => ReminderPayload(
    type: LogType.medicine,
    refId: m.id,
    name: m.name,
    detail: m.subtitle.isEmpty ? null : m.subtitle,
    body: [m.subtitle, m.notes ?? ''].where((s) => s.isNotEmpty).join(' — '),
    slotMinutes: slot,
    daily: m.endDate == null,
  );

  factory ReminderPayload.meal(MealModel m) =>
      ReminderPayload(type: LogType.meal, refId: m.id, name: m.name, slotMinutes: m.timeMinutes);

  String encode() => jsonEncode({
    'type': type.name,
    'refId': refId,
    'name': name,
    'detail': detail,
    'body': body,
    'slot': slotMinutes,
    'daily': daily,
  });

  static ReminderPayload? decode(String? s) {
    if (s == null) return null;
    try {
      final d = jsonDecode(s) as Map<String, dynamic>;
      return ReminderPayload(
        type: LogType.parse(d['type'] as String?),
        refId: d['refId'] as String,
        name: d['name'] as String? ?? '',
        detail: d['detail'] as String?,
        body: d['body'] as String?,
        slotMinutes: (d['slot'] as num).toInt(),
        // Alarms set by an older version don't say; leave theirs alone.
        daily: d['daily'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  /// The day a tap belongs to: a 11:30 PM dose tapped at 12:10 AM is
  /// yesterday's, not tomorrow's.
  static String dayFor(DateTime familyNow, int slotMinutes) {
    final nowMinutes = familyNow.hour * 60 + familyNow.minute;
    return TimeUtils.dateKey(slotMinutes > nowMinutes + 60 ? TimeUtils.dayBefore(familyNow) : familyNow);
  }

  String logId(String day) => LogModel.docId(day, type, refId, slotMinutes);

  /// Key of the main reminder: one per time, or one per day for a course.
  String mainKey(String day) {
    if (type == LogType.meal) return 'meal:$refId';
    return daily ? 'med:$refId:$slotMinutes' : 'med:$refId:$slotMinutes:$day';
  }

  String repeatKey(String day, int n) => 'repeat:${logId(day)}:$n';
  String snoozeKey(String day) => 'snooze:${logId(day)}';

  /// Everything that may still ring for this dose on [day], apart from a
  /// repeating main alarm, which also covers the days after.
  List<String> keysFor(String day) => [
    if (!daily) mainKey(day),
    for (var n = 0; n < ReminderPlanner.repeatAfter.length; n++) repeatKey(day, n),
    snoozeKey(day),
  ];
}

enum ReminderKind { main, repeat, snooze }

/// One alarm to set. [at] is wall-clock time on the patient's phone.
class PlannedReminder {
  final String key;
  final DateTime at;
  final bool everyDay;
  final ReminderKind kind;
  final ReminderPayload payload;

  const PlannedReminder({
    required this.key,
    required this.at,
    required this.payload,
    this.kind = ReminderKind.main,
    this.everyDay = false,
  });
}

/// A dose the patient put off, kept so rebuilding the alarms doesn't lose it.
class Snooze {
  final ReminderPayload payload;
  final String day;
  final DateTime at;
  const Snooze(this.payload, this.day, this.at);

  String encode() => jsonEncode({'payload': payload.encode(), 'day': day, 'at': at.millisecondsSinceEpoch});

  static Snooze? decode(String s) {
    try {
      final d = jsonDecode(s) as Map<String, dynamic>;
      final p = ReminderPayload.decode(d['payload'] as String?);
      return p == null
          ? null
          : Snooze(p, d['day'] as String, DateTime.fromMillisecondsSinceEpoch((d['at'] as num).toInt()));
    } catch (_) {
      return null;
    }
  }
}

/// Works out every alarm the patient's phone should have. Pure, so it is
/// unit-tested; NotificationService sets the result.
///
/// The main reminders with no end date are repeating alarms: they ring even
/// if the app isn't opened for months. Repeats ("Still to take") can't be, as
/// they must stop once the dose is marked, so they are set for the next
/// [repeatDays] days and renewed whenever the alarms are rebuilt.
abstract class ReminderPlanner {
  /// Minutes after a medicine's time it rings again if it isn't marked.
  static const repeatAfter = [10, 20];
  static const repeatDays = 3;
  static const snoozeFor = Duration(minutes: 10);

  /// Days of a course set ahead (Android allows about 500 alarms in all).
  static const courseWindow = 21;

  /// [done] holds the log ids of doses already taken or skipped: they don't
  /// ring any more, even when they were marked before their time.
  static List<PlannedReminder> plan({
    required List<MedicineModel> medicines,
    required List<MealModel> meals,
    required DateTime now,
    Set<String> done = const {},
    List<Snooze> snoozes = const [],
    bool repeat = true,
  }) {
    final out = <PlannedReminder>[];
    final today = TimeUtils.dateKey(now);

    DateTime at(DateTime day, int minutes) => DateTime(day.year, day.month, day.day, 0, minutes);
    DateTime plusDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

    void everyDay(ReminderPayload p, DateTime first) {
      var day = first;
      while (!at(day, p.slotMinutes).isAfter(now) || done.contains(p.logId(TimeUtils.dateKey(day)))) {
        day = plusDays(day, 1);
      }
      out.add(PlannedReminder(key: p.mainKey(''), at: at(day, p.slotMinutes), everyDay: true, payload: p));
    }

    for (final m in medicines.where((m) => m.isCurrent(today))) {
      final first = TimeUtils.parseDateKey(m.startsLater(today) ? m.startDate! : today);
      for (final t in m.times) {
        final p = ReminderPayload.medicine(m, t);
        if (p.daily) {
          everyDay(p, first);
        } else {
          for (var i = 0; i < courseWindow; i++) {
            final day = plusDays(first, i), key = TimeUtils.dateKey(day);
            if (!m.runsOn(key)) break;
            if (done.contains(p.logId(key)) || !at(day, t).isAfter(now)) continue;
            out.add(PlannedReminder(key: p.mainKey(key), at: at(day, t), payload: p));
          }
        }
        if (!repeat) continue;
        // From yesterday: a dose just before midnight repeats after it.
        for (var i = -1; i < repeatDays; i++) {
          final day = plusDays(now, i), key = TimeUtils.dateKey(day);
          if (!m.runsOn(key) || done.contains(p.logId(key))) continue;
          // Added after that dose's time, so it was never due.
          if (m.createdAt?.isAfter(at(day, t)) ?? false) continue;
          // Put off by the patient: the snooze rings instead.
          if (snoozes.any((s) => s.payload.logId(s.day) == p.logId(key))) continue;
          for (final (n, after) in repeatAfter.indexed) {
            final when = at(day, t + after);
            if (when.isAfter(now)) {
              out.add(PlannedReminder(key: p.repeatKey(key, n), at: when, payload: p, kind: ReminderKind.repeat));
            }
          }
        }
      }
    }
    for (final meal in meals) {
      everyDay(ReminderPayload.meal(meal), DateTime(now.year, now.month, now.day));
    }
    for (final s in snoozes) {
      final p = s.payload;
      final current = p.type == LogType.meal
          ? meals.any((m) => m.id == p.refId)
          : medicines.any((m) => m.id == p.refId && m.isCurrent(today));
      if (!current || done.contains(p.logId(s.day)) || !s.at.isAfter(now)) continue;
      out.add(PlannedReminder(key: p.snoozeKey(s.day), at: s.at, payload: p, kind: ReminderKind.snooze));
    }
    return out;
  }

  /// Log ids that need no more reminding.
  static Set<String> doneIds(Iterable<LogModel> logs) => {
    for (final l in logs)
      if (l.status != LogStatus.missed) l.id,
  };
}
