import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../i18n/app_translations.dart';
import '../services/google_auth_gateway.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart' as web_btn;

/// Authentic colored Google "G" badge widget (used on mobile native button).
class GoogleGLogo extends StatelessWidget {
  final double size;
  const GoogleGLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: CustomPaint(
        size: Size(size * 0.82, size * 0.82),
        painter: _GoogleGPainter(),
      ),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.35, 1.55, false, paint);

    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.58, false, paint);

    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.78, 1.58, false, paint);

    // Blue right arc + crossbar
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.15, 0.95, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.50,
        size.height * 0.41,
        size.width * 0.46,
        stroke * 0.92,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Real Google Sign-In button:
/// - On Web: renders the official Google Identity Services button (opens real Google account selector).
/// - On Mobile: opens the native Google account selector via `google_sign_in`.
class GoogleSignInButton extends StatefulWidget {
  final VoidCallback? onBeforeSignIn;
  final GoogleAuthGateway? gateway;

  const GoogleSignInButton({
    super.key,
    this.onBeforeSignIn,
    this.gateway,
  });

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  late final GoogleAuthGateway _gateway;
  Future<void>? _initFuture;
  StreamSubscription<GoogleAuthResult>? _sub;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _gateway = widget.gateway ?? RealGoogleAuthGateway();
    _initFuture = _gateway.init();
    if (_gateway.usesRenderedButton) {
      _sub = _gateway.results.listen(_handleAuthResult);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _handleAuthResult(GoogleAuthResult account) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    final isAr = ArabicContentHelper.isArabic;
    final auth = Get.find<AuthController>();
    try {
      final ok = await auth.signInWithGoogle(
        emailInput: account.email,
        displayName: account.name,
        idToken: account.idToken,
        photoUrl: account.photoUrl,
        navigate: false,
      );
      if (ok) {
        widget.onBeforeSignIn?.call();
        await Future<void>.delayed(const Duration(milliseconds: 60));
        await auth.completePostAuthNavigation();
      } else {
        Get.snackbar(
          isAr ? 'خطأ' : 'Erreur Google',
          auth.errorMessage.value.isNotEmpty
              ? auth.errorMessage.value
              : (isAr
                    ? 'تعذّر تسجيل الدخول عبر Google.'
                    : 'Impossible de vous connecter avec Google.'),
          backgroundColor: AppColors.errorLight,
          colorText: AppColors.error,
        );
      }
    } catch (e) {
      Get.snackbar(
        isAr ? 'خطأ' : 'Erreur Google',
        e.toString(),
        backgroundColor: AppColors.errorLight,
        colorText: AppColors.error,
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _triggerNativeSignIn() async {
    if (_busy) return;
    final isAr = ArabicContentHelper.isArabic;
    setState(() => _busy = true);
    try {
      await _initFuture;
      final account = await _gateway.authenticate();
      if (account == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      if (mounted) setState(() => _busy = false);
      await _handleAuthResult(account);
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      Get.snackbar(
        isAr ? 'خطأ' : 'Erreur Google',
        isAr
            ? 'تعذّر فتح نافذة Google: $e'
            : 'Impossible d\'ouvrir la connexion Google : $e',
        backgroundColor: AppColors.errorLight,
        colorText: AppColors.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final auth = Get.find<AuthController>();

    if (_gateway.usesRenderedButton) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 320.0;
          return FutureBuilder<void>(
            future: _initFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildFallbackUnavailable(isAr);
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 48,
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                );
              }
              return Obx(() {
                final loading = _busy || auth.isLoading.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: loading ? 0.55 : 1.0,
                      child: AbsorbPointer(
                        absorbing: loading,
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: Center(
                            child: web_btn.buildWebGoogleButton(
                              width: width,
                              locale: isAr ? 'ar' : 'fr',
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (loading)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      ),
                  ],
                );
              });
            },
          );
        },
      );
    }

    return Obx(
      () => SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton(
          onPressed: (_busy || auth.isLoading.value)
              ? null
              : _triggerNativeSignIn,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.borderStrong, width: 1.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            elevation: 0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_busy || auth.isLoading.value)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                )
              else
                const GoogleGLogo(size: 22),
              const SizedBox(width: 10),
              Text(
                isAr ? 'المتابعة باستخدام Google' : 'Continuer avec Google',
                style: AppTypography.sans(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackUnavailable(bool isAr) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            _initFuture = _gateway.init();
          });
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.borderStrong, width: 1.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        icon: const GoogleGLogo(size: 20),
        label: Text(
          isAr
              ? 'إعادة محاولة تحميل Google Sign-In'
              : 'Réessayer Google Sign-In',
          style: AppTypography.sans(
            size: 13.5,
            weight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
