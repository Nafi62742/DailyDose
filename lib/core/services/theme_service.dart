import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'storage_service.dart';

/// Holds this phone's Theme choice: follow the phone, always light or always
/// dark. The app switches whenever [mode] changes (see main.dart).
class ThemeService extends GetxService {
  final _storage = Get.find<StorageService>();

  late final mode = _parse(_storage.themeMode).obs;

  Future<void> change(ThemeMode m) async {
    mode.value = m;
    await _storage.setThemeMode(m.name);
  }

  /// Translation key for a mode's name, e.g. `theme_dark`.
  static String key(ThemeMode m) => 'theme_${m.name}';

  static ThemeMode _parse(String? v) => ThemeMode.values.firstWhere((m) => m.name == v, orElse: () => ThemeMode.system);
}
