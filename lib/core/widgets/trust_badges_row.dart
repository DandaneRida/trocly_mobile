import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Badges de confiance & impact écologique (gamification troc sans prix, FR/AR).
class TrustBadgesRow extends StatelessWidget {
  final bool whatsappVerified;
  final bool googleVerified;
  final int completedSwaps;

  const TrustBadgesRow({
    Key? key,
    this.whatsappVerified = false,
    this.googleVerified = false,
    this.completedSwaps = 0,
  }) : super(key: key);

  String _swapLevel(int count) {
    if (count >= 25) return 'trust_level_ambassador'.tr;
    if (count >= 10) return 'trust_level_expert'.tr;
    if (count >= 3) return 'trust_level_active'.tr;
    return 'trust_level_new'.tr;
  }

  @override
  Widget build(BuildContext context) {
    final ecoKg = (completedSwaps * 3.5).toStringAsFixed(1);
    final chips = <Widget>[
      if (whatsappVerified)
        _badge(
          context,
          icon: Icons.verified_rounded,
          label: 'trust_whatsapp_verified'.tr,
          color: AppColors.success,
        ),
      if (googleVerified)
        _badge(
          context,
          icon: Icons.g_mobiledata_rounded,
          label: 'trust_google_verified'.tr,
          color: const Color(0xFF4285F4),
        ),
      if (completedSwaps >= 10)
        _badge(
          context,
          icon: Icons.workspace_premium_rounded,
          label: 'trust_10_plus_swaps'.tr,
          color: AppColors.accent,
        ),
      _badge(
        context,
        icon: Icons.military_tech_rounded,
        label: _swapLevel(completedSwaps),
        color: AppColors.accent,
      ),
      if (completedSwaps > 0)
        _badge(
          context,
          icon: Icons.eco_rounded,
          label: 'trust_eco_kg'.trParams({'kg': ecoKg}),
          color: AppColors.success,
        ),
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: chips,
    );
  }

  Widget _badge(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.sans(
              size: 11.5,
              weight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
