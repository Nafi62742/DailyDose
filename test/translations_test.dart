import 'package:dailydose/app/translations/app_translations.dart';
import 'package:dailydose/core/utils/l10n.dart';
import 'package:dailydose/core/utils/time_utils.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    Get.addTranslations(AppTranslations().keys);
  });

  test('English and Bangla have exactly the same keys', () {
    final en = AppTranslations.en.keys.toSet();
    final bn = AppTranslations.bn.keys.toSet();
    expect(en.difference(bn), isEmpty, reason: 'missing in Bangla');
    expect(bn.difference(en), isEmpty, reason: 'missing in English');
  });

  test('placeholders match between languages', () {
    final re = RegExp(r'@\w+');
    for (final key in AppTranslations.en.keys) {
      final a = re.allMatches(AppTranslations.en[key]!).map((m) => m[0]).toSet();
      final b = re.allMatches(AppTranslations.bn[key]!).map((m) => m[0]).toSet();
      expect(b, a, reason: key);
    }
  });

  test('every enum label has a translation', () {
    Get.locale = AppTranslations.bangla;
    for (final f in FoodTiming.values) {
      expect(AppTranslations.bn.containsKey('food_${f.value}'), isTrue, reason: f.name);
    }
    expect(FoodTiming.after.label, 'খাবারের পরে');
  });

  test('Bangla digits and times', () {
    Get.locale = AppTranslations.bangla;
    expect(L10n.n(2026), '২০২৬');
    expect(L10n.tr('today_done_of', {'done': 3, 'total': 5}), '৫-এর মধ্যে ৩ টি সম্পন্ন');
    expect(TimeUtils.format(8 * 60), contains('৮'));

    Get.locale = AppTranslations.english;
    expect(L10n.n(2026), '2026');
    expect(TimeUtils.format(8 * 60).replaceAll('\u202f', ' '), '8:00 AM');
  });
}
