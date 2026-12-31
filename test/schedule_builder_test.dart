import 'package:dailydose/core/utils/schedule_builder.dart';
import 'package:dailydose/core/utils/time_utils.dart';
import 'package:dailydose/data/models/grace.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/meal_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:dailydose/app/translations/app_translations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _grace30 = Grace(medicine: 30, meal: 30);

void main() {
  setUp(() {
    Get.addTranslations(AppTranslations().keys);
    Get.locale = AppTranslations.english;
  });

  const day = '2026-12-16';
  final metformin = MedicineModel(
    id: 'm1',
    name: 'Metformin',
    dosage: '500 mg',
    times: [8 * 60, 20 * 60],
    foodTiming: FoodTiming.after,
  );
  const breakfast = MealModel(id: 'b', name: 'Breakfast', timeMinutes: 8 * 60);

  LogModel log(LogType type, String ref, int slot, LogStatus status, {String name = 'x'}) => LogModel(
    id: LogModel.docId(day, type, ref, slot),
    dateKey: day,
    type: type,
    refId: ref,
    refName: name,
    slotMinutes: slot,
    status: status,
  );

  List<ScheduleSlot> build({List<LogModel> logs = const [], int? now, List<MedicineModel>? meds}) => buildSchedule(
    medicines: meds ?? [metformin],
    meals: const [breakfast],
    logs: logs,
    nowMinutes: now,
    grace: _grace30,
  );

  test('one slot per dose time plus meals, meal first at the same time', () {
    final slots = build(now: 7 * 60);
    expect(slots.map((s) => '${s.title}@${s.minutes}'), ['Breakfast@480', 'Metformin@480', 'Metformin@1200']);
    expect(slots[1].detail, '500 mg · After food');
  });

  test('upcoming → due → late as time passes', () {
    expect(build(now: 7 * 60).first.state, SlotState.upcoming);
    expect(build(now: 7 * 60 + 50).first.state, SlotState.due); // 10 min early
    expect(build(now: 8 * 60 + 30).first.state, SlotState.due); // end of grace
    expect(build(now: 8 * 60 + 31).first.state, SlotState.late);
  });

  test('logs decide the state regardless of time', () {
    final slots = build(
      now: 23 * 60,
      logs: [
        log(LogType.medicine, 'm1', 480, LogStatus.taken),
        log(LogType.meal, 'b', 480, LogStatus.skipped),
        log(LogType.medicine, 'm1', 1200, LogStatus.missed),
      ],
    );
    expect(slots.map((s) => s.state), [SlotState.skipped, SlotState.taken, SlotState.missed]);
    expect(slots.where((s) => s.isDone).length, 2);
    expect(slots.where((s) => s.needsAttention).length, 1);
  });

  test('inactive medicines are not scheduled', () {
    final stopped = MedicineModel(id: 'm2', name: 'Old', dosage: '', times: [600], active: false);
    expect(build(now: 0, meds: [stopped]).map((s) => s.title), ['Breakfast']);
  });

  test('logs for removed medicines still show (history stays truthful)', () {
    final slots = build(
      now: 0,
      meds: [],
      logs: [log(LogType.medicine, 'gone', 540, LogStatus.taken, name: 'Aspirin')],
    );
    expect(slots.map((s) => s.title), ['Breakfast', 'Aspirin']);
  });

  test('a past day with no entry counts as missed', () {
    expect(build(now: null).every((s) => s.state == SlotState.missed), isTrue);
  });

  test('time helpers', () {
    expect(TimeUtils.format(13 * 60 + 5).replaceAll('\u202f', ' '), '1:05 PM');
    expect(TimeUtils.dateKey(DateTime(2026, 3, 7)), '2026-03-07');
    expect(TimeUtils.friendlyDay('2026-12-15', DateTime(2026, 12, 16, 9)), 'Yesterday');
  });

  test('items group into morning / afternoon / evening / night', () {
    expect(DaySection.of(4 * 60), DaySection.morning);
    expect(DaySection.of(11 * 60 + 59), DaySection.morning);
    expect(DaySection.of(12 * 60), DaySection.afternoon);
    expect(DaySection.of(17 * 60), DaySection.evening);
    expect(DaySection.of(21 * 60), DaySection.night);
    expect(DaySection.of(60), DaySection.night); // 1 AM counts as night

    final sections = groupBySection(build(now: 0));
    expect(sections.map((e) => e.$1), [DaySection.morning, DaySection.evening]);
    expect(sections.first.$2.map((s) => s.title), ['Breakfast', 'Metformin']);
  });

  group('medicine courses', () {
    final course = MedicineModel(
      id: 'c',
      name: 'Amoxicillin',
      dosage: '',
      times: const [9 * 60],
      startDate: '2026-12-14',
      endDate: '2026-12-18',
    );
    List<String> titlesOn(String d) => buildSchedule(
      medicines: [course],
      meals: const [],
      logs: const [],
      nowMinutes: 0,
      grace: _grace30,
      day: d,
    ).map((s) => s.title).toList();

    test('doses only show inside the course', () {
      expect(titlesOn('2026-12-13'), isEmpty);
      expect(titlesOn('2026-12-14'), ['Amoxicillin']);
      expect(titlesOn('2026-12-18'), ['Amoxicillin']);
      expect(titlesOn('2026-12-19'), isEmpty);
    });

    test('finished and not-started states', () {
      expect(course.isFinished('2026-12-19'), isTrue);
      expect(course.isCurrent('2026-12-19'), isFalse);
      expect(course.startsLater('2026-12-13'), isTrue);
      expect(course.isCurrent('2026-12-13'), isTrue);
    });

    test('labels', () {
      expect(course.courseLabel('2026-12-15'), 'Until 18 Dec');
      expect(course.courseLabel('2026-12-19'), 'Finished 18 Dec');
      expect(course.courseLabel('2026-12-10'), 'Starts 14 Dec · Until 18 Dec');
      expect(metformin.courseLabel('2026-12-15'), isNull);
    });
  });
}
