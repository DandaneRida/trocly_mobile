import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/haptics.dart';

/// Onboarding interactif en 3 écrans :
/// 1. Échanger sans prix fixe ("Soulte possible")
/// 2. Rendez-vous sécurisé par double scan QR + certificat
/// 3. Cycles triangulaires intelligents (A → B → C → A)
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  static Future<bool> hasSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('onboarding_seen') ?? false;
    } catch (_) {
      return true;
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_seen', true);
    } catch (_) {}
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _index = 0;

  static const _slides = [
    _SlideData(
      icon: Icons.swap_horiz_rounded,
      title: 'Échangez sans prix fixe',
      subtitle:
          'Publiez ce que vous avez et indiquez ce que vous cherchez. '
          'Besoin d\'équilibrer ? L\'option « Soulte possible » reste 100% libre entre vous.',
    ),
    _SlideData(
      icon: Icons.qr_code_scanner_rounded,
      title: 'Rendez-vous sécurisé par QR',
      subtitle:
          'Choisissez un lieu public sûr sur la carte, scannez vos QR codes '
          'face à face et obtenez votre certificat d\'échange officiel.',
    ),
    _SlideData(
      icon: Icons.hub_rounded,
      title: 'Cycles intelligents à 3',
      subtitle:
          'Vous voulez l\'objet de B, B veut celui de C et C veut le vôtre ? '
          'Trocly détecte automatiquement les échanges triangulaires.',
    ),
  ];

  Future<void> _finish() async {
    TroclyHaptics.medium();
    await OnboardingScreen.markSeen();
    Get.offAllNamed(AppRouter.feed);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.bgOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(
                  'Passer',
                  style: AppTypography.sans(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: sub,
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _slides.length,
                onPageChanged: (i) {
                  TroclyHaptics.selection();
                  setState(() => _index = i);
                },
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: const BoxDecoration(
                            color: AppColors.accentLight,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            s.icon,
                            size: 52,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: AppTypography.serif(size: 26, color: ink),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          s.subtitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.sans(
                            size: 14.5,
                            color: sub,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent : AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_index < _slides.length - 1) {
                      TroclyHaptics.light();
                      _pageCtrl.nextPage(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      );
                    } else {
                      _finish();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    _index < _slides.length - 1 ? 'Suivant' : 'Commencer à troquer',
                    style: AppTypography.sans(
                      size: 15,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SlideData({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}
