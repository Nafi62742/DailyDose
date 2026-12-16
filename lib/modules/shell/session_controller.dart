import 'dart:async';

import 'package:get/get.dart';

import '../../core/services/auth_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/push_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/family_model.dart';
import '../../data/models/meal_model.dart';
import '../../data/models/medicine_model.dart';
import '../../data/models/member_model.dart';
import '../../data/repositories/family_repository.dart';
import '../../data/repositories/log_repository.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/medicine_repository.dart';

/// Live family state shared by every tab: the family doc, members,
/// medicines and meal times, all bound to Firestore streams.
///
/// On the patient's phone it also keeps the local reminders in sync: when
/// anyone in the family adds a medicine or moves a meal time (or this phone
/// switches language), the patient's alarms are rebuilt automatically.
class SessionController extends GetxController {
  final familyRepo = Get.find<FamilyRepository>();
  final medicineRepo = Get.find<MedicineRepository>();
  final mealRepo = Get.find<MealRepository>();
  final logRepo = Get.find<LogRepository>();
  final storage = Get.find<StorageService>();
  final auth = Get.find<AuthService>();
  final language = Get.find<LanguageService>();
  final _notifications = Get.find<NotificationService>();

  late final String familyId = storage.familyId!;
  String get uid => auth.uid;
  final myName = ''.obs;
  bool get isPatient => storage.isPatient;

  final family = Rxn<FamilyModel>();
  final members = <MemberModel>[].obs;
  final medicines = <MedicineModel>[].obs;
  final meals = <MealModel>[].obs;
  final medicinesLoaded = false.obs;
  final mealsLoaded = false.obs;

  Timer? _rescheduleDebounce;

  DateTime get now => TimeUtils.familyNow(family.value?.utcOffsetMinutes);
  String get todayKey => TimeUtils.dateKey(now);
  String get patientName => family.value?.patientName ?? 'role_patient'.tr;
  MemberModel? get me => members.firstWhereOrNull((m) => m.uid == uid);

  @override
  void onInit() {
    super.onInit();
    myName.value = storage.memberName ?? '';
    family.bindStream(familyRepo.watchFamily(familyId));
    members.bindStream(familyRepo.watchMembers(familyId));
    medicines.bindStream(medicineRepo.watchAll(familyId));
    meals.bindStream(mealRepo.watchAll(familyId));
    once(medicines, (_) => medicinesLoaded.value = true);
    once(meals, (_) => mealsLoaded.value = true);

    if (isPatient) {
      familyRepo.updatePatientOffset(familyId);
      ever(medicines, (_) => _scheduleReminders());
      ever(meals, (_) => _scheduleReminders());
    }
    // Pushes are written server-side in the member's language.
    ever(language.code, (String code) {
      familyRepo.updateMember(familyId, uid, {'lang': code});
      if (isPatient) _scheduleReminders();
    });
    _setUpNotifications();
  }

  Future<void> _setUpNotifications() async {
    await _notifications.requestPermission();
    if (isPatient) await _notifications.requestExactAlarms();
    await Get.find<PushService>().register(familyId: familyId, uid: uid);
    // Older members (or a language changed while offline) catch up here.
    if (me?.lang != language.code.value) {
      familyRepo.updateMember(familyId, uid, {'lang': language.code.value});
    }
  }

  void _scheduleReminders() {
    _rescheduleDebounce?.cancel();
    _rescheduleDebounce = Timer(const Duration(milliseconds: 600), () {
      if (!storage.remindersEnabled) {
        _notifications.cancelAll();
        return;
      }
      _notifications.rescheduleAll(medicines: medicines, meals: meals);
    });
  }

  Future<void> setRemindersEnabled(bool v) async {
    await storage.setRemindersEnabled(v);
    _scheduleReminders();
  }

  Future<void> rename(String name) async {
    myName.value = name;
    await storage.setMemberName(name);
    await familyRepo.updateMember(familyId, uid, {'name': name});
  }

  @override
  void onClose() {
    _rescheduleDebounce?.cancel();
    super.onClose();
  }
}
