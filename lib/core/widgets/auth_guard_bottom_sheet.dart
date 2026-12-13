import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../i18n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'google_sign_in_sheet.dart';
import 'primary_button.dart';

class AuthGuardBottomSheet extends StatelessWidget {
  final String? customTitle;
  final String? customSubtitle;
  final String? redirectRoute;
  final dynamic redirectArguments;

  const AuthGuardBottomSheet({
    Key? key,
    this.customTitle,
    this.customSubtitle,
    this.redirectRoute,
    this.redirectArguments,
  }) : super(key: key);

  static Future<bool> checkAuthOrShow(
    BuildContext context, {
    required bool isLoggedIn,
    String? redirectRoute,
    dynamic redirectArguments,
    String? customTitle,
    String? customSubtitle,
  }) async {
    if (isLoggedIn) return true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgOf(context),
      builder: (ctx) => AuthGuardBottomSheet(
        customTitle: customTitle,
        customSubtitle: customSubtitle,
        redirectRoute: redirectRoute,
        redirectArguments: redirectArguments,
      ),
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.accentLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.swap_horiz_rounded,
                size: 28,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              customTitle ??
                  (isAr
                      ? 'سجّل الدخول للمقايضة'
                      : 'Connectez-vous pour échanger'),
              textAlign: TextAlign.center,
              style: AppTypography.serif(size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              customSubtitle ??
                  (isAr
                      ? 'سجّل الدخول بالبريد الإلكتروني أو واتساب وسنعيدك مباشرة إلى هذا الإعلان.'
                      : 'Connectez-vous par e-mail ou WhatsApp : vous serez redirigé directement vers cette annonce.'),
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                size: 13,
                color: AppColors.subTextOf(context),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            GoogleSignInButton(
              onBeforeSignIn: () {
                if (Get.isRegistered<AuthController>()) {
                  final auth = Get.find<AuthController>();
                  if (redirectRoute != null && redirectRoute!.isNotEmpty) {
                    auth.setPendingRedirect(
                      redirectRoute!,
                      arguments: redirectArguments,
                    );
                  } else if (Get.currentRoute.isNotEmpty &&
                      Get.currentRoute != '/feed' &&
                      Get.currentRoute != '/login') {
                    auth.setPendingRedirect(
                      Get.currentRoute,
                      arguments: Get.arguments,
                    );
                  }
                }
                if (context.mounted && Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: isAr ? 'تسجيل الدخول / إنشاء حساب' : 'Se connecter / S\'inscrire',
              icon: Icons.login_rounded,
              onPressed: () {
                if (Get.isRegistered<AuthController>()) {
                  final auth = Get.find<AuthController>();
                  if (redirectRoute != null && redirectRoute!.isNotEmpty) {
                    auth.setPendingRedirect(
                      redirectRoute!,
                      arguments: redirectArguments,
                    );
                  } else if (Get.currentRoute.isNotEmpty &&
                      Get.currentRoute != '/feed' &&
                      Get.currentRoute != '/login') {
                    auth.setPendingRedirect(
                      Get.currentRoute,
                      arguments: Get.arguments,
                    );
                  }
                }
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                Get.toNamed('/login');
              },
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                isAr ? 'لاحقاً' : 'Plus tard',
                style: AppTypography.sans(size: 13, color: AppColors.subTextOf(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
