import 'package:get/get.dart';

/// Small helpers on top of GetX translations.
class L10n {
  static bool get isBangla => Get.locale?.languageCode == 'bn';

  /// The intl locale name for date/number formatting.
  static String get intlLocale => isBangla ? 'bn' : 'en_US';

  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  /// Writes a number in the current language's digits (৫ in Bangla).
  static String n(num value) {
    final s = value.toString();
    if (!isBangla) return s;
    return s.split('').map((c) {
      final d = int.tryParse(c);
      return d == null ? c : _bnDigits[d];
    }).join();
  }

  /// `'key'.trParams` with every numeric argument localized.
  static String tr(String key, Map<String, Object> params) => key.trParams(
        params.map((k, v) => MapEntry(k, v is num ? n(v) : v.toString())),
      );
}
