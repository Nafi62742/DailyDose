import '../../data/models/log_model.dart';
import '../../data/models/medicine_model.dart';
import '../utils/schedule_builder.dart';

/// What someone said, matched to the day's checklist. Only a suggestion: the
/// screen always asks before saving.
class VoiceMatch {
  /// Taken or skipped, or null when that wasn't clear.
  final LogStatus? status;

  /// Doses and meals it could mean, the likeliest first.
  final List<ScheduleSlot> slots;

  /// "As needed" medicines that were named.
  final List<MedicineModel> asNeeded;

  /// False when the words had nothing to do with medicines or meals.
  final bool understood;

  const VoiceMatch({this.status, this.slots = const [], this.asNeeded = const [], this.understood = true});
}

/// Matches [heard] to [slots] with word lists, in English and Bangla. Pure, so
/// it's unit-tested without a microphone.
///
/// Only doses that are due, late or missed are offered. Someone saying the
/// same thing twice must not end up marking their next dose.
VoiceMatch matchVoice(String heard, List<ScheduleSlot> slots, {List<MedicineModel> asNeeded = const []}) {
  final words = _words(heard);
  if (words.isEmpty) return const VoiceMatch(understood: false);
  final status = _status(words);

  final saidMedicine = words.any((w) => _medicineWords.contains(w) || _medicineStarts.any(w.startsWith));
  final saidMeal = words.any(_mealWords.contains);
  final medicines = slots.where((s) => s.type == LogType.medicine).toList();
  final meals = slots.where((s) => s.type == LogType.meal).toList();
  final namedMedicines = medicines.where((s) => _names(words, s.title)).toList();
  // One that is never due can't be skipped either.
  final needed = status == LogStatus.skipped
      ? const <MedicineModel>[]
      : asNeeded.where((m) => _names(words, m.name)).toList();
  final namedMeals = meals.where((s) => _namesMeal(words, s.title)).toList();

  // Medicines first: "I took Metformin after lunch" isn't about lunch.
  final List<ScheduleSlot> meant;
  if (namedMedicines.isNotEmpty || needed.isNotEmpty) {
    meant = namedMedicines;
  } else if (saidMedicine) {
    meant = medicines;
  } else if (namedMeals.isNotEmpty) {
    meant = namedMeals;
  } else if (saidMeal) {
    meant = meals;
  } else if (status != null) {
    meant = slots;
  } else {
    return const VoiceMatch(understood: false);
  }

  final waiting = meant.where((s) => !s.isDone && s.state != SlotState.upcoming).toList()
    ..sort((a, b) {
      final due = (a.state == SlotState.due ? 0 : 1).compareTo(b.state == SlotState.due ? 0 : 1);
      return due != 0 ? due : b.minutes.compareTo(a.minutes);
    });
  return VoiceMatch(status: status, slots: waiting, asNeeded: needed);
}

// ---------------------------------------------------------------- words ----

/// Lower case, without apostrophes, and with Bangla letters that can be
/// written in two ways (য + dot, or য়) written in one.
String _clean(String s) => s
    .toLowerCase()
    .replaceAll(RegExp("['\u2019\u200c\u200d]"), '')
    .replaceAll('\u09af\u09bc', '\u09df')
    .replaceAll('\u09a1\u09bc', '\u09dc')
    .replaceAll('\u09a2\u09bc', '\u09dd');

List<String> _words(String s) => _clean(s).split(RegExp('[^a-z0-9\u0980-\u09ff]+')).where((w) => w.isNotEmpty).toList();

Set<String> _set(String s) => _words(s).toSet();

final _taken = _set('took taken had ate eaten done finished খেলাম খেয়ে খাইছি খাইলাম নিলাম নিছি');
final _takenStarts = _set('খেয়েছ নিয়েছ');
final _not = _set(
  'not no never dont didnt havent hasnt wont cant skip skipped skipping miss missed forgot forget '
  'না নি নাই নেই বাদ ভুলে ভুলেছি',
);

/// "I will take it", "Did I take it?": nothing has happened yet, or it's a
/// question, so the person chooses.
final _unsure = _set('will shall should going gonna later খাব খাবো খাবেন নেব নেবো নিব নিবো পরে কি');

final _medicineWords = _set('medicine medicines medication med meds tablet tablets pill pills capsule dose বড়ি');
final _medicineStarts = _set('ওষুধ ঔষধ অষুধ ওসুধ ট্যাবলেট ক্যাপসুল');
final _mealWords = _set('food meal eat ate eaten খাবার ভাত');

/// What a meal is called in either language, so "রাতের খাবার" finds "Dinner".
final _mealGroups = [
  _set('breakfast morning নাস্তা নাশতা সকাল সকালে সকালের'),
  _set('lunch noon afternoon দুপুর দুপুরে দুপুরের'),
  _set('dinner supper night রাত রাতে রাতের'),
];

/// Everyday words that can sound like a medicine's name.
final _everyday = {
  ..._taken,
  ..._not,
  ..._unsure,
  ..._medicineWords,
  ..._mealWords,
  for (final g in _mealGroups) ...g,
  ..._set(
    'i my me the a an and of it is am have has just now today already with after before for this that all take '
    'mg ml iu extended release evening yesterday last '
    'আমি আমার আমরা আজ আজকে আজকের এখন এখনই এই ওই সব পর আগে সাথে সঙ্গে টা একটা এবং আর ও করে করেছি ফেলেছি বিকাল বিকালে '
    'বিকেলে বিকেলের সন্ধ্যা সন্ধ্যায় গতকাল মিগ্রা এমজি',
  ),
};

LogStatus? _status(List<String> words) {
  final text = ' ${words.join(' ')} ';
  if (words.any(_unsure.contains) || text.contains(' did i ') || text.contains(' have i ')) return null;
  // খাইনি, খাননি, নিইনি: "didn't take".
  final didNot = words.any(
    (w) => _not.contains(w) || (RegExp('^[খন]').hasMatch(w) && w.length > 3 && w.endsWith('নি')),
  );
  if (didNot) return LogStatus.skipped;
  if (words.any((w) => _taken.contains(w) || _takenStarts.any(w.startsWith))) return LogStatus.taken;
  return null;
}

// ---------------------------------------------------------------- names ----

bool _namesMeal(List<String> words, String title) =>
    _names(words, title) || _mealGroups.any((g) => words.any(g.contains) && _words(title).any(g.contains));

/// Whether any word of [title] was said, or something that sounds like it.
bool _names(List<String> words, String title) {
  final said = words.where((w) => !_everyday.contains(w)).toList();
  // A long name is often heard as two words: "met formin".
  final pairs = [for (var i = 0; i + 1 < said.length; i++) said[i] + said[i + 1]];
  final name = _words(title).where((w) => w.length > 1 && !_everyday.contains(w) && !RegExp(r'^\d+$').hasMatch(w));
  return name.any((n) => [...said, ...pairs].any((w) => _alike(w, n)));
}

bool _alike(String a, String b) {
  if (a == b) return true;
  final shorter = a.length < b.length ? a.length : b.length;
  if (shorter >= 5 && _distance(a, b) <= (shorter >= 8 ? 2 : 1)) return true;
  // The same consonants, in either script: মেটফরমিন and Metformin.
  final sa = _sound(a), sb = _sound(b);
  final otherScript = _isBangla(a) != _isBangla(b);
  return sa == sb && sa.length >= (otherScript ? 2 : 3);
}

bool _isBangla(String s) => RegExp('[\u0980-\u09ff]').hasMatch(s);

/// How many letters to change, add or remove to turn [a] into [b].
int _distance(String a, String b) {
  var row = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      final swap = row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final step = (row[j] < next[j - 1] ? row[j] : next[j - 1]) + 1;
      next.add(swap < step ? swap : step);
    }
    row = next;
  }
  return row.last;
}

const _banglaSounds = {
  'ক': 'k', 'খ': 'k', 'গ': 'g', 'ঘ': 'g', 'চ': 'c', 'ছ': 'c', 'জ': 'j', 'ঝ': 'j', 'য': 'j', //
  'ট': 't', 'ঠ': 't', 'ত': 't', 'থ': 't', 'ৎ': 't', 'ড': 'd', 'ঢ': 'd', 'দ': 'd', 'ধ': 'd', //
  'ঙ': 'n', 'ং': 'n', 'ঞ': 'n', 'ণ': 'n', 'ন': 'n', 'প': 'p', 'ফ': 'f', 'ব': 'b', 'ভ': 'b', 'ম': 'm', //
  'র': 'r', '\u09dc': 'r', '\u09dd': 'r', 'ল': 'l', 'শ': 's', 'ষ': 's', 'স': 's', //
};

/// A word's consonants as they sound, the same for English and Bangla letters.
String _sound(String word) {
  final String marked;
  if (_isBangla(word)) {
    final out = StringBuffer();
    final letters = word.replaceAll('\u09cd\u09af', '').split('');
    for (final (i, c) in letters.indexed) {
      if (c == '\u09cd') continue;
      out.write(_banglaSounds[c] ?? '-');
      // Without the joining sign a vowel follows, written or not.
      if (i + 1 < letters.length && letters[i + 1] != '\u09cd') out.write('-');
    }
    marked = '$out';
  } else {
    marked = word
        .replaceAll('ch', '1')
        .replaceAll('ph', 'f')
        .replaceAll(RegExp('c(?=[eiy])'), 's')
        .replaceAll(RegExp('g(?=[eiy])'), 'j')
        .replaceAll(RegExp('[cq]'), 'k')
        .replaceAll('1', 'c')
        .replaceAll('x', 'ks')
        .replaceAll('v', 'b')
        .replaceAll('z', 'j')
        .replaceAll('h', '')
        .replaceAll(RegExp('[aeiouwy0-9]'), '-');
  }
  return marked.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!).replaceAll('-', '');
}
