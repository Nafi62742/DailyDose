import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_palettes.dart';
import 'storage_service.dart';

/// Holds this phone's Theme choices: the colour [palette], and whether to
/// follow the phone, stay light or stay dark. The app switches whenever
/// either changes (see main.dart).
class ThemeService extends GetxService {
  final _storage = Get.find<StorageService>();

  late final mode = _parse(_storage.themeMode).obs;
  late final palette = AppPalette.parse(_storage.palette).obs;

  Future<void> changePalette(AppPalette p) async {
    palette.value = p;
    await _storage.setPalette(p.id);
  }

  Future<void> change(ThemeMode m) async {
    mode.value = m;
    await _storage.setThemeMode(m.name);
  }

  /// Translation key for a mode's name, e.g. `theme_dark`.
  static String key(ThemeMode m) => 'theme_${m.name}';

  static ThemeMode _parse(String? v) => ThemeMode.values.firstWhere((m) => m.name == v, orElse: () => ThemeMode.system);
}
