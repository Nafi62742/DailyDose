import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Real timezones (like "Asia/Dhaka"), so times stay right when clocks
/// change for daylight saving. A fixed UTC offset would drift by an hour.
class Zones {
  /// This phone's timezone, once [init] has run (null if it couldn't tell).
  static String? deviceZone;

  static Future<void> init() async {
    if (!tz.timeZoneDatabase.isInitialized) tzdata.initializeTimeZones();
    try {
      deviceZone = (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      deviceZone = null;
    }
  }

  /// The zone called [name], or null if unknown (or not loaded, as in tests).
  static tz.Location? find(String? name) {
    if (name == null || !tz.timeZoneDatabase.isInitialized) return null;
    try {
      return tz.getLocation(name);
    } catch (_) {
      return null;
    }
  }
}
