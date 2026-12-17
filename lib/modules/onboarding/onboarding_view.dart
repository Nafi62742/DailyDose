import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../data/models/member_model.dart';
import '../../core/utils/app_scale.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/avatars.dart';
import '../../widgets/choice_segments.dart';
import '../../widgets/feedback.dart';
import '../../widgets/info_card.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/wrap_text.dart';
import '../../widgets/language_picker.dart';
import 'onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(
          () => AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: controller.step.value == 0 ? const _RoleStep(key: ValueKey(0)) : const _FormStep(key: ValueKey(1)),
          ),
        ),
      ),
    );
  }
}

class _RoleStep extends GetView<OnboardingController> {
  const _RoleStep({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Align(alignment: AlignmentDirectional.centerEnd, child: LanguageToggle()),
        const SizedBox(height: 16),
        const Center(child: LogoMark(size: 120)),
        const SizedBox(height: 16),
        const Wordmark(),
        const SizedBox(height: 8),
        Text('onb_tagline'.tr, textAlign: TextAlign.center, style: t.textTheme.bodyLarge),
        const SizedBox(height: 40),
        Text('onb_who'.tr, style: t.textTheme.titleMedium),
        const SizedBox(height: 12),
        _RoleCard(
          icon: Icons.favorite_rounded,
          title: 'onb_patient_title'.tr,
          body: 'onb_patient_body'.tr,
          onTap: () => controller.chooseRole(MemberRole.patient),
        ),
        const SizedBox(height: 12),
        _RoleCard(
          icon: Icons.family_restroom_rounded,
          title: 'onb_caregiver_title'.tr,
          body: 'onb_caregiver_body'.tr,
          onTap: () => controller.chooseRole(MemberRole.caregiver),
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;
  const _RoleCard({required this.icon, required this.title, required this.body, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InfoCard(
      color: cs.surfaceContainerHigh,
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
      leading: IconAvatar(icon: icon, background: cs.primaryContainer, foreground: cs.onPrimaryContainer, radius: 26),
      title: title,
      subtitles: [body],
      subtitleStyle: Theme.of(context).textTheme.bodyMedium,
      onTap: onTap,
    );
  }
}

class _FormStep extends GetView<OnboardingController> {
  const _FormStep({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Obx(() {
      final isPatient = controller.role.value == MemberRole.patient;
      final creating = controller.mode.value == OnboardingMode.create;
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              IconButton(onPressed: controller.back, icon: const BackButtonIcon()),
              const Spacer(),
              const Flexible(child: LanguageToggle()),
            ],
          ),
          const SizedBox(height: 8),
          Text(isPatient ? 'onb_setup_patient'.tr : 'onb_setup_family'.tr, style: t.textTheme.headlineSmall),
          const SizedBox(height: 24),
          ChoiceSegments<OnboardingMode>(
            choices: [
              Choice(OnboardingMode.create, 'onb_new_family'.tr, icon: Icons.add),
              Choice(OnboardingMode.join, 'onb_join_code'.tr, icon: Icons.key),
            ],
            selected: controller.mode.value,
            onChanged: (m) => controller.mode.value = m,
          ),
          const SizedBox(height: 24),
          LabeledField(
            label: 'onb_your_name'.tr,
            controller: controller.nameCtrl,
            hint: isPatient ? 'onb_hint_patient'.tr : 'onb_hint_family'.tr,
            textCapitalization: TextCapitalization.words,
          ),
          if (creating && !isPatient) ...[
            const SizedBox(height: 16),
            LabeledField(
              label: 'onb_patient_name'.tr,
              controller: controller.patientNameCtrl,
              hint: 'onb_hint_patient'.tr,
              textCapitalization: TextCapitalization.words,
            ),
          ],
          if (!creating) ...[
            const SizedBox(height: 16),
            LabeledField(
              label: 'onb_family_code'.tr,
              helper: 'onb_code_helper'.tr,
              controller: controller.codeCtrl,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase())),
              ],
              style: t.textTheme.titleLarge?.copyWith(letterSpacing: 6),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: controller.scanCode,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: WrapText('scan_button'.tr),
            ),
          ],
          FormError(controller.error.value),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: controller.busy.value ? null : controller.submit,
            child: controller.busy.value
                ? SizedBox.square(
                    dimension: AppScale.size(context, 20),
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(creating ? 'onb_create'.tr : 'onb_join'.tr),
          ),
        ],
      );
    });
  }
}
