import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/utils/l10n.dart';
import '../../core/utils/net_error.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/log_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/member_model.dart';
import '../../widgets/feedback.dart';
import '../../widgets/labeled_field.dart';
import '../shell/session_controller.dart';
import 'delete_family_dialog.dart';

/// Backs the Family hub and every sub-screen pushed from it (invite,
/// members, meal times, notifications, language).
class FamilyController extends GetxController {
  final s = Get.find<SessionController>();
  final version = ''.obs;
  final remindersOn = true.obs;
  final repeatOn = true.obs;

  static const graceOptions = {
    LogType.medicine: [15, 30, 45, 60, 90, 120],
    LogType.meal: [30, 60, 90, 120, 180],
  };

  @override
  void onInit() {
    super.onInit();
    remindersOn.value = s.storage.remindersEnabled;
    repeatOn.value = s.storage.repeatReminders;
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

  Future<void> setRepeat(bool v) async {
    repeatOn.value = v;
    await s.setRepeatReminders(v);
  }

  Future<void> setGrace(LogType type, int minutes) => s.familyRepo.updateFamily(s.familyId, {
    type == LogType.meal ? 'mealGraceMinutes' : 'medicineGraceMinutes': minutes,
  });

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
      final now = DateTime.now();
      await s.mealRepo.save(
        s.familyId,
        meal?.edited(name: name, timeMinutes: minutes, now: now) ??
            MealModel(id: '', name: name, timeMinutes: minutes, since: now),
      );
    }
  }

  Future<void> leave() async {
    final ok = await confirmDialog(
      title: 'fam_leave_title'.tr,
      body: 'fam_leave_body'.tr,
      confirmLabel: 'fam_leave_btn'.tr,
    );
    if (!ok) return;
    s.closing = true;
    try {
      await savedOrQueued(s.familyRepo.leaveFamily(s.familyId, s.uid));
    } catch (_) {
      s.closing = false;
      rethrow;
    }
    await s.forgetFamily();
  }

  /// Removes another phone, for when it is lost or shouldn't see this any more.
  Future<void> removeMember(MemberModel m) async {
    final ok = await confirmDialog(
      title: 'fam_remove_title'.trParams({'name': m.name}),
      body: (m.role == MemberRole.patient ? 'fam_remove_body_patient' : 'fam_remove_body').tr,
      confirmLabel: 'fam_remove_btn'.tr,
    );
    if (ok) await _changeCode(removeUid: m.uid, done: 'fam_removed'.trParams({'name': m.name}));
  }

  Future<void> newCode() async {
    final ok = await confirmDialog(
      title: 'fam_new_code_title'.tr,
      body: 'fam_new_code_body'.tr,
      confirmLabel: 'fam_new_code_btn'.tr,
    );
    if (ok) await _changeCode(done: 'fam_new_code_done'.tr);
  }

  final changingCode = false.obs;
  Future<void> _changeCode({String? removeUid, required String done}) async {
    if (changingCode.value) return;
    changingCode.value = true;
    var message = done;
    try {
      await s.familyRepo.changeCode(s.familyId, s.family.value?.joinCode ?? '', removeUid: removeUid);
    } catch (e) {
      message = isOfflineError(e) ? 'err_offline'.tr : 'err_generic'.trParams({'error': '$e'});
    } finally {
      changingCode.value = false;
    }
    Get.snackbar('app_name'.tr, message, snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
  }

  /// Also for removing members and changing the code. Only the patient, or
  /// whoever set the family up (see firestore.rules).
  bool get canDeleteFamily => s.me?.role == MemberRole.patient || s.family.value?.createdBy == s.uid;

  /// Deletes everything, for everyone. Typing the family code first keeps it
  /// from happening by a stray tap.
  Future<void> deleteFamily() async {
    final code = s.family.value?.joinCode ?? '';
    if (code.isEmpty) return;
    await Get.dialog<void>(
      DeleteFamilyDialog(code: code, onDelete: () => _deleteEverything(code)),
      barrierDismissible: false,
    );
  }

  /// Returns what went wrong, or null once the family is gone.
  Future<String?> _deleteEverything(String code) async {
    s.closing = true;
    try {
      await s.familyRepo.deleteFamily(s.familyId, code);
    } catch (e) {
      s.closing = false;
      return isOfflineError(e) ? 'err_offline'.tr : 'err_generic'.trParams({'error': '$e'});
    }
    await s.forgetFamily(message: 'fam_deleted'.tr);
    // Last: the family screens need the account until they are gone.
    await s.auth.deleteAccount();
    return null;
  }
}
