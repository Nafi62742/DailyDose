import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'app/translations/app_translations.dart';
import 'core/services/auth_service.dart';
import 'core/services/language_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/push_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/text_size_service.dart';
import 'core/services/theme_service.dart';
import 'core/utils/app_scale.dart';
import 'data/repositories/family_repository.dart';
import 'data/repositories/log_repository.dart';
import 'data/repositories/meal_repository.dart';
import 'data/repositories/medicine_repository.dart';
import 'firebase_options.dart';

/// Pushes with a `notification` block are shown by the OS while the app is
/// in the background; nothing else to do here, but FCM requires a handler.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);

  await Get.putAsync(() => StorageService().init(), permanent: true);
  final lang = Get.put(LanguageService().init(), permanent: true);
  Get.put(TextSizeService(), permanent: true);
  Get.put(ThemeService(), permanent: true);
  // Set before any service builds text (e.g. reminder titles).
  Get.locale = lang.locale;
  await Get.putAsync(() => AuthService().init(), permanent: true);
  await Get.putAsync(() => NotificationService().init(), permanent: true);
  await Get.putAsync(() => PushService().init(), permanent: true);
  Get.put(FamilyRepository(), permanent: true);
  Get.put(MedicineRepository(), permanent: true);
  Get.put(MealRepository(), permanent: true);
  Get.put(LogRepository(), permanent: true);

  final hasFamily = Get.find<StorageService>().familyId != null;
  runApp(DailyDoseApp(initialRoute: hasFamily ? AppRoutes.main : AppRoutes.onboarding, locale: lang.locale));
}

class DailyDoseApp extends StatelessWidget {
  final String initialRoute;
  final Locale locale;
  const DailyDoseApp({super.key, required this.initialRoute, required this.locale});

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<ThemeService>();
    return Obx(
      () => GetMaterialApp(
        onGenerateTitle: (_) => 'app_name'.tr,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.of(theme.palette.value, Brightness.light),
        darkTheme: AppTheme.of(theme.palette.value, Brightness.dark),
        themeMode: theme.mode.value,
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: AppTranslations.english,
        supportedLocales: AppTranslations.supported,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: initialRoute,
        getPages: AppPages.pages,
        // One place that sizes all text: the phone's font setting, the screen
        // size and the Text size choice (see AppScale).
        builder: (context, child) {
          final textSize = Get.find<TextSizeService>();
          return Obx(() {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: AppScale.scaler(mq, textSize.option.value)),
              child: child!,
            );
          });
        },
      ),
    );
  }
}
