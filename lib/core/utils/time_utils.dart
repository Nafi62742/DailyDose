import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import 'l10n.dart';
import 'zones.dart';

/// Helpers for the minutes-since-midnight ints the app stores for every
/// scheduled time, and for the `yyyy-MM-dd` day keys logs are grouped by.
class TimeUtils {
  static int toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  static TimeOfDay fromMinutes(int m) => TimeOfDay(hour: (m ~/ 60) % 24, minute: m % 60);

  static String format(int minutes) {
    final t = fromMinutes(minutes);
    return DateFormat.jm(L10n.intlLocale).format(DateTime(2000, 1, 1, t.hour, t.minute));
  }

  static String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static DateTime parseDateKey(String key) => DateFormat('yyyy-MM-dd').parse(key);

  /// The calendar day before [d]. Not "24 hours ago", which lands on the
  /// wrong day when clocks change.
  static DateTime dayBefore(DateTime d) => DateTime(d.year, d.month, d.day - 1);

  /// "27 Dec" for a `yyyy-MM-dd` key.
  static String shortDate(String key) => DateFormat('d MMM', L10n.intlLocale).format(parseDateKey(key));

  static String friendlyDay(String key, DateTime today) {
    final d = parseDateKey(key);
    final t = DateTime(today.year, today.month, today.day);
    final diff = t.difference(d).inDays;
    if (diff == 0) return 'today'.tr;
    if (diff == 1) return 'yesterday'.tr;
    return DateFormat('EEE, d MMM', L10n.intlLocale).format(d);
  }

  static String clock(DateTime d) => DateFormat.jm(L10n.intlLocale).format(d);

  static String longDate(DateTime d) => DateFormat('EEEE, d MMMM', L10n.intlLocale).format(d);

  /// The wall-clock time in the patient's timezone. Every device in the
  /// family uses this (not its own local time) to decide what "today" is,
  /// so a son abroad sees the same day's checklist as his mother.
  ///
  /// [zone] is the patient's real timezone and follows daylight saving;
  /// [utcOffsetMinutes] is the fallback for families set up before it.
  static DateTime familyNow(int? utcOffsetMinutes, [String? zone]) {
    final loc = Zones.find(zone);
    if (loc != null) {
      final t = tz.TZDateTime.now(loc);
      return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
    }
    if (utcOffsetMinutes == null) return DateTime.now();
    final utc = DateTime.now().toUtc().add(Duration(minutes: utcOffsetMinutes));
    // Re-wrap as a "local" DateTime with the same wall-clock fields.
    return DateTime(utc.year, utc.month, utc.day, utc.hour, utc.minute, utc.second);
  }

  /// The real moment of [minutes] past midnight on the day of [familyDay]
  /// (a [familyNow] value), in the patient's timezone.
  static DateTime familyInstant(DateTime familyDay, int minutes, int? utcOffsetMinutes, [String? zone]) {
    final loc = Zones.find(zone);
    if (loc != null) {
      return tz.TZDateTime(loc, familyDay.year, familyDay.month, familyDay.day, minutes ~/ 60, minutes % 60);
    }
    if (utcOffsetMinutes == null) {
      return DateTime(familyDay.year, familyDay.month, familyDay.day).add(Duration(minutes: minutes));
    }
    return DateTime.utc(
      familyDay.year,
      familyDay.month,
      familyDay.day,
    ).add(Duration(minutes: minutes - utcOffsetMinutes));
  }
}
