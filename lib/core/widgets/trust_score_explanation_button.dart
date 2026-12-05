import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class TrustScoreExplanationButton extends StatelessWidget {
  const TrustScoreExplanationButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _showBreakdown(context),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.subTextOf(context),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      icon: const Icon(Icons.info_outline_rounded, size: 17),
      label: Text(
        'trust_score_explain_action'.tr,
        style: AppTypography.sans(size: 12, weight: FontWeight.w600),
      ),
    );
  }

  void _showBreakdown(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'trust_score_breakdown_title'.tr,
                style: AppTypography.serif(
                  size: 20,
                  color: AppColors.inkOf(sheetContext),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'trust_score_breakdown_intro'.tr,
                style: AppTypography.sans(
                  size: 13,
                  color: AppColors.subTextOf(sheetContext),
                ),
              ),
              const SizedBox(height: 14),
              _factor(sheetContext, 'trust_score_factor_base'.tr),
              _factor(sheetContext, 'trust_score_factor_whatsapp'.tr),
              _factor(sheetContext, 'trust_score_factor_exchanges'.tr),
              _factor(sheetContext, 'trust_score_factor_reviews'.tr),
              const SizedBox(height: 12),
              Text(
                'trust_score_breakdown_note'.tr,
                style: AppTypography.sans(
                  size: 12,
                  color: AppColors.subTextOf(sheetContext),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _factor(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Icon(
              Icons.circle,
              size: 6,
              color: AppColors.accentTextOf(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppTypography.sans(
                size: 13,
                color: AppColors.inkOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
