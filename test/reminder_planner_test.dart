import 'package:dailydose/core/alerts/reminder_planner.dart';
import 'package:dailydose/core/utils/schedule_builder.dart';
import 'package:dailydose/data/models/grace.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/meal_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _grace30 = Grace(medicine: 30, meal: 30);

void main() {
  const med = MedicineModel(id: 'm', name: 'Pill', dosage: '5 mg', times: [480]);
  const night = MedicineModel(id: 'n', name: 'Night', dosage: '', times: [1435]); // 11:55 PM
  const lunch = MealModel(id: 'l', name: 'Lunch', timeMinutes: 810);
  final p = ReminderPayload.medicine(med, 480);

  List<PlannedReminder> plan(
    DateTime now, {
    List<MedicineModel> meds = const [med],
    List<MealModel> meals = const [],
    Set<String> done = const {},
    List<Snooze> snoozes = const [],
    bool repeat = true,
  }) => ReminderPlanner.plan(medicines: meds, meals: meals, now: now, done: done, snoozes: snoozes, repeat: repeat);
  List<DateTime> times(List<PlannedReminder> l, ReminderKind k) => [
    for (final r in l)
      if (r.kind == k) r.at,
  ];

  test('one repeating alarm, plus repeats for the next days', () {
    final l = plan(DateTime(2026, 12, 31, 7));
    final main = l.singleWhere((r) => r.kind == ReminderKind.main);
    expect((main.at, main.everyDay), (DateTime(2026, 12, 31, 8), true));
    expect(times(l, ReminderKind.repeat), [
      for (final (m, d) in [(12, 31), (1, 1), (1, 2)])
        for (final min in [10, 20]) DateTime(m == 12 ? 2026 : 2027, m, d, 8, min),
    ]);
    expect(l.map((r) => r.key).toSet(), hasLength(l.length));
  });

  test('between the time and the last repeat, only what is left', () {
    final l = plan(DateTime(2026, 12, 31, 8, 15));
    expect(times(l, ReminderKind.main).single, DateTime(2027, 1, 1, 8));
    expect(times(l, ReminderKind.repeat).first, DateTime(2026, 12, 31, 8, 20));
  });

  test('a dose taken early does not ring that day', () {
    final l = plan(DateTime(2026, 12, 31, 7), done: {p.logId('2026-12-31')});
    expect(times(l, ReminderKind.main).single, DateTime(2027, 1, 1, 8));
    expect(times(l, ReminderKind.repeat).first, DateTime(2027, 1, 1, 8, 10));
  });

  test('a dose just before midnight repeats after it', () {
    final l = plan(DateTime(2027, 1, 1, 0, 1), meds: [night]);
    expect(times(l, ReminderKind.repeat).take(2), [DateTime(2027, 1, 1, 0, 5), DateTime(2027, 1, 1, 0, 15)]);
  });

  test('a dose moved to a time that has passed does not repeat today', () {
    final moved = MedicineModel(
      id: 'v',
      name: 'V',
      dosage: '',
      times: const [480],
      timesSince: {480: DateTime(2026, 12, 31, 8, 5)},
    );
    final l = plan(DateTime(2026, 12, 31, 8, 6), meds: [moved]);
    expect(times(l, ReminderKind.repeat).first, DateTime(2027, 1, 1, 8, 10));
  });

  test('courses ring only on their days; repeats can be turned off', () {
    const course = MedicineModel(
      id: 'c',
      name: 'C',
      dosage: '',
      times: [480],
      startDate: '2026-12-31',
      endDate: '2027-01-01',
    );
    expect(times(plan(DateTime(2026, 12, 31, 7), meds: [course]), ReminderKind.repeat), hasLength(4));
    final l = plan(DateTime(2026, 12, 31, 7), meds: [course], repeat: false);
    expect(l.map((r) => (r.at.day, r.everyDay)), [(31, false), (1, false)]);
  });

  test('meals ring once; stopped medicines not at all', () {
    const stopped = MedicineModel(id: 's', name: 'S', dosage: '', times: [480], active: false);
    final l = plan(DateTime(2026, 12, 31, 7), meds: [stopped], meals: [lunch]);
    expect(l.single.key, 'meal:l');
  });

  test('a snooze replaces the repeats, survives a rebuild, and ends once taken', () {
    final now = DateTime(2026, 12, 31, 8, 1);
    final s = Snooze.decode(Snooze(p, '2026-12-31', DateTime(2026, 12, 31, 8, 11)).encode())!;
    final l = plan(now, snoozes: [s]);
    expect(times(l, ReminderKind.snooze).single, s.at);
    expect(times(l, ReminderKind.repeat).first.day, 1);
    expect(times(plan(now, snoozes: [s], done: {p.logId('2026-12-31')}), ReminderKind.snooze), isEmpty);
    expect(times(plan(now, snoozes: [s], meds: []), ReminderKind.snooze), isEmpty);
  });

  group('last night', () {
    final midnight = DateTime(2026, 12, 31);
    LogModel log(LogStatus s, DateTime at) => LogModel(
      id: LogModel.docId('2026-12-30', LogType.medicine, 'n', 1435),
      dateKey: '2026-12-30',
      type: LogType.medicine,
      refId: 'n',
      refName: 'Night',
      slotMinutes: 1435,
      status: s,
      at: at,
    );
    List<SlotState> states(DateTime now, {List<LogModel> logs = const [], DateTime? added, DateTime? since}) => [
      for (final s in lastNightSlots(
        medicines: [
          med,
          MedicineModel(id: 'n', name: 'Night', dosage: '', times: const [1435], createdAt: added),
        ],
        meals: const [],
        logs: logs,
        now: now,
        midnight: midnight,
        grace: _grace30,
        since: since,
      ))
        s.state,
    ];

    test('shows the unmarked evening dose, not the morning one, until 6:30', () {
      expect(states(DateTime(2026, 12, 31, 0, 10)), [SlotState.due]);
      expect(states(DateTime(2026, 12, 31, 6, 29)), [SlotState.late]);
      expect(states(DateTime(2026, 12, 31, 6, 30)), isEmpty);
    });

    test('keeps what was marked since midnight, hides what was done before', () {
      final now = DateTime(2026, 12, 31, 1);
      expect(states(now, logs: [log(LogStatus.taken, DateTime(2026, 12, 31, 0, 30))]), [SlotState.taken]);
      expect(states(now, logs: [log(LogStatus.taken, DateTime(2026, 12, 30, 23, 58))]), isEmpty);
      expect(states(now, logs: [log(LogStatus.missed, DateTime(2026, 12, 31, 0, 26))]), [SlotState.missed]);
    });

    test('nothing that was added after its time', () {
      final now = DateTime(2026, 12, 31, 1);
      expect(states(now, added: DateTime(2026, 12, 31, 0, 30)), isEmpty);
      expect(states(now, since: DateTime(2026, 12, 31, 0, 30)), isEmpty);
    });
  });
}
