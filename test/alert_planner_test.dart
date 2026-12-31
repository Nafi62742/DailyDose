import 'package:dailydose/app/translations/app_translations.dart';
import 'package:dailydose/core/alerts/alert_planner.dart';
import 'package:dailydose/core/alerts/alert_runner.dart';
import 'package:dailydose/core/utils/time_utils.dart';
import 'package:dailydose/data/models/grace.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/meal_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

const _grace30 = Grace(medicine: 30, meal: 30);

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    Get.addTranslations(AppTranslations().keys);
    Get.locale = AppTranslations.english;
  });

  const day = '2026-12-20';
  final dayStart = DateTime(2026, 12, 20);
  DateTime instant(int m) => dayStart.add(Duration(minutes: m));

  final metformin = MedicineModel(
    id: 'm1',
    name: 'Metformin',
    dosage: '500 mg',
    times: const [8 * 60, 20 * 60],
    createdAt: DateTime(2026, 12, 1),
  );
  const breakfast = MealModel(id: 'b', name: 'Breakfast', timeMinutes: 8 * 60);

  LogModel log(String ref, int slot, LogStatus status, {String by = 'mom', LogType type = LogType.medicine}) =>
      LogModel(
        id: LogModel.docId(day, type, ref, slot),
        dateKey: day,
        type: type,
        refId: ref,
        refName: ref == 'm1' ? 'Metformin' : 'Breakfast',
        slotMinutes: slot,
        status: status,
        byUid: by,
        byName: by == 'mom' ? 'Mom' : 'Son',
        at: DateTime.now(),
      );

  List<MissedSlot> missed({required int now, List<LogModel> logs = const [], List<MedicineModel>? meds}) =>
      AlertPlanner.findMissed(
        medicines: meds ?? [metformin],
        meals: const [breakfast],
        logs: logs,
        dateKey: day,
        nowMinutes: now,
        grace: _grace30,
        slotInstant: instant,
      );

  group('findMissed', () {
    test('nothing before time + grace', () {
      expect(missed(now: 8 * 60 + 30), isEmpty);
    });

    test('flags the dose and meal once the grace period is over', () {
      final m = missed(now: 8 * 60 + 31);
      expect(m.map((s) => s.refId), unorderedEquals(['m1', 'b']));
    });

    test('by default a medicine is missed after 15 minutes, a meal after 2 hours', () {
      List<String> at(int now) => AlertPlanner.findMissed(
        medicines: [metformin],
        meals: const [breakfast],
        logs: const [],
        dateKey: day,
        nowMinutes: now,
        grace: const Grace(),
        slotInstant: instant,
      ).map((s) => s.refId).toList();
      expect(at(8 * 60 + 15), isEmpty);
      expect(at(8 * 60 + 16), ['m1']);
      expect(at(10 * 60), ['m1']);
      expect(at(10 * 60 + 1), unorderedEquals(['m1', 'b']));
    });

    test('a marked slot is not missed', () {
      final m = missed(now: 9 * 60, logs: [log('m1', 480, LogStatus.taken)]);
      expect(m.map((s) => s.refId), ['b']);
    });

    test('slots older than the lookback are left alone', () {
      expect(missed(now: 8 * 60 + 30 + 6 * 60), isEmpty);
    });

    test('a medicine added after its dose time is not missed that day', () {
      final added = MedicineModel(id: 'm2', name: 'New', dosage: '', times: const [480], createdAt: instant(600));
      expect(missed(now: 11 * 60, meds: [added]).map((s) => s.refId), ['b']);
    });

    test('stopped medicines are skipped', () {
      final stopped = MedicineModel(id: 'm3', name: 'Old', dosage: '', times: const [480], active: false);
      expect(missed(now: 9 * 60, meds: [stopped]).map((s) => s.refId), ['b']);
    });
  });

  group('late-night doses', () {
    final night = MedicineModel(id: 'n', name: 'Night', dosage: '', times: const [23 * 60 + 45]);

    /// What gets flagged at [now], over every day the app checks then.
    List<String> flagged(DateTime now, {int grace = 30, List<LogModel> logs = const [], DateTime? since}) => [
      for (final (d, minutes) in AlertPlanner.daysToCheck(now, Grace(medicine: grace, meal: grace)))
        for (final s in AlertPlanner.findMissed(
          medicines: [night],
          meals: const [],
          logs: logs,
          dateKey: TimeUtils.dateKey(d),
          nowMinutes: minutes,
          grace: Grace(medicine: grace, meal: grace),
          slotInstant: (m) => DateTime(d.year, d.month, d.day, 0, m),
          since: since,
        ))
          s.logId(TimeUtils.dateKey(d)),
    ];

    test('flagged after midnight, on the day they were due', () {
      expect(flagged(DateTime(2026, 12, 21, 0, 15)), isEmpty);
      expect(flagged(DateTime(2026, 12, 21, 0, 16)), ['2026-12-20_medicine_n_1425']);
      expect(flagged(DateTime(2026, 12, 21, 1, 46), grace: 120), ['2026-12-20_medicine_n_1425']);
    });

    test('not flagged when marked, or past the lookback', () {
      expect(flagged(DateTime(2026, 12, 21, 1), logs: [log('n', 1425, LogStatus.taken)]), isEmpty);
      expect(flagged(DateTime(2026, 12, 21, 6, 15)), isEmpty);
    });

    test('nothing from before the family was set up', () {
      expect(flagged(DateTime(2026, 12, 21, 1), since: DateTime(2026, 12, 21, 0, 30)), isEmpty);
    });

    test('yesterday is only checked while its doses still count', () {
      expect(AlertPlanner.daysToCheck(DateTime(2026, 12, 21, 6, 29), _grace30), hasLength(2));
      expect(AlertPlanner.daysToCheck(DateTime(2026, 12, 21, 6, 30), _grace30), hasLength(1));
      // Over a month boundary too.
      expect(TimeUtils.dateKey(AlertPlanner.daysToCheck(DateTime(2027, 1, 1), _grace30).first.$1), '2026-12-31');
    });
  });

  group('plan', () {
    test("someone else's mark is announced, your own is not", () {
      final alerts = AlertPlanner.plan(
        logs: [
          log('m1', 480, LogStatus.taken),
          log('b', 480, LogStatus.taken, by: 'son', type: LogType.meal),
        ],
        seen: {},
        myUid: 'son',
        now: DateTime.now(),
      );
      expect(alerts, hasLength(1));
      expect(alerts.single.kind, AlertKind.taken);
      expect(alerts.single.logs.single.refId, 'm1');
    });

    test('already-seen entries are not announced again', () {
      final l = log('m1', 480, LogStatus.taken);
      final alerts = AlertPlanner.plan(logs: [l], seen: {AlertPlanner.signature(l)}, myUid: 'son', now: DateTime.now());
      expect(alerts, isEmpty);
    });

    test('missed entries go to everyone, in one alert', () {
      final alerts = AlertPlanner.plan(
        logs: [
          log('m1', 480, LogStatus.missed, by: AlertRunner.systemUid),
          log('b', 480, LogStatus.missed, by: AlertRunner.systemUid, type: LogType.meal),
        ],
        seen: {},
        myUid: 'mom',
        now: DateTime.now(),
      );
      expect(alerts.single.kind, AlertKind.missed);
      expect(alerts.single.logs, hasLength(2));
    });

    test('taken after a missed alert is marked late', () {
      final was = log('m1', 480, LogStatus.missed, by: AlertRunner.systemUid);
      final now = log('m1', 480, LogStatus.taken);
      final alerts = AlertPlanner.plan(
        logs: [now],
        seen: {AlertPlanner.signature(was)},
        myUid: 'son',
        now: DateTime.now(),
      );
      expect(alerts.single.late, isTrue);
      final (title, body) = AlertRunner.alertText(alerts.single, 'Mom');
      expect(title, '✅ Mom took Metformin');
      expect(body, contains('(late)'));
    });

    test('old entries are not announced', () {
      final old = LogModel(
        id: 'x',
        dateKey: day,
        type: LogType.medicine,
        refId: 'm1',
        refName: 'Metformin',
        slotMinutes: 480,
        status: LogStatus.taken,
        byUid: 'mom',
        at: DateTime.now().subtract(const Duration(hours: 7)),
      );
      expect(AlertPlanner.plan(logs: [old], seen: {}, myUid: 'son', now: DateTime.now()), isEmpty);
    });

    test('prune keeps only the given days', () {
      expect(AlertPlanner.prune({'2026-12-20_a:taken', '2026-12-10_b:taken'}, [day]), {'2026-12-20_a:taken'});
    });
  });

  group('pill count', () {
    final counted = MedicineModel(id: 'p', name: 'Pills', dosage: '', times: const [480, 1200], stock: 10);

    test('taking a dose uses it, undoing gives it back', () {
      expect(counted.stockChange(null, LogStatus.taken), -1);
      expect(counted.stockChange(LogStatus.taken, null), 1);
      expect(counted.stockChange(LogStatus.taken, LogStatus.skipped), 1);
      expect(counted.stockChange(LogStatus.missed, LogStatus.skipped), 0);
    });

    test('days left and running low', () {
      expect(counted.daysLeft, 5);
      expect(counted.isLow, isFalse);
      final low = MedicineModel(id: 'p', name: 'Pills', dosage: '', times: const [480, 1200], stock: 6);
      expect(low.isLow, isTrue);
      expect(low.stockLabel, '6 left · about 3 days');
      final half = MedicineModel(id: 'h', name: 'Half', dosage: '', times: const [480], stock: 7.5, perDose: 0.5);
      expect(half.daysLeft, 15);
      expect(half.stockLabel, '7.5 left · about 15 days');
    });

    test('a low medicine is announced once per day', () {
      final low = MedicineModel(id: 'p', name: 'Pills', dosage: '', times: const [480], stock: 1);
      expect(AlertPlanner.lowStock(medicines: [low, counted], dateKey: day, seen: {}).single.id, 'p');
      expect(
        AlertPlanner.lowStock(medicines: [low], dateKey: day, seen: {AlertPlanner.lowSignature(day, 'p')}),
        isEmpty,
      );
    });
  });
}
