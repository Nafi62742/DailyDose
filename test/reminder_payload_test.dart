import 'package:dailydose/core/alerts/reminder_actions.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('payload round-trips', () {
    const p = ReminderPayload(
      type: LogType.medicine,
      refId: 'm1',
      name: 'Metformin',
      detail: '500 mg · After food',
      slotMinutes: 480,
    );
    final back = ReminderPayload.decode(p.encode())!;
    expect(back.type, LogType.medicine);
    expect(back.refId, 'm1');
    expect(back.name, 'Metformin');
    expect(back.detail, '500 mg · After food');
    expect(back.slotMinutes, 480);
  });

  test('a broken payload is ignored', () {
    expect(ReminderPayload.decode('nope'), isNull);
    expect(ReminderPayload.decode(null), isNull);
  });

  test('a late-night dose tapped after midnight belongs to yesterday', () {
    final justAfterMidnight = DateTime(2026, 12, 21, 0, 10);
    expect(ReminderPayload.dayFor(justAfterMidnight, 23 * 60 + 30), '2026-12-20');
    expect(ReminderPayload.dayFor(justAfterMidnight, 0), '2026-12-21');
    expect(ReminderPayload.dayFor(DateTime(2026, 12, 21, 8, 5), 8 * 60), '2026-12-21');
  });
}
