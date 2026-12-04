import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/auth_controller.dart';
import '../i18n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'primary_button.dart';

/// Authentic colored Google "G" badge widget (no external image asset needed, works 100% offline).
class GoogleGLogo extends StatelessWidget {
  final double size;
  const GoogleGLogo({Key? key, this.size = 20}) : super(key: key);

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

/// Reusable "Continuer avec Google" button matching Trocly design system.
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onBeforeSignIn;
  const GoogleSignInButton({Key? key, this.onBeforeSignIn}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final auth = Get.find<AuthController>();
    return Obx(
      () => SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton(
          onPressed: auth.isLoading.value
              ? null
              : () async {
                  final rootCtx =
                      Get.key.currentContext ?? Get.overlayContext ?? context;
                  if (onBeforeSignIn != null) {
                    onBeforeSignIn!();
                    await Future<void>.delayed(
                      const Duration(milliseconds: 60),
                    );
                  }
                  if (!rootCtx.mounted) return;
                  await GoogleAccountChooserSheet.show(rootCtx);
                },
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
}

/// 1-Click Google Account Chooser Bottom Sheet (zero password, works Online & Offline!).
class GoogleAccountChooserSheet {
  static const _kRecentKey = 'trocly_google_accounts';

  static Future<List<Map<String, String>>> _loadAccounts() async {
    final defaults = <Map<String, String>>[
      {'email': 'lhassan.oubihi1@gmail.com', 'name': 'Lhassan Oubihi'},
      {'email': 'rida.dandane@gmail.com', 'name': 'Rida Dandane'},
      {'email': 'salma.benali@gmail.com', 'name': 'Salma Benali'},
    ];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kRecentKey);
      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw);
        final saved = decoded
            .whereType<Map>()
            .map((m) => {
                  'email': (m['email'] ?? '').toString(),
                  'name': (m['name'] ?? '').toString(),
                })
            .where((m) => m['email']!.isNotEmpty)
            .toList();
        for (final d in defaults) {
          if (!saved.any((s) => s['email'] == d['email'])) {
            saved.add(d);
          }
        }
        return saved;
      }
    } catch (_) {}
    return defaults;
  }

  static Future<void> saveAccount(String email, String name) async {
    try {
      final current = await _loadAccounts();
      current.removeWhere((a) => a['email'] == email);
      current.insert(0, {'email': email, 'name': name});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kRecentKey, jsonEncode(current.take(6).toList()));
    } catch (_) {}
  }

  static Future<void> show(BuildContext context) async {
    final isAr = ArabicContentHelper.isArabic;
    final auth = Get.find<AuthController>();
    final accounts = await _loadAccounts();
    bool customMode = false;
    bool submitting = false;
    String? errorMsg;
    final emailCtrl = TextEditingController();
    final nameCtrl = TextEditingController();

    if (!context.mounted) return;

    final signedIn = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> signInAccount(String mail, String name) async {
              setModalState(() {
                submitting = true;
                errorMsg = null;
              });
              final ok = await auth.signInWithGoogle(
                emailInput: mail,
                displayName: name,
                navigate: false,
              );
              if (ok) {
                await saveAccount(mail, name);
                if (ctx.mounted && Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop(true);
                }
              } else {
                if (ctx.mounted) {
                  setModalState(() {
                    submitting = false;
                    errorMsg = auth.errorMessage.value;
                  });
                }
              }
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  22,
                  14,
                  22,
                  MediaQuery.of(ctx).viewInsets.bottom + 22,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.borderStrong,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const GoogleGLogo(size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr
                                      ? 'اختر حساباً للمتابعة إلى Trocly'
                                      : 'Choisir un compte pour Trocly',
                                  style: AppTypography.serif(size: 19),
                                ),
                                Text(
                                  isAr
                                      ? 'تسجيل دخول فوري بدون كلمة مرور'
                                      : 'Connexion instantanée en 1 clic · sans mot de passe',
                                  style: AppTypography.sans(
                                    size: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (!customMode) ...[
                        ...accounts.take(4).map((acc) {
                          final mail = acc['email'] ?? '';
                          final name = acc['name'] ?? mail.split('@').first;
                          final initial =
                              name.isNotEmpty ? name[0].toUpperCase() : 'G';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: submitting
                                  ? null
                                  : () => signInAccount(mail, name),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: AppColors.accentLight,
                                      child: Text(
                                        initial,
                                        style: AppTypography.sans(
                                          size: 14,
                                          weight: FontWeight.w700,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: AppTypography.sans(
                                              size: 13.5,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            mail,
                                            style: AppTypography.sans(
                                              size: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: AppColors.textHint,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        TextButton.icon(
                          onPressed: submitting
                              ? null
                              : () => setModalState(() => customMode = true),
                          icon: const Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 18,
                            color: AppColors.accent,
                          ),
                          label: Text(
                            isAr
                                ? 'استخدام حساب Google آخر'
                                : 'Utiliser un autre compte Google',
                            style: AppTypography.sans(
                              size: 13,
                              weight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'exemple@gmail.com',
                            prefixIcon:
                                const Icon(Icons.mail_outline_rounded, size: 19),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: nameCtrl,
                          decoration: InputDecoration(
                            hintText: isAr
                                ? 'الاسم المعروض (اختياري)'
                                : 'Nom affiché (optionnel)',
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              size: 19,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        PrimaryButton(
                          label: isAr ? 'متابعة' : 'Continuer sans mot de passe',
                          isLoading: submitting,
                          onPressed: () {
                            final mail = emailCtrl.text.trim().toLowerCase();
                            if (mail.isEmpty || !mail.contains('@')) {
                              setModalState(() {
                                errorMsg = isAr
                                    ? 'يرجى إدخال بريد Gmail صحيح.'
                                    : 'Veuillez saisir une adresse Gmail valide.';
                              });
                              return;
                            }
                            final fallbackName = nameCtrl.text.trim().isNotEmpty
                                ? nameCtrl.text.trim()
                                : mail.split('@').first;
                            signInAccount(mail, fallbackName);
                          },
                        ),
                      ],
                      if (submitting && !customMode) ...[
                        const SizedBox(height: 10),
                        const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                      if (errorMsg != null && errorMsg!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          errorMsg!,
                          style: AppTypography.sans(
                            size: 12,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 400), () {
      emailCtrl.dispose();
      nameCtrl.dispose();
    });

    if (signedIn == true) {
      await auth.completePostAuthNavigation();
    }
  }
}
