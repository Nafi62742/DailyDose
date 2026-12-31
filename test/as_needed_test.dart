import 'package:dailydose/core/utils/as_needed.dart';
import 'package:dailydose/core/utils/schedule_builder.dart';
import 'package:dailydose/data/models/grace.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:flutter_test/flutter_test.dart';

MedicineModel _med({int? gap = 240, double? stock}) =>
    MedicineModel(id: 'p', name: 'Pain', dosage: '', times: const [], asNeeded: true, minGapMinutes: gap, stock: stock);

LogModel _dose(DateTime at, {String day = '2026-05-02', LogStatus status = LogStatus.taken, bool scheduled = false}) =>
    LogModel(
      id: '$at',
      dateKey: day,
      type: LogType.medicine,
      refId: 'p',
      refName: 'Pain',
      slotMinutes: at.hour * 60 + at.minute,
      status: status,
      at: scheduled ? at : at.add(const Duration(hours: 5)),
      takenAt: scheduled ? null : at,
    );

const _grace30 = Grace(medicine: 30, meal: 30);

void main() {
  final now = DateTime(2026, 5, 2, 12);
  AsNeededState state(MedicineModel m, List<LogModel> logs) =>
      AsNeededState.of(m, logs, now: now, todayKey: '2026-05-02');

  test('waits for the gap after the newest dose', () {
    final s = state(_med(), [_dose(DateTime(2026, 5, 2, 3)), _dose(DateTime(2026, 5, 2, 9))]);
    expect(s.waitUntil, DateTime(2026, 5, 2, 13));
    expect(s.takenToday, 2);
  });

  test('exactly at the end of the gap there is nothing to wait for', () {
    expect(state(_med(), [_dose(DateTime(2026, 5, 2, 8))]).waitUntil, isNull);
    expect(state(_med(), [_dose(DateTime(2026, 5, 2, 8, 1))]).waitUntil, isNotNull);
  });

  test("yesterday's dose counts for the gap but not for today", () {
    final s = state(_med(gap: 24 * 60), [_dose(DateTime(2026, 5, 1, 22), day: '2026-05-01')]);
    expect(s.waitUntil, DateTime(2026, 5, 2, 22));
    expect(s.takenToday, 0);
  });

  test('no gap, no doses or a skipped one: nothing to wait for', () {
    expect(state(_med(gap: null), [_dose(DateTime(2026, 5, 2, 11))]).waitUntil, isNull);
    expect(state(_med(), []).last, isNull);
    expect(state(_med(), [_dose(DateTime(2026, 5, 2, 11), status: LogStatus.skipped)]).last, isNull);
  });

  test('a dose from when it was still a daily medicine counts too', () {
    expect(state(_med(), [_dose(DateTime(2026, 5, 2, 11), scheduled: true)]).waitUntil, DateTime(2026, 5, 2, 15));
  });

  test('runs low at the last three doses', () {
    expect(_med(stock: 4).isLow, isFalse);
    expect(_med(stock: 3).isLow, isTrue);
    expect(_med(stock: 3).daysLeft, isNull);
  });

  test("is never on the schedule, nor among last night's doses", () {
    expect(
      buildSchedule(medicines: [_med()], meals: const [], logs: const [], nowMinutes: 720, grace: _grace30),
      isEmpty,
    );
    final night = lastNightSlots(
      medicines: [_med()],
      meals: const [],
      logs: [_dose(DateTime(2026, 5, 1, 22), day: '2026-05-01')],
      now: DateTime(2026, 5, 2, 0, 30),
      midnight: DateTime(2026, 5, 2),
      grace: _grace30,
    );
    expect(night, isEmpty);
  });
}
