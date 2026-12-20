import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/services/language_service.dart';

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
          // One word each: shrink to fit rather than break mid-word.
          ButtonSegment(
            value: 'en',
            label: FittedBox(fit: BoxFit.scaleDown, child: Text('English', maxLines: 1)),
          ),
          ButtonSegment(
            value: 'bn',
            label: FittedBox(fit: BoxFit.scaleDown, child: Text('বাংলা', maxLines: 1)),
          ),
        ],
        selected: {lang.code.value},
        onSelectionChanged: (s) => lang.change(s.first),
      ),
    );
  }
}
