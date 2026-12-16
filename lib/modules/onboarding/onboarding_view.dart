import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../data/models/member_model.dart';
import '../../widgets/language_picker.dart';
import 'onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() => AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: controller.step.value == 0
                  ? const _RoleStep(key: ValueKey(0))
                  : const _FormStep(key: ValueKey(1)),
            )),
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
        Icon(Icons.medication_rounded, size: 72, color: t.colorScheme.primary),
        const SizedBox(height: 16),
        Text('app_name'.tr,
            textAlign: TextAlign.center,
            style: t.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold)),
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
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: t.colorScheme.primaryContainer,
              child: Icon(icon, color: t.colorScheme.onPrimaryContainer),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(body, style: t.textTheme.bodyMedium),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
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
          Row(children: [
            IconButton(onPressed: controller.back, icon: const BackButtonIcon()),
            const Spacer(),
            const LanguageToggle(),
          ]),
          const SizedBox(height: 8),
          Text(isPatient ? 'onb_setup_patient'.tr : 'onb_setup_family'.tr,
              style: t.textTheme.headlineSmall),
          const SizedBox(height: 24),
          SegmentedButton<OnboardingMode>(
            segments: [
              ButtonSegment(
                  value: OnboardingMode.create, label: Text('onb_new_family'.tr), icon: const Icon(Icons.add)),
              ButtonSegment(
                  value: OnboardingMode.join, label: Text('onb_join_code'.tr), icon: const Icon(Icons.key)),
            ],
            selected: {controller.mode.value},
            onSelectionChanged: (s) => controller.mode.value = s.first,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: controller.nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'onb_your_name'.tr,
              hintText: isPatient ? 'onb_hint_patient'.tr : 'onb_hint_family'.tr,
            ),
          ),
          if (creating && !isPatient) ...[
            const SizedBox(height: 16),
            TextField(
              controller: controller.patientNameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: 'onb_patient_name'.tr, hintText: 'onb_hint_patient'.tr),
            ),
          ],
          if (!creating) ...[
            const SizedBox(height: 16),
            TextField(
              controller: controller.codeCtrl,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase())),
              ],
              style: t.textTheme.titleLarge?.copyWith(letterSpacing: 6),
              decoration: InputDecoration(labelText: 'onb_family_code'.tr, helperText: 'onb_code_helper'.tr),
            ),
          ],
          if (controller.error.value != null) ...[
            const SizedBox(height: 12),
            Text(controller.error.value!, style: TextStyle(color: t.colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: controller.busy.value ? null : controller.submit,
            child: controller.busy.value
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(creating ? 'onb_create'.tr : 'onb_join'.tr),
          ),
        ],
      );
    });
  }
}
