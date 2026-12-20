import 'package:dailydose/core/utils/time_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('a real timezone follows daylight saving', () {
    // New York: UTC-5 in winter, UTC-4 in summer.
    final winter = TimeUtils.familyInstant(DateTime(2026, 1, 15), 8 * 60, null, 'America/New_York');
    final summer = TimeUtils.familyInstant(DateTime(2026, 7, 15), 8 * 60, null, 'America/New_York');
    expect(winter.toUtc(), DateTime.utc(2026, 1, 15, 13));
    expect(summer.toUtc(), DateTime.utc(2026, 7, 15, 12));
  });

  test('Dhaka is always UTC+6', () {
    final t = TimeUtils.familyInstant(DateTime(2026, 12, 20), 8 * 60, null, 'Asia/Dhaka');
    expect(t.toUtc(), DateTime.utc(2026, 12, 20, 2));
  });

  test('without a zone, the stored offset is used', () {
    final t = TimeUtils.familyInstant(DateTime(2026, 12, 20), 8 * 60, 360, null);
    expect(t.toUtc(), DateTime.utc(2026, 12, 20, 2));
  });

  test('an unknown zone falls back to the offset', () {
    final t = TimeUtils.familyInstant(DateTime(2026, 12, 20), 8 * 60, 360, 'Mars/Olympus');
    expect(t.toUtc(), DateTime.utc(2026, 12, 20, 2));
  });
}
