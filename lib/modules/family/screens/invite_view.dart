import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/utils/app_scale.dart';
import '../../../core/utils/join_code.dart';
import '../../../core/utils/l10n.dart';
import '../../../widgets/avatars.dart';
import '../../../widgets/page_app_bar.dart';
import '../../../widgets/wrap_text.dart';
import '../family_controller.dart';

class InviteView extends GetView<FamilyController> {
  const InviteView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: pageAppBar(context, 'fam_invite'.tr),
      body: Obx(() {
        final joinCode = controller.s.family.value?.joinCode ?? '';
        final code = joinCode.isEmpty ? '······' : joinCode;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: t.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                child: Column(
                  children: [
                    if (joinCode.isNotEmpty) ...[
                      // White square so every camera can read it, in dark mode too.
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                        child: QrImageView(
                          data: JoinCode.toQr(joinCode),
                          size: AppScale.size(context, 200).clamp(180.0, 260.0),
                          padding: EdgeInsets.zero,
                          semanticsLabel: 'invite_qr_label'.tr,
                          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF1B2A4A)),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Color(0xFF1B2A4A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      WrapText(
                        'invite_qr_hint'.tr,
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onPrimaryContainer),
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      Icon(Icons.key_rounded, size: 40, color: t.colorScheme.onPrimaryContainer),
                      const SizedBox(height: 12),
                    ],
                    // Always one line: a code split over two lines ("K7MQ2 / P")
                    // is easy to misread, so it shrinks to fit instead.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SelectableText(
                        code,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: t.textTheme.displaySmall?.copyWith(
                          letterSpacing: (10 / AppScale.of(context)).clamp(2, 10),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: controller.copyCode,
                      icon: const Icon(Icons.copy_rounded),
                      label: Text('copy'.tr),
                    ),
                    if (joinCode.isNotEmpty && controller.canDeleteFamily) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: controller.changingCode.value ? null : controller.newCode,
                        style: TextButton.styleFrom(foregroundColor: t.colorScheme.onPrimaryContainer),
                        child: WrapText('fam_new_code'.tr, textAlign: TextAlign.center),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            for (final (i, key) in const [(1, 'fam_invite_step1'), (2, 'fam_invite_step2'), (3, 'fam_invite_step3')])
              ListTile(leading: InitialAvatar(L10n.n(i)), title: Text(key.tr)),
          ],
        );
      }),
    );
  }
}
