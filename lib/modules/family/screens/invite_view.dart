import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/l10n.dart';
import '../family_controller.dart';

class InviteView extends GetView<FamilyController> {
  const InviteView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('fam_invite'.tr)),
      body: Obx(() {
        final code = controller.s.family.value?.joinCode ?? '······';
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: t.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                child: Column(children: [
                  Icon(Icons.key_rounded, size: 40, color: t.colorScheme.onPrimaryContainer),
                  const SizedBox(height: 12),
                  SelectableText(
                    code,
                    style: t.textTheme.displaySmall?.copyWith(letterSpacing: 10, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: controller.copyCode,
                    icon: const Icon(Icons.copy_rounded),
                    label: Text('copy'.tr),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            for (final (i, key) in const [
              (1, 'fam_invite_step1'),
              (2, 'fam_invite_step2'),
              (3, 'fam_invite_step3'),
            ])
              ListTile(
                leading: CircleAvatar(child: Text(L10n.n(i))),
                title: Text(key.tr),
              ),
          ],
        );
      }),
    );
  }
}
