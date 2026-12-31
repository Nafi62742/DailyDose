import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/join_code.dart';
import '../../data/models/member_model.dart';
import '../../data/repositories/family_repository.dart';

enum OnboardingMode { create, join }

class OnboardingController extends GetxController {
  final _repo = Get.find<FamilyRepository>();
  final _storage = Get.find<StorageService>();
  final _auth = Get.find<AuthService>();
  final _lang = Get.find<LanguageService>();

  final nameCtrl = TextEditingController();
  final patientNameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();

  final step = 0.obs; // 0: who uses this phone, 1: create/join form
  final role = MemberRole.patient.obs;
  final mode = OnboardingMode.create.obs;
  final busy = false.obs;
  final error = RxnString();

  void chooseRole(MemberRole r) {
    role.value = r;
    // Either role can create or join; this is just the likelier default.
    mode.value = r == MemberRole.patient ? OnboardingMode.create : OnboardingMode.join;
    step.value = 1;
  }

  /// Opens the camera; a scanned invite QR fills in the family code.
  Future<void> scanCode() async {
    final code = await Get.toNamed<String>(AppRoutes.scanCode);
    if (code == null) return;
    codeCtrl.text = code;
    mode.value = OnboardingMode.join;
    error.value = null;
  }

  void back() {
    error.value = null;
    step.value = 0;
  }

  Future<void> submit() async {
    error.value = null;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      error.value = 'err_name'.tr;
      return;
    }
    final isPatient = role.value == MemberRole.patient;
    busy.value = true;
    try {
      // Not signed in yet if the phone was offline when the app started.
      await _auth.ensureSignedIn();
      String? fid;
      if (mode.value == OnboardingMode.create) {
        final patientName = isPatient ? name : patientNameCtrl.text.trim();
        if (patientName.isEmpty) {
          error.value = 'err_patient_name'.tr;
          return;
        }
        fid = await _repo.createFamily(
          uid: _auth.uid,
          memberName: name,
          role: role.value,
          patientName: patientName,
          lang: _lang.code.value,
        );
      } else {
        final code = codeCtrl.text.trim();
        if (JoinCode.parse(code) == null) {
          error.value = 'err_code_len'.tr;
          return;
        }
        fid = await _repo.joinFamily(
          code: code,
          uid: _auth.uid,
          memberName: name,
          role: role.value,
          lang: _lang.code.value,
        );
        if (fid == null) {
          error.value = 'err_code_not_found'.tr;
          return;
        }
      }
      await _storage.saveMembership(familyId: fid, name: name, role: role.value);
      Get.offAllNamed(AppRoutes.main);
    } catch (e) {
      error.value = _isOffline(e) ? 'err_offline'.tr : 'err_generic'.trParams({'error': '$e'});
    } finally {
      busy.value = false;
    }
  }

  /// Firebase Auth and Firestore each have their own code for "no internet".
  static bool _isOffline(Object e) =>
      e is TimeoutException ||
      (e is FirebaseException && const {'network-request-failed', 'unavailable'}.contains(e.code));

  @override
  void onClose() {
    nameCtrl.dispose();
    patientNameCtrl.dispose();
    codeCtrl.dispose();
    super.onClose();
  }
}
