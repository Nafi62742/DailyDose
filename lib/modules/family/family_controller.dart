import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/routes/app_routes.dart';
import '../../core/services/notification_service.dart';
import '../../core/alerts/background_alerts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/l10n.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/meal_model.dart';
import '../../widgets/feedback.dart';
import '../../widgets/labeled_field.dart';
import '../shell/session_controller.dart';

/// Backs the Family hub and every sub-screen pushed from it (invite,
/// members, meal times, notifications, language).
class FamilyController extends GetxController {
  final s = Get.find<SessionController>();
  final version = ''.obs;
  final remindersOn = true.obs;

  static const graceOptions = [15, 30, 45, 60, 90, 120];

  @override
  void onInit() {
    super.onInit();
    remindersOn.value = s.storage.remindersEnabled;
    PackageInfo.fromPlatform().then((p) => version.value = '${p.version} (${p.buildNumber})');
  }

  bool get myNotify => s.me?.notify ?? true;

  static String graceLabel(int m) =>
      m < 60 ? L10n.tr('minutes_short', {'n': m}) : L10n.tr('hours_short', {'n': m % 60 == 0 ? m ~/ 60 : m / 60});

  Future<void> copyCode() async {
    final code = s.family.value?.joinCode ?? '';
    await Clipboard.setData(ClipboardData(text: code));
    Get.snackbar(
      'copied'.tr,
      'fam_code_copied'.trParams({'code': code}),
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> setNotify(bool v) => s.familyRepo.updateMember(s.familyId, s.uid, {'notify': v});

  Future<void> setReminders(bool v) async {
    remindersOn.value = v;
    await s.setRemindersEnabled(v);
  }

  Future<void> setGrace(int minutes) => s.familyRepo.updateFamily(s.familyId, {'graceMinutes': minutes});

  Future<void> editName() async {
    final ctrl = TextEditingController(text: s.myName.value);
    final ok = await Get.dialog<bool>(
      AlertDialog(
        scrollable: true,
        title: Text('fam_edit_name'.tr),
        content: TextField(controller: ctrl, autofocus: true, textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
          FilledButton(onPressed: () => Get.back(result: true), child: Text('save'.tr)),
        ],
      ),
    );
    final name = ctrl.text.trim();
    ctrl.dispose();
    if (ok == true && name.isNotEmpty) await s.rename(name);
  }

  Future<void> editMeal(BuildContext context, MealModel? meal) async {
    final nameCtrl = TextEditingController(text: meal?.name ?? '');
    var minutes = meal?.timeMinutes ?? 12 * 60;
    final result = await Get.dialog<String>(
      StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          // Scrollable so big text or the keyboard never squeeze it.
          scrollable: true,
          title: Text(meal == null ? 'fam_add_meal'.tr : 'fam_edit_meal'.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LabeledField(
                label: 'fam_meal_name'.tr,
                controller: nameCtrl,
                autofocus: meal == null,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(TimeUtils.format(minutes)),
                trailing: Text('change'.tr),
                onTap: () async {
                  final p = await showTimePicker(context: ctx, initialTime: TimeUtils.fromMinutes(minutes));
                  if (p != null) setState(() => minutes = TimeUtils.toMinutes(p));
                },
              ),
            ],
          ),
          actions: [
            if (meal != null)
              TextButton(
                onPressed: () => Get.back(result: 'delete'),
                child: Text('delete'.tr),
              ),
            TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
            FilledButton(
              onPressed: () => Get.back(result: 'save'),
              child: Text('save'.tr),
            ),
          ],
        ),
      ),
    );
    final name = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (result == 'delete' && meal != null) {
      await s.mealRepo.delete(s.familyId, meal.id);
    } else if (result == 'save' && name.isNotEmpty) {
      await s.mealRepo.save(s.familyId, MealModel(id: meal?.id ?? '', name: name, timeMinutes: minutes));
    }
  }

  Future<void> leave() async {
    final ok = await confirmDialog(
      title: 'fam_leave_title'.tr,
      body: 'fam_leave_body'.tr,
      confirmLabel: 'fam_leave_btn'.tr,
    );
    if (!ok) return;
    await s.familyRepo.leaveFamily(s.familyId, s.uid);
    await Get.find<NotificationService>().cancelAll();
    await BackgroundAlerts.stop();
    await s.storage.prefs.remove(StorageKeys.alertsSeen);
    await s.storage.clearMembership();
    Get.offAllNamed(AppRoutes.onboarding);
  }
}
