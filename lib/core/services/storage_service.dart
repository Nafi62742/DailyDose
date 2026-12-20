import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/member_model.dart';
import '../constants/app_constants.dart';

/// The only place that touches SharedPreferences. Holds which family this
/// phone belongs to and in what role; everything else is in Firestore.
class StorageService extends GetxService {
  late final SharedPreferences _prefs;

  Future<StorageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    return this;
  }

  /// For code that shares these prefs, such as the family alert check.
  SharedPreferences get prefs => _prefs;

  String? get familyId => _prefs.getString(StorageKeys.familyId);
  String? get memberName => _prefs.getString(StorageKeys.memberName);
  MemberRole get role => MemberRole.parse(_prefs.getString(StorageKeys.role));
  bool get isPatient => role == MemberRole.patient;

  /// 'en' or 'bn'; null means follow the phone's language.
  String? get language => _prefs.getString(StorageKeys.language);
  Future<void> setLanguage(String code) => _prefs.setString(StorageKeys.language, code);

  /// TextSizeOption name; null means the default.
  String? get textSize => _prefs.getString(StorageKeys.textSize);
  Future<void> setTextSize(String v) => _prefs.setString(StorageKeys.textSize, v);

  /// ThemeMode name (system, light, dark); null means follow the phone.
  String? get themeMode => _prefs.getString(StorageKeys.themeMode);
  Future<void> setThemeMode(String v) => _prefs.setString(StorageKeys.themeMode, v);

  /// AppPalette id; null means the DailyDose colours.
  String? get palette => _prefs.getString(StorageKeys.palette);
  Future<void> setPalette(String v) => _prefs.setString(StorageKeys.palette, v);

  bool get remindersEnabled => _prefs.getBool(StorageKeys.remindersEnabled) ?? true;

  Future<void> saveMembership({required String familyId, required String name, required MemberRole role}) async {
    await _prefs.setString(StorageKeys.familyId, familyId);
    await _prefs.setString(StorageKeys.memberName, name);
    await _prefs.setString(StorageKeys.role, role.name);
  }

  Future<void> setMemberName(String name) => _prefs.setString(StorageKeys.memberName, name);

  Future<void> setRemindersEnabled(bool v) => _prefs.setBool(StorageKeys.remindersEnabled, v);

  Future<void> clearMembership() async {
    await _prefs.remove(StorageKeys.familyId);
    await _prefs.remove(StorageKeys.role);
  }
}
