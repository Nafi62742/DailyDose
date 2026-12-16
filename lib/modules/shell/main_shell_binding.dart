import 'package:get/get.dart';

import '../family/family_controller.dart';
import '../history/history_controller.dart';
import '../medicines/medicines_controller.dart';
import '../today/today_controller.dart';
import 'main_shell_controller.dart';
import 'session_controller.dart';

/// All four tabs live in one IndexedStack, so every controller is put up
/// front (not lazily) — they all need to exist when the shell builds.
class MainShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SessionController());
    Get.put(MainShellController());
    Get.put(TodayController());
    Get.put(MedicinesController());
    Get.put(HistoryController());
    Get.put(FamilyController());
  }
}
