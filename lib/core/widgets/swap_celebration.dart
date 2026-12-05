import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';

/// Animation de célébration légère (confettis + badge) lors de la validation
/// d'un troc par double scan QR ou d'un cycle 3-voies.
class SwapCelebrationDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? ecoBadge;

  const SwapCelebrationDialog({
    Key? key,
    required this.title,
    required this.subtitle,
    this.ecoBadge,
  }) : super(key: key);

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    String? ecoBadge,
  }) {
    TroclyHaptics.success();
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => SwapCelebrationDialog(
        title: title,
        subtitle: subtitle,
        ecoBadge: ecoBadge,
      ),
    );
  }

  @override
  State<SwapCelebrationDialog> createState() => _SwapCelebrationDialogState();
}

class _SwapCelebrationDialogState extends State<SwapCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final _rng = Random(42);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppColors.surfaceOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(
              size: const Size(300, 320),
              painter: _ConfettiPainter(progress: _ctrl.value, rng: _rng),
            ),
          ),
          ScaleTransition(
            scale: CurvedAnimation(
              parent: _ctrl,
              curve: const Interval(0.0, 0.45, curve: Curves.elasticOut),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(28),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: AppColors.accentLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: AppColors.accent,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: AppTypography.serif(size: 21, color: ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.subtitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.sans(size: 13.5, color: sub, height: 1.45),
                  ),
                  if (widget.ecoBadge != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.eco_rounded,
                            size: 16,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.ecoBadge!,
                            style: AppTypography.sans(
                              size: 12,
                              weight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: Text('celebration_continue'.tr),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final Random rng;
  _ConfettiPainter({required this.progress, required this.rng});

  static const _palette = [
    AppColors.accent,
    AppColors.success,
    Color(0xFFF5B041),
    Color(0xFF5DADE2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final r = Random(42);
    final cx = size.width / 2;
    final cy = size.height / 2;
    for (int i = 0; i < 24; i++) {
      final angle = (i / 24) * 2 * pi + r.nextDouble() * 0.3;
      final dist = (40 + r.nextDouble() * 110) * Curves.easeOut.transform(progress);
      final x = cx + cos(angle) * dist;
      final y = cy + sin(angle) * dist + progress * 30;
      final paint = Paint()
        ..color = _palette[i % _palette.length].withValues(alpha: 1.0 - progress);
      canvas.drawCircle(Offset(x, y), 4.2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
