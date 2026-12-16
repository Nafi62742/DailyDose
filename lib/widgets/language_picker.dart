import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/services/language_service.dart';
import 'wrap_text.dart';

const _options = [('en', 'lang_english'), ('bn', 'lang_bangla')];

/// Radio list of the supported languages; switches the app immediately.
class LanguageOptions extends StatelessWidget {
  const LanguageOptions({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<LanguageService>();
    return Obx(
      () => RadioGroup<String>(
        groupValue: lang.code.value,
        onChanged: (v) => v == null ? null : lang.change(v),
        child: Column(
          children: [for (final (code, key) in _options) RadioListTile<String>(value: code, title: Text(key.tr))],
        ),
      ),
    );
  }
}

/// Compact "English / বাংলা" toggle for the onboarding screen, so the
/// patient can switch before reading anything else.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Get.find<LanguageService>();
    return Obx(
      () => SegmentedButton<String>(
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
        segments: const [
          ButtonSegment(value: 'en', label: WrapText('English')),
          ButtonSegment(value: 'bn', label: WrapText('বাংলা')),
        ],
        selected: {lang.code.value},
        onSelectionChanged: (s) => lang.change(s.first),
      ),
    );
  }
}
