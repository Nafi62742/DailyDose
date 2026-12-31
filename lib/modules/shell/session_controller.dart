import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/language_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/alerts/alert_runner.dart';
import '../../core/alerts/background_alerts.dart';
import '../../core/alerts/reminder_planner.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/family_model.dart';
import '../../data/models/log_model.dart';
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

  // Live family alerts while the app is open (see [_startLiveAlerts]).
  AlertRunner? _alerts;
  StreamSubscription<List<LogModel>>? _logSub;
  String? _logDay;
  final _recentLogs = <LogModel>[];
  Timer? _alertTimer;
  Timer? _checkDebounce;
  bool _checking = false;
  Set<String> _done = {};

  /// Set while the family is being left or deleted, so nothing is recorded or
  /// scheduled any more.
  bool closing = false;

  DateTime get now => family.value?.now ?? DateTime.now();
  String get todayKey => TimeUtils.dateKey(now);
  String get patientName => family.value?.patientName ?? 'role_patient'.tr;
  MemberModel? get me => members.firstWhereOrNull((m) => m.uid == uid);

  @override
  void onInit() {
    super.onInit();
    myName.value = storage.memberName ?? '';
    // When this phone is removed or the family deleted, every stream is refused.
    family.bindStream(familyRepo.watchFamily(familyId).handleError((_) => _checkOut()));
    members.bindStream(familyRepo.watchMembers(familyId).handleError(_ignore));
    // Removed while the app is open: known before the server refuses anything.
    ever(members, (List<MemberModel> list) {
      if (list.isNotEmpty && me == null) _checkOut();
    });
    medicines.bindStream(medicineRepo.watchAll(familyId).handleError(_ignore));
    meals.bindStream(mealRepo.watchAll(familyId).handleError(_ignore));
    ever(family, (f) {
      if (f != null && f.joinCode.isNotEmpty && f.joinCode != storage.joinCode) storage.setJoinCode(f.joinCode);
    });
    once(medicines, (_) => medicinesLoaded.value = true);
    once(meals, (_) => mealsLoaded.value = true);

    if (isPatient) {
      familyRepo.updatePatientClock(familyId);
      ever(medicines, (_) => _scheduleReminders());
      ever(meals, (_) => _scheduleReminders());
    }
    ever(language.code, (String code) {
      familyRepo.updateMember(familyId, uid, {'lang': code});
      if (isPatient) _scheduleReminders();
    });
    _setUpNotifications();
    _startLiveAlerts();
  }

  /// While the app is open, alerts come straight from the live data: a
  /// change in today's entries is announced within seconds, and a minute
  /// timer records doses that just became missed.
  void _startLiveAlerts() {
    if (!Get.isRegistered<LiveAlerts>()) return;
    _alerts = Get.find<LiveAlerts>().runnerFor(familyId: familyId, uid: uid);
    _followLogs();
    _alertTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _followLogs();
      _queueAlertCheck();
    });
    ever(medicines, (_) => _queueAlertCheck());
    ever(meals, (_) => _queueAlertCheck());
  }

  /// (Re)subscribes to today's and yesterday's entries (a late-night dose is
  /// only missed after midnight); the days roll over at midnight.
  void _followLogs() {
    if (_logDay == todayKey) return;
    _logDay = todayKey;
    _logSub?.cancel();
    _recentLogs.clear();
    _logSub = logRepo.watchSince(familyId, TimeUtils.dateKey(TimeUtils.dayBefore(now))).listen((logs) {
      _recentLogs
        ..clear()
        ..addAll(logs);
      _queueAlertCheck();
      if (isPatient) _stopMarkedReminders();
    }, onError: _ignore);
  }

  /// Marked here or by someone else: it shouldn't ring any more. Unmarked
  /// again: it should.
  void _stopMarkedReminders() {
    if (closing || !storage.remindersEnabled || !medicinesLoaded.value || !mealsLoaded.value) return;
    final done = ReminderPlanner.doneIds(_recentLogs);
    final undone = _done.any((id) => !done.contains(id) && id.startsWith(todayKey));
    _done = done;
    if (undone) return _scheduleReminders();
    _notifications.clearMarked(logs: [..._recentLogs], medicines: [...medicines], meals: [...meals]);
  }

  static void _ignore(Object _) {}

  Future<void> _checkOut() async {
    if (closing) return;
    try {
      final out = await familyRepo.isOut(familyId, uid, family.value?.joinCode ?? storage.joinCode);
      if (out && !closing) await forgetFamily(message: 'fam_out'.tr);
    } catch (_) {
      // Offline: checked again next time the app opens.
    }
  }

  /// Takes this phone out of the family: no more reminders or alerts, and
  /// back to the start.
  Future<void> forgetFamily({String? message}) async {
    closing = true;
    _rescheduleDebounce?.cancel();
    _checkDebounce?.cancel();
    await _notifications.cancelAll();
    await BackgroundAlerts.stop();
    await storage.clearMembership();
    Get.offAllNamed(AppRoutes.onboarding);
    if (message != null) {
      Get.snackbar('app_name'.tr, message, snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    }
  }

  void _queueAlertCheck() {
    _checkDebounce?.cancel();
    _checkDebounce = Timer(const Duration(seconds: 2), _runAlertCheck);
  }

  Future<void> _runAlertCheck() async {
    final f = family.value;
    final runner = _alerts;
    if (runner == null || f == null || !medicinesLoaded.value || !mealsLoaded.value || _checking || closing) return;
    _checking = true;
    try {
      await runner.check(family: f, me: me, medicines: medicines, meals: meals, logs: [..._recentLogs]);
    } catch (e) {
      // Next minute's check tries again.
    } finally {
      _checking = false;
    }
  }

  Future<void> _setUpNotifications() async {
    await _notifications.requestPermission();
    if (isPatient) await _notifications.requestExactAlarms();
    await BackgroundAlerts.start();
    // A language changed while offline catches up here.
    if (me?.lang != language.code.value) {
      familyRepo.updateMember(familyId, uid, {'lang': language.code.value});
    }
  }

  void _scheduleReminders() {
    _rescheduleDebounce?.cancel();
    if (closing) return;
    _rescheduleDebounce = Timer(const Duration(milliseconds: 600), () {
      if (!storage.remindersEnabled) {
        _notifications.cancelAll();
        return;
      }
      _notifications.rescheduleAll(medicines: medicines, meals: meals, done: ReminderPlanner.doneIds(_recentLogs));
      _stopMarkedReminders();
      storage.prefs.setString(StorageKeys.remindersDay, TimeUtils.dateKey(DateTime.now()));
    });
  }

  Future<void> setRemindersEnabled(bool v) async {
    await storage.setRemindersEnabled(v);
    _scheduleReminders();
  }

  Future<void> setRepeatReminders(bool v) async {
    await storage.setRepeatReminders(v);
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
    _alertTimer?.cancel();
    _checkDebounce?.cancel();
    _logSub?.cancel();
    super.onClose();
  }
}
