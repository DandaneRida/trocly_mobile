import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// A concise, factual verification status for a profile.
class ProfileVerificationStatus extends StatelessWidget {
  final bool whatsappVerified;

  const ProfileVerificationStatus({
    Key? key,
    this.whatsappVerified = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!whatsappVerified) return const SizedBox.shrink();
    final color = AppColors.isDark(context)
        ? AppColors.successLight
        : AppColors.success;

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            'trust_whatsapp_verified'.tr,
            style: AppTypography.sans(
              size: 12.5,
              weight: FontWeight.w600,
              color: AppColors.subTextOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
