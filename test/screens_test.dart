import 'dart:async';

import 'package:dailydose/app/routes/app_pages.dart';
import 'package:dailydose/app/routes/app_routes.dart';
import 'package:dailydose/app/theme/app_theme.dart';
import 'package:dailydose/app/translations/app_translations.dart';
import 'package:dailydose/core/services/auth_service.dart';
import 'package:dailydose/core/services/language_service.dart';
import 'package:dailydose/core/services/notification_service.dart';
import 'package:dailydose/core/services/storage_service.dart';
import 'package:dailydose/core/services/text_size_service.dart';
import 'package:dailydose/core/services/theme_service.dart';
import 'package:dailydose/core/utils/time_utils.dart';
import 'package:dailydose/core/voice/voice_input.dart';
import 'package:dailydose/data/models/family_model.dart';
import 'package:dailydose/data/models/log_model.dart';
import 'package:dailydose/data/models/meal_model.dart';
import 'package:dailydose/data/models/medicine_model.dart';
import 'package:dailydose/data/models/member_model.dart';
import 'package:dailydose/data/repositories/family_repository.dart';
import 'package:dailydose/data/repositories/log_repository.dart';
import 'package:dailydose/data/repositories/meal_repository.dart';
import 'package:dailydose/data/repositories/medicine_repository.dart';
import 'package:dailydose/modules/family/family_controller.dart';
import 'package:dailydose/modules/medicines/medicine_detail_controller.dart';
import 'package:dailydose/modules/medicines/medicine_form_controller.dart';
import 'package:dailydose/modules/onboarding/onboarding_controller.dart';
import 'package:dailydose/modules/shell/main_shell_controller.dart';
import 'package:dailydose/modules/today/today_controller.dart';
import 'package:dailydose/modules/today/voice_sheet.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens every screen of the app on a small phone (360×740dp) at each text
/// size, up to the largest the app allows, in English and Bangla, with long
/// names everywhere. Fails if anything overflows, or if any text is cut off
/// (ellipsized, faded or clipped to fewer lines than it needs).
///
/// Firebase is replaced by in-memory fakes, so this runs as a normal test.

// ---------------------------------------------------------------- fakes ----

const _fid = 'fam1';
const _uid = 'me';

final _today = TimeUtils.dateKey(DateTime.now());
final _yesterday = TimeUtils.dateKey(DateTime.now().subtract(const Duration(days: 1)));

const _medicines = [
  MedicineModel(
    id: 'm1',
    name: 'Metformin Hydrochloride Extended Release',
    dosage: '500 mg, 1 tablet',
    times: [8 * 60, 14 * 60, 21 * 60],
    foodTiming: FoodTiming.after,
    prescribedBy: 'Dr. Example Longname Physician, Example City Hospital',
    notes: 'Take with a full glass of water. Do not crush or chew the tablet.',
    // Low: 4 left at 3 a day shows the Today warning and red labels.
    stock: 4,
  ),
  MedicineModel(
    id: 'm2',
    name: 'Amlodipine',
    dosage: '5 mg',
    times: [9 * 60],
    foodTiming: FoodTiming.before,
    stock: 27.5,
    perDose: 0.5,
  ),
  MedicineModel(id: 'm3', name: 'Vitamin D3', dosage: '1000 IU', times: [13 * 60], active: false),
  // A course with both ends far away, and one that has finished.
  MedicineModel(
    id: 'm4',
    name: 'Amoxicillin Clavulanate',
    dosage: '625 mg',
    times: [9 * 60, 21 * 60],
    startDate: '2099-01-01',
    endDate: '2099-01-07',
  ),
  MedicineModel(
    id: 'm6',
    name: 'Paracetamol Extra Strength Painkiller',
    dosage: '500 mg, 1 or 2 tablets',
    times: [],
    asNeeded: true,
    minGapMinutes: 6 * 60,
    stock: 2,
  ),
  MedicineModel(id: 'm5', name: 'Azithromycin', dosage: '500 mg', times: [9 * 60], endDate: '2020-01-05'),
];

const _meals = [
  MealModel(id: 'b', name: 'Breakfast with tea', timeMinutes: 8 * 60),
  MealModel(id: 'l', name: 'Lunch', timeMinutes: 13 * 60 + 30),
  MealModel(id: 'd', name: 'Dinner', timeMinutes: 21 * 60),
];

LogModel _log(String day, LogType type, String ref, String name, int slot, LogStatus status) => LogModel(
  id: LogModel.docId(day, type, ref, slot),
  dateKey: day,
  type: type,
  refId: ref,
  refName: name,
  slotMinutes: slot,
  status: status,
  at: DateTime.now(),
  byUid: 'other',
  byName: 'Patient Longname Example',
);

final _logs = [
  _log(_today, LogType.medicine, 'm1', _medicines[0].name, 8 * 60, LogStatus.taken),
  _log(_today, LogType.meal, 'b', 'Breakfast with tea', 8 * 60, LogStatus.taken),
  _log(_today, LogType.medicine, 'm2', 'Amlodipine', 9 * 60, LogStatus.missed),
  _log(_yesterday, LogType.medicine, 'm1', _medicines[0].name, 8 * 60, LogStatus.taken),
  _log(_yesterday, LogType.medicine, 'm1', _medicines[0].name, 14 * 60, LogStatus.skipped),
  _log(_yesterday, LogType.medicine, 'm1', _medicines[0].name, 21 * 60, LogStatus.missed),
  _log(_yesterday, LogType.meal, 'l', 'Lunch', 13 * 60 + 30, LogStatus.taken),
];

/// The as-needed medicine, taken [ago].
LogModel _neededLog(Duration ago) {
  final at = DateTime.now().subtract(ago);
  return LogModel(
    id: 'needed',
    dateKey: _today,
    type: LogType.medicine,
    refId: 'm6',
    refName: 'Paracetamol Extra Strength Painkiller',
    slotMinutes: at.hour * 60 + at.minute,
    status: LogStatus.taken,
    byName: 'Caregiver Test Person',
    takenAt: at,
  );
}

class _FakeFamilyRepo extends FamilyRepository {
  @override
  Stream<FamilyModel> watchFamily(String fid) => Stream.value(
    const FamilyModel(id: _fid, name: 'Family', patientName: 'Patient Longname Example', joinCode: 'K7MQ2P'),
  );
  final members = StreamController<List<MemberModel>>();
  static const everyone = [
    MemberModel(uid: _uid, name: 'Patient Longname Example', role: MemberRole.patient),
    MemberModel(uid: 'son', name: 'Caregiver Test Person', role: MemberRole.caregiver),
    MemberModel(uid: 'dau', name: 'Relative', role: MemberRole.caregiver, notify: false),
  ];
  @override
  Stream<List<MemberModel>> watchMembers(String fid) => (members..add(everyone)).stream;

  /// Who was removed with each new code; null when only the code changed.
  final codeChanges = <String?>[];
  Object? changeError;
  @override
  Future<void> changeCode(String fid, String oldCode, {String? removeUid}) async {
    if (changeError != null) throw changeError!;
    expect(oldCode, 'K7MQ2P');
    codeChanges.add(removeUid);
  }

  /// What the server says about this phone's membership.
  var out = false;
  @override
  Future<bool> isOut(String fid, String uid, String? joinCode) async => out;
  @override
  Future<void> updatePatientClock(String fid) async {}
  @override
  Future<void> updateMember(String fid, String uid, Map<String, dynamic> data) async {}

  /// What deleting does: null works, otherwise it is thrown.
  Object? deleteError;
  var deleted = 0;
  @override
  Future<void> deleteFamily(String fid, String joinCode) async {
    if (deleteError != null) throw deleteError!;
    deleted++;
  }

  @override
  Future<void> updateFamily(String fid, Map<String, dynamic> data) async {}
}

class _FakeMedicineRepo extends MedicineRepository {
  @override
  Stream<List<MedicineModel>> watchAll(String fid) => Stream.value(_medicines);

  /// Whether each saved edit wrote the pill count.
  final stockWrites = <bool>[];
  @override
  Future<void> update(String fid, MedicineModel m, {required bool stockChanged}) async {
    stockWrites.add(stockChanged);
    saved.add(m);
    if (offline) await Completer<void>().future;
  }

  final saved = <MedicineModel>[];

  /// Offline, Firestore keeps a write but its future doesn't complete.
  var offline = false;
  final deleted = <String>[];
  @override
  Future<void> delete(String fid, String id) async {
    deleted.add(id);
    if (offline) await Completer<void>().future;
  }
}

class _FakeMealRepo extends MealRepository {
  @override
  Stream<List<MealModel>> watchAll(String fid) => Stream.value(_meals);
}

class _FakeLogRepo extends LogRepository {
  /// What was marked: "medicine Napa taken 2026-01-31".
  final marked = <String>[];
  @override
  Future<void> mark({
    required String fid,
    required String dateKey,
    required LogType type,
    required String refId,
    required String refName,
    required int slotMinutes,
    required LogStatus status,
    required String byUid,
    required String byName,
    String? detail,
    double stockChange = 0,
    DateTime? takenAt,
  }) async {
    marked.add('${type.name} $refName ${status.name} $dateKey');
    if (takenAt != null) extra.add('$takenAt $stockChange');
  }

  /// Doses marked as "as needed".
  final extra = <String>[];

  /// How long ago the as-needed medicine was taken.
  var neededAgo = const Duration(hours: 1);

  @override
  Stream<List<LogModel>> watchDay(String fid, String dateKey) =>
      Stream.value(_logs.where((l) => l.dateKey == dateKey).toList());
  @override
  Stream<List<LogModel>> watchSince(String fid, String fromDateKey) => Stream.value([..._logs, _neededLog(neededAgo)]);
}

/// A microphone that hears whatever the test says.
class _FakeVoice extends VoiceInput {
  late ValueChanged<String> say;
  late ValueChanged<VoiceProblem?> end;
  String? language;
  var cancelled = 0;
  @override
  Future<void> start({
    required String language,
    required ValueChanged<String> onWords,
    required ValueChanged<double> onLevel,
    required ValueChanged<VoiceProblem?> onEnd,
  }) async {
    this.language = language;
    say = onWords;
    end = onEnd;
  }

  @override
  Future<void> stop() async => end(null);
  @override
  Future<void> cancel() async => cancelled++;
}

class _FakeAuth extends AuthService {
  var accountDeleted = false;
  @override
  Future<void> deleteAccount() async => accountDeleted = true;
  @override
  String get uid => _uid;
}

class _OfflineAuth extends AuthService {
  @override
  Future<void> ensureSignedIn() async => throw FirebaseException(plugin: 'auth', code: 'network-request-failed');
}

class _FakeNotifications extends NotificationService {
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> requestExactAlarms() async {}
  @override
  Future<void> rescheduleAll({
    required List<MedicineModel> medicines,
    required List<MealModel> meals,
    Set<String> done = const {},
  }) async {}
  @override
  Future<void> cancelAll() async {}
}

Future<void> _setUp(Locale lang, {required bool member}) async {
  Get.reset();
  Get.testMode = true;
  SharedPreferences.setMockInitialValues({
    if (member) 'family_id': _fid,
    'member_name': 'Patient Longname Example',
    'member_role': 'patient',
    'language': lang.languageCode,
  });
  PackageInfo.setMockInitialValues(
    appName: 'DailyDose',
    packageName: 'com.dailydose.dailydose',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  await Get.putAsync(() => StorageService().init(), permanent: true);
  Get.put(LanguageService().init(), permanent: true);
  Get.put(TextSizeService(), permanent: true);
  Get.put(ThemeService(), permanent: true);
  Get.put<AuthService>(_FakeAuth(), permanent: true);
  Get.put<NotificationService>(_FakeNotifications(), permanent: true);
  Get.put<FamilyRepository>(_FakeFamilyRepo(), permanent: true);
  Get.put<MedicineRepository>(_FakeMedicineRepo(), permanent: true);
  Get.put<MealRepository>(_FakeMealRepo(), permanent: true);
  Get.put<LogRepository>(_FakeLogRepo(), permanent: true);
  Get.put<VoiceInput>(_FakeVoice(), permanent: true);
}

Widget _app(Locale lang, double scale, String initialRoute) => GetMaterialApp(
  theme: AppTheme.light,
  translations: AppTranslations(),
  locale: lang,
  fallbackLocale: AppTranslations.english,
  supportedLocales: AppTranslations.supported,
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  getPages: AppPages.pages,
  initialRoute: initialRoute,
  // Same place the real app applies its text scale.
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
);

// ------------------------------------------------------------- checking ----

/// Fails on layout overflow and on any text cut short.
void _expectNothingCut(WidgetTester tester, String screen) {
  final error = tester.takeException();
  // Full details (which widget, its constraints) for an overflow.
  final detail = error is FlutterError ? error.toStringDeep() : '$error';
  expect(error, isNull, reason: '$screen: $detail');
  for (final p in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(
      p.didExceedMaxLines,
      isFalse,
      reason: '$screen: text cut off: "${p.text.toPlainText()}" (maxLines ${p.maxLines}, overflow ${p.overflow})',
    );
  }
}

Future<void> _open(WidgetTester tester, String route, {dynamic arguments}) async {
  unawaited(Get.toNamed(route, arguments: arguments));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  Get.back();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  testWidgets('editing a medicine only writes the pill count if it was changed', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final repo = Get.find<MedicineRepository>() as _FakeMedicineRepo;

    await _open(tester, AppRoutes.medicineForm, arguments: _medicines[0]);
    var form = Get.find<MedicineFormController>();
    form.notesCtrl.text = 'New note';
    await form.save();
    await tester.pumpAndSettle();
    expect(repo.stockWrites, [false]);
    expect(repo.saved.last.timesSince, isEmpty);

    await _open(tester, AppRoutes.medicineForm, arguments: _medicines[0]);
    form = Get.find<MedicineFormController>();
    form.stockCtrl.text = '30';
    // Only a new time counts from now; the others were due all along.
    form.times.add(13 * 60 + 5);
    await form.save();
    await tester.pumpAndSettle();
    expect(repo.stockWrites, [false, true]);
    expect(repo.saved.last.timesSince.keys, [13 * 60 + 5]);

    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('saving and deleting a medicine offline still closes the page', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final repo = (Get.find<MedicineRepository>() as _FakeMedicineRepo)..offline = true;

    await _open(tester, AppRoutes.medicineForm, arguments: _medicines[0]);
    final form = Get.find<MedicineFormController>();
    unawaited(form.save());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(repo.saved, hasLength(1));
    expect(Get.currentRoute, AppRoutes.main);

    await _open(tester, AppRoutes.medicineDetail, arguments: 'm1');
    unawaited(Get.find<MedicineDetailController>().delete());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(repo.deleted, ['m1']);
    expect(Get.currentRoute, AppRoutes.main);

    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('removing a member asks first and changes the code', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final repo = Get.find<FamilyRepository>() as _FakeFamilyRepo;
    final remove = find.byIcon(Icons.person_remove_outlined);

    await _open(tester, AppRoutes.members);
    // Not on your own row.
    expect(remove, findsNWidgets(2));
    await tester.tap(remove.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.codeChanges, isEmpty);

    repo.changeError = FirebaseException(plugin: 'firestore', code: 'unavailable');
    await tester.tap(remove.first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No internet connection. Connect and try again.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    repo.changeError = null;
    await tester.tap(remove.first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.codeChanges, ['son']);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a removed phone goes back to the start, but only if the server agrees', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final repo = Get.find<FamilyRepository>() as _FakeFamilyRepo;
    final storage = Get.find<StorageService>();

    repo.members.add(_FakeFamilyRepo.everyone.sublist(1));
    await tester.pumpAndSettle();
    expect(storage.familyId, _fid);

    repo.out = true;
    repo.members.add(_FakeFamilyRepo.everyone.sublist(2));
    await tester.pumpAndSettle();
    expect(storage.familyId, isNull);
    expect(Get.currentRoute, AppRoutes.onboarding);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a new phone that is offline opens, and says so on create', (tester) async {
    await _setUp(AppTranslations.english, member: false);
    await Get.delete<AuthService>(force: true);
    Get.put<AuthService>(await _OfflineAuth().init(), permanent: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.onboarding));
    await tester.pumpAndSettle();

    final c = Get.find<OnboardingController>();
    c.chooseRole(MemberRole.patient);
    c.nameCtrl.text = 'Mom';
    await c.submit();
    await tester.pumpAndSettle();
    expect(c.error.value, 'No internet connection. Connect and try again.');
    expect(c.busy.value, isFalse);
    await Get.deleteAll(force: true);
  });

  testWidgets('deleting the family needs its code, and survives being offline', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final repo = Get.find<FamilyRepository>() as _FakeFamilyRepo;
    final family = Get.find<FamilyController>();
    final storage = Get.find<StorageService>();
    final confirm = find.widgetWithText(FilledButton, 'Delete everything');

    Future<void> openAndType(String code) async {
      unawaited(family.deleteFamily());
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextField).last, code);
      await tester.pump();
    }

    Get.snackbar('DailyDose', 'A message that is still showing');
    await openAndType('WRONG1');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.deleted, 0);
    expect(confirm, findsNothing);

    repo.deleteError = FirebaseException(plugin: 'firestore', code: 'unavailable');
    await openAndType('K7MQ2P');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('No internet connection. Connect and try again.'), findsOneWidget);
    // Still open and ready to try again, not stuck on its spinner.
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    expect(storage.familyId, _fid);
    expect(family.s.closing, isFalse);

    repo.deleteError = null;
    await tester.enterText(find.byType(TextField).last, 'k7mq2p');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.deleted, 1);
    expect(storage.familyId, isNull);
    expect(Get.currentRoute, AppRoutes.onboarding);
    expect((Get.find<AuthService>() as _FakeAuth).accountDeleted, isTrue);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  for (final (ago, tooSoon) in [(const Duration(hours: 1), true), (const Duration(hours: 7), false)]) {
    testWidgets('an as-needed dose ${ago.inHours} h after the last ${tooSoon ? 'warns first' : 'is just saved'}', (
      tester,
    ) async {
      await _setUp(AppTranslations.english, member: true);
      final repo = Get.find<LogRepository>() as _FakeLogRepo..neededAgo = ago;
      await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
      await tester.pumpAndSettle();
      final take = find.text('Took it now');
      await tester.scrollUntilVisible(take, 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(take);
      await tester.pumpAndSettle();
      expect(find.textContaining('Wait until'), tooSoon ? findsOneWidget : findsNothing);

      await tester.tap(take);
      await tester.pumpAndSettle();
      if (tooSoon) {
        expect(repo.marked, isEmpty);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(repo.marked, isEmpty);
        await tester.tap(take);
        await tester.pumpAndSettle();
        await tester.tap(find.text('It was taken'));
        await tester.pumpAndSettle();
      }
      expect(repo.marked, ['medicine Paracetamol Extra Strength Painkiller taken $_today']);
      // One pill less, and it carries the moment it was taken.
      expect(repo.extra.single, endsWith(' -1.0'));
      // A double tap in the same minute counts once.
      Get.find<TodayController>().takeNow(_medicines[4]);
      expect(repo.marked, hasLength(1));
      await Get.deleteAll(force: true);
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('an as-needed medicine needs a chosen gap, and saves no times', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final repo = Get.find<MedicineRepository>() as _FakeMedicineRepo;
    await _open(tester, AppRoutes.medicineForm, arguments: _medicines[1]);
    final form = Get.find<MedicineFormController>()..asNeeded.value = true;
    await form.save();
    expect(form.error.value, 'Choose the least time between doses.');
    expect(repo.saved, isEmpty);
    form.gapHours.value = 4;
    await form.save();
    await tester.pumpAndSettle();
    expect(repo.saved.single.toMap(), containsPair('times', isEmpty));
    expect(repo.saved.single.minGapMinutes, 240);
    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('speaking only saves the dose that is then tapped', (tester) async {
    await _setUp(AppTranslations.english, member: true);
    await tester.pumpWidget(_app(AppTranslations.english, 1, AppRoutes.main));
    await tester.pumpAndSettle();
    final voice = Get.find<VoiceInput>() as _FakeVoice;
    final marked = (Get.find<LogRepository>() as _FakeLogRepo).marked;

    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(voice.language, 'en');
    voice.say('I took Amlodipine');
    await tester.pump();
    expect(marked, isEmpty);
    voice.end(null);
    await tester.pumpAndSettle();
    expect(marked, isEmpty);
    expect(find.text('Save this?'), findsOneWidget);
    expect(find.text('Skipped it'), findsNothing);

    await tester.tap(find.text('Yes, taken'));
    await tester.pumpAndSettle();
    expect(marked, ['medicine Amlodipine taken $_today']);
    expect(find.text('Yes, taken'), findsNothing);
    expect(find.textContaining('Saved: Amlodipine'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(VoiceSheet), findsNothing);
    expect(voice.cancelled, 1);
    await Get.deleteAll(force: true);
    await tester.pump(const Duration(seconds: 1));
  });

  const scales = [0.95, 1.08, 1.38, 1.7, 2.0];
  final langs = [AppTranslations.english, AppTranslations.bangla];

  for (final lang in langs) {
    for (final scale in scales) {
      final tag = '${lang.languageCode} · ${scale}x';

      testWidgets('every screen fits · $tag', (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _setUp(lang, member: true);

        await tester.pumpWidget(_app(lang, scale, AppRoutes.main));
        await tester.pumpAndSettle();

        final shell = Get.find<MainShellController>();
        for (final (i, name) in const [(0, 'Today'), (1, 'Medicines'), (2, 'History'), (3, 'Family')]) {
          shell.changeTab(i);
          await tester.pumpAndSettle();
          _expectNothingCut(tester, '$name tab');
          // Long lists: check the bottom too.
          await tester.dragFrom(const Offset(180, 330), const Offset(0, -3000));
          await tester.pumpAndSettle();
          _expectNothingCut(tester, '$name tab (scrolled)');
        }

        shell.changeTab(0);
        unawaited(VoiceSheet.open());
        await tester.pumpAndSettle();
        _expectNothingCut(tester, 'Speak');
        final voice = Get.find<VoiceInput>() as _FakeVoice;
        for (final heard in ['Metformin Amlodipine', 'Paracetamol', 'hello']) {
          voice.say(heard);
          voice.end(null);
          await tester.pumpAndSettle();
          _expectNothingCut(tester, 'Speak: $heard');
        }
        voice.say('');
        for (final problem in VoiceProblem.values) {
          voice.end(problem);
          await tester.pumpAndSettle();
          _expectNothingCut(tester, 'Speak: ${problem.name}');
        }
        await _back(tester);

        for (final (route, args, name) in [
          (AppRoutes.medicineDetail, 'm1', 'Medicine page'),
          (AppRoutes.medicineDetail, 'm6', 'As-needed medicine page'),
          (AppRoutes.medicineForm, _medicines[4], 'Edit as-needed medicine'),
          (AppRoutes.medicineForm, null, 'Add medicine'),
          (AppRoutes.medicineForm, _medicines[0], 'Edit medicine'),
          (AppRoutes.dayDetail, _yesterday, 'Day page'),
          (AppRoutes.invite, null, 'Invite'),
          (AppRoutes.members, null, 'Members'),
          (AppRoutes.mealTimes, null, 'Meal times'),
          (AppRoutes.notifications, null, 'Notifications'),
          (AppRoutes.preferences, null, 'Preferences'),
        ]) {
          await _open(tester, route, arguments: args);
          _expectNothingCut(tester, name);
          await tester.dragFrom(const Offset(180, 330), const Offset(0, -3000));
          await tester.pumpAndSettle();
          _expectNothingCut(tester, '$name (scrolled)');
          await _back(tester);
        }

        // Stop the Today tab's minute timer before the test ends.
        await Get.deleteAll(force: true);
        await tester.pump(const Duration(seconds: 1));
      });

      testWidgets('onboarding fits · $tag', (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _setUp(lang, member: false);

        await tester.pumpWidget(_app(lang, scale, AppRoutes.onboarding));
        await tester.pumpAndSettle();
        _expectNothingCut(tester, 'Onboarding: who');

        final c = Get.find<OnboardingController>();
        for (final (role, mode, name) in [
          (MemberRole.patient, OnboardingMode.create, 'patient, new family'),
          (MemberRole.caregiver, OnboardingMode.create, 'family, new family'),
          (MemberRole.caregiver, OnboardingMode.join, 'family, join'),
        ]) {
          c.chooseRole(role);
          c.mode.value = mode;
          c.error.value = 'That code didn\'t match any family. Check it and try again.';
          await tester.pumpAndSettle();
          _expectNothingCut(tester, 'Onboarding: $name');
          await tester.dragFrom(const Offset(180, 330), const Offset(0, -3000));
          await tester.pumpAndSettle();
          _expectNothingCut(tester, 'Onboarding: $name (scrolled)');
        }
        await Get.deleteAll(force: true);
      });
    }
  }
}
