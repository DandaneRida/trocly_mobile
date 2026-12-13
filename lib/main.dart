import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/offline_banner.dart';
import 'core/router/app_router.dart';
import 'core/i18n/app_translations.dart';
import 'core/services/crash_reporter.dart';
import 'core/services/deep_link_service.dart';
import 'core/services/fcm_service.dart';
import 'features/feed/presentation/screens/onboarding_screen.dart';
import 'controllers/auth_controller.dart';
import 'controllers/listings_controller.dart';
import 'controllers/offers_controller.dart';
import 'controllers/cycles_controller.dart';
import 'controllers/chat_controller.dart';
import 'controllers/meeting_controller.dart';
import 'controllers/reviews_controller.dart';
import 'controllers/notifications_controller.dart';
import 'controllers/favorites_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CrashReporterService.enableNetworkReporting = true;

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    CrashReporterService.report(
      details.exception,
      details.stack,
      context: details.context?.toDescription(),
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    CrashReporterService.report(error, stack, context: 'async');
    return true;
  };

  final localeController =
      Get.put<LocaleController>(LocaleController(), permanent: true);
  await localeController.loadSavedLocale();

  final themeController =
      Get.put<ThemeController>(ThemeController(), permanent: true);
  await themeController.loadSavedTheme();

  final authController =
      Get.put<AuthController>(AuthController(), permanent: true);
  await authController.loadStoredToken();

  Get.put<ListingsController>(ListingsController(), permanent: true);
  Get.put<OffersController>(OffersController(), permanent: true);
  Get.put<CyclesController>(CyclesController(), permanent: true);
  Get.put<ChatController>(ChatController(), permanent: true);
  Get.put<MeetingController>(MeetingController(), permanent: true);
  Get.put<ReviewsController>(ReviewsController(), permanent: true);
  Get.put<NotificationsController>(NotificationsController(), permanent: true);
  final favs =
      Get.put<FavoritesController>(FavoritesController(), permanent: true);
  favs.loadFavorites();

  final seenOnboarding = await OnboardingScreen.hasSeen();

  runApp(TroclyApp(seenOnboarding: seenOnboarding));

  // Defer deep-link & push initialization until GetMaterialApp navigator is mounted
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (authController.authToken.value.isNotEmpty) {
      FcmService.initAndSyncToken();
    }
    DeepLinkService.init();
  });
}

class TroclyApp extends StatelessWidget {
  final bool seenOnboarding;
  const TroclyApp({Key? key, this.seenOnboarding = true}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final localeCtrl = Get.find<LocaleController>();
    final authCtrl = Get.find<AuthController>();
    final themeCtrl = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put<ThemeController>(ThemeController(), permanent: true);
    return Obx(
      () => GetMaterialApp(
        title: 'Trocly',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeCtrl.mode.value,
        translations: AppTranslations(),
        locale: localeCtrl.isArabic.value
            ? const Locale('ar', 'MA')
            : const Locale('fr', 'MA'),
        fallbackLocale: const Locale('fr', 'MA'),
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.0,
          maxScaleFactor: 1.35,
          child: OfflineBannerShell(child: child ?? const SizedBox.shrink()),
        ),
        initialRoute: authCtrl.authToken.value.isNotEmpty
            ? AppRouter.feed
            : (seenOnboarding ? AppRouter.splash : AppRouter.onboarding),
        getPages: AppRouter.routes,
      ),
    );
  }
}
