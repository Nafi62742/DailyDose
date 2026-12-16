import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/text_size_service.dart';
import '../../../core/utils/app_scale.dart';
import '../../../widgets/section_header.dart';

/// Family → Text size. Changes apply to the whole app straight away, and the
/// preview card shows what the Today list will look like.
class TextSizeView extends StatelessWidget {
  const TextSizeView({super.key});

  @override
  Widget build(BuildContext context) {
    final ts = Get.find<TextSizeService>();
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('fam_text_size'.tr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _Preview(),
          SectionHeader('ts_choose'.tr),
          TileGroup(children: [
            Obx(() => RadioGroup<TextSizeOption>(
                  groupValue: ts.option.value,
                  onChanged: (o) => o == null ? null : ts.change(o),
                  child: Column(children: [
                    for (final o in TextSizeOption.values)
                      RadioListTile<TextSizeOption>(
                        value: o,
                        title: Text(o.key.tr,
                            // Each option is drawn at its own size, relative
                            // to the current one, so the choice is visible.
                            textScaler: TextScaler.linear(o.factor / ts.option.value.factor)),
                      ),
                  ]),
                )),
          ]),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline_rounded, size: 20, color: t.colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text('ts_auto_note'.tr,
                  style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ts_preview'.tr.toUpperCase(),
              style: t.textTheme.labelMedium?.copyWith(color: t.colorScheme.primary, letterSpacing: 0.8)),
          const SizedBox(height: 12),
          Row(children: [
            CircleAvatar(
              radius: AppScale.size(context, 22),
              backgroundColor: t.colorScheme.secondaryContainer,
              child: Icon(Icons.medication_rounded, color: t.colorScheme.onSecondaryContainer),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ts_sample_title'.tr, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                Text('ts_sample_sub'.tr,
                    style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.check_rounded),
                label: Text('btn_taken'.tr),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () {}, child: Text('btn_skip'.tr)),
          ]),
        ]),
      ),
    );
  }
}
