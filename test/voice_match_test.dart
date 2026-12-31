import 'package:dailydose/core/utils/schedule_builder.dart';
import 'package:dailydose/core/voice/voice_match.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:flutter_test/flutter_test.dart';

ScheduleSlot _slot(String title, int hour, SlotState state, {LogType type = LogType.medicine}) =>
    ScheduleSlot(type: type, refId: title, title: title, minutes: hour * 60, state: state);

final _day = [
  _slot('Metformin', 8, SlotState.taken),
  _slot('Breakfast', 8, SlotState.late, type: LogType.meal),
  _slot('Seclo 20', 9, SlotState.late),
  _slot('Napa', 13, SlotState.due),
  _slot('Lunch', 13, SlotState.due, type: LogType.meal),
  _slot('Metformin', 14, SlotState.due),
  _slot('Metformin', 21, SlotState.upcoming),
  _slot('Dinner', 21, SlotState.upcoming, type: LogType.meal),
];

void main() {
  void check(String heard, LogStatus? status, List<String> slots, {List<ScheduleSlot>? day}) {
    final m = matchVoice(heard, day ?? _day);
    expect(m.understood, isTrue, reason: heard);
    expect(m.status, status, reason: heard);
    expect([for (final s in m.slots) '${s.title} ${s.minutes ~/ 60}'], slots, reason: heard);
  }

  const medicines = ['Metformin 14', 'Napa 13', 'Seclo 20 9'];

  test('any medicine: those waiting, what is due first', () {
    check('I took my medicine', LogStatus.taken, medicines);
    check('আমি ওষুধ খেয়েছি', LogStatus.taken, medicines);
    // The same words written with separate dots, as some phones do.
    check('আমি ওষুধ খে\u09af\u09bcেছি', LogStatus.taken, medicines);
    check('সকালের ওষুধ খেয়েছি', LogStatus.taken, medicines);
    check('খাবার পর ওষুধ খেয়েছি', LogStatus.taken, medicines);
  });

  test('a medicine by name, also misheard, split or in the other script', () {
    for (final heard in [
      'I took Metformin',
      'took metformine after lunch',
      'I have taken met formin',
      'মেটফরমিন খেয়েছি',
    ]) {
      check(heard, LogStatus.taken, ['Metformin 14']);
    }
    check('নাপা খেয়েছি', LogStatus.taken, ['Napa 13']);
    check('সেকলো খেয়েছি', LogStatus.taken, ['Seclo 20 9']);
  });

  test('meals', () {
    check('I ate lunch', LogStatus.taken, ['Lunch 13']);
    check('দুপুরের খাবার খেয়েছি', LogStatus.taken, ['Lunch 13']);
    check('নাস্তা খেয়েছি', LogStatus.taken, ['Breakfast 8']);
    check('I ate', LogStatus.taken, ['Lunch 13', 'Breakfast 8']);
  });

  test('"not" is never read as taken', () {
    for (final heard in [
      'I did not take Metformin',
      "I haven't taken Metformin",
      'I haven’t taken Metformin yet',
      'skip Metformin',
      'I forgot Metformin',
      'মেটফরমিন খাইনি',
      'মেটফরমিন খাই নি',
      'মেটফরমিন বাদ',
    ]) {
      check(heard, LogStatus.skipped, ['Metformin 14']);
    }
  });

  test('questions and plans leave the choice open', () {
    for (final heard in [
      'did I take Metformin',
      'I will take Metformin',
      'মেটফরমিন খাব',
      'মেটফরমিন কি খেয়েছি',
      'Metformin',
    ]) {
      check(heard, null, ['Metformin 14']);
    }
  });

  test('a dose that is already marked or not due yet is never offered', () {
    final day = [_slot('Metformin', 8, SlotState.taken), _slot('Metformin', 14, SlotState.upcoming)];
    check('I took Metformin', LogStatus.taken, [], day: day);
    check('I ate dinner', LogStatus.taken, []);
  });

  test('two medicines with a shared word are both offered', () {
    final day = [_slot('Vitamin D3', 9, SlotState.due), _slot('Vitamin B12', 9, SlotState.due)];
    expect(matchVoice('I took vitamin', day).slots, hasLength(2));
  });

  test('other talk is not understood', () {
    for (final heard in ['', 'hello how are you', 'আজকে আবহাওয়া কেমন', '…']) {
      expect(matchVoice(heard, _day).understood, isFalse, reason: heard);
    }
  });

  test('an as-needed medicine is offered only by name, never the whole list with it', () {
    const needed = [MedicineModel(id: 'a', name: 'Ace Plus', dosage: '', times: [], asNeeded: true)];
    final named = matchVoice('I took Ace Plus', _day, asNeeded: needed);
    expect(named.asNeeded, needed);
    expect(named.slots, isEmpty);
    expect(matchVoice('I took my medicine', _day, asNeeded: needed).asNeeded, isEmpty);
    expect(matchVoice('I did not take Ace Plus', _day, asNeeded: needed).asNeeded, isEmpty);
  });
}
