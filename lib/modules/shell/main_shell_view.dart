import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../widgets/app_nav_bar.dart';
import '../family/family_view.dart';
import '../history/history_view.dart';
import '../medicines/medicines_view.dart';
import '../today/today_controller.dart';
import '../today/today_view.dart';
import 'main_shell_controller.dart';

class MainShellView extends GetView<MainShellController> {
  const MainShellView({super.key});

  @override
  Widget build(BuildContext context) {
    final today = Get.find<TodayController>();
    return Obx(() => Scaffold(
          body: IndexedStack(
            index: controller.tab.value,
            children: const [TodayView(), MedicinesView(), HistoryView(), FamilyView()],
          ),
          bottomNavigationBar: AppNavBar(
            selectedIndex: controller.tab.value,
            onSelected: controller.changeTab,
            items: [
              AppNavItem(
                icon: Icons.today_outlined,
                selectedIcon: Icons.today_rounded,
                label: 'tab_today'.tr,
                badge: today.attentionCount,
              ),
              AppNavItem(
                icon: Icons.medication_outlined,
                selectedIcon: Icons.medication_rounded,
                label: 'tab_medicines'.tr,
              ),
              AppNavItem(
                icon: Icons.insights_outlined,
                selectedIcon: Icons.insights_rounded,
                label: 'tab_history'.tr,
              ),
              AppNavItem(
                icon: Icons.group_outlined,
                selectedIcon: Icons.group_rounded,
                label: 'tab_family'.tr,
              ),
            ],
          ),
        ));
  }
}
