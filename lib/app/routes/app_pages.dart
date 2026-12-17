import 'package:get/get.dart';

import '../../modules/family/screens/invite_view.dart';
import '../../modules/family/screens/language_view.dart';
import '../../modules/family/screens/text_size_view.dart';
import '../../modules/family/screens/meal_times_view.dart';
import '../../modules/family/screens/members_view.dart';
import '../../modules/family/screens/notifications_view.dart';
import '../../modules/history/day_detail_view.dart';
import '../../modules/medicines/medicine_detail_controller.dart';
import '../../modules/medicines/medicine_detail_view.dart';
import '../../modules/medicines/medicine_form_controller.dart';
import '../../modules/medicines/medicine_form_view.dart';
import '../../modules/onboarding/onboarding_controller.dart';
import '../../modules/onboarding/onboarding_view.dart';
import '../../modules/scan/scan_code_view.dart';
import '../../modules/shell/main_shell_binding.dart';
import '../../modules/shell/main_shell_view.dart';
import 'app_routes.dart';

/// Sub-screens pushed from a tab reuse that tab's controller (already alive
/// in the shell), so only the medicine screens need bindings of their own.
class AppPages {
  static final pages = [
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => OnboardingController())),
    ),
    GetPage(name: AppRoutes.main, page: () => const MainShellView(), binding: MainShellBinding()),
    GetPage(
      name: AppRoutes.medicineForm,
      page: () => const MedicineFormView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => MedicineFormController())),
    ),
    GetPage(
      name: AppRoutes.medicineDetail,
      page: () => const MedicineDetailView(),
      binding: BindingsBuilder(() => Get.lazyPut(() => MedicineDetailController())),
    ),
    GetPage(name: AppRoutes.dayDetail, page: () => const DayDetailView()),
    GetPage(name: AppRoutes.invite, page: () => const InviteView()),
    GetPage(name: AppRoutes.members, page: () => const MembersView()),
    GetPage(name: AppRoutes.mealTimes, page: () => const MealTimesView()),
    GetPage(name: AppRoutes.notifications, page: () => const NotificationsView()),
    GetPage(name: AppRoutes.language, page: () => const LanguageView()),
    GetPage(name: AppRoutes.textSize, page: () => const TextSizeView()),
    GetPage(name: AppRoutes.scanCode, page: () => const ScanCodeView()),
  ];
}
