import 'dart:ui';

import 'package:get/get.dart';

import '../../app/translations/app_translations.dart';
import 'storage_service.dart';

/// Which language this phone shows. Saved per phone (Mom can use Bangla
/// while her son uses English); defaults to the phone's own language.
class LanguageService extends GetxService {
  final _storage = Get.find<StorageService>();

  /// 'en' or 'bn'.
  final code = 'en'.obs;

  LanguageService init() {
    final saved = _storage.language;
    final device = PlatformDispatcher.instance.locale.languageCode;
    code.value = saved ?? (device == 'bn' ? 'bn' : 'en');
    return this;
  }

  Locale get locale => AppTranslations.fromCode(code.value);

  /// Switches the UI immediately. Listeners (the session) re-sync the
  /// member's push language and the reminder texts.
  Future<void> change(String newCode) async {
    if (newCode == code.value) return;
    code.value = newCode;
    await _storage.setLanguage(newCode);
    await Get.updateLocale(locale);
  }
}
