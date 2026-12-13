import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/meeting_controller.dart';
import '../../../../controllers/offers_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/trocly_image.dart';

/// Carte d'aperçu d'un objet inclus dans une proposition d'échange.
class ChatOfferItemPreviewCard extends StatelessWidget {
  final OfferItemModel item;
  final BuildContext modalCtx;

  const ChatOfferItemPreviewCard({
    Key? key,
    required this.item,
    required this.modalCtx,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final photo = item.photos.isNotEmpty ? item.photos.first : null;
    return GestureDetector(
      onTap: () {
        Navigator.pop(modalCtx);
        Get.toNamed('/listing/${item.id}', arguments: item.listingModel);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 82,
                height: 82,
                color: AppColors.imagePlaceholder,
                child: photo != null && photo.isNotEmpty
                    ? TroclyImage(url: photo, fit: BoxFit.cover)
                    : const Icon(
                        Icons.inventory_2_outlined,
                        color: AppColors.textSecondary,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.localizedTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.localizedCategory} · ${item.localizedCondition} · ${item.localizedCity}',
                    style: AppTypography.sans(
                      size: 11.5,
                      color: AppColors.subTextOf(context),
                    ),
                  ),
                  if (item.localizedDescription.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.localizedDescription.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sans(
                        size: 12,
                        color: AppColors.subTextOf(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bannière dynamique de planification/suivi de rendez-vous QR dans le chat.
class ChatMeetingBanner extends StatelessWidget {
  final MeetingController? meetingController;
  final AuthController authController;
  final String offerId;
  final String? otherUserId;
  final String otherName;

  const ChatMeetingBanner({
    Key? key,
    required this.meetingController,
    required this.authController,
    required this.offerId,
    required this.otherUserId,
    required this.otherName,
  }) : super(key: key);

  String _fmtMeetingSlot(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final mc = meetingController;
    if (mc == null || offerId.isEmpty) {
      return SizedBox(
        height: 40,
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            Get.toNamed('/plan-meeting/$offerId', arguments: {
              'offerId': offerId,
              'responderId': otherUserId,
              'otherUserName': otherName,
            });
          },
          icon: const Icon(Icons.calendar_today_outlined, size: 15),
          label: Text('plan_qr_meeting'.tr),
        ),
      );
    }

    return Obx(() {
      final active = mc.activeMeetingForOffer(offerId);
      final uid = authController.userId.value;

      if (active == null) {
        return SizedBox(
          height: 40,
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Get.toNamed('/plan-meeting/$offerId', arguments: {
                'offerId': offerId,
                'responderId': otherUserId,
                'otherUserName': otherName,
              });
            },
            icon: const Icon(Icons.calendar_today_outlined, size: 15),
            label: Text('plan_qr_meeting'.tr),
          ),
        );
      }

      if (active.status == 'accepted') {
        return SizedBox(
          height: 42,
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.toNamed('/my-qr/${active.id}'),
            icon: const Icon(Icons.qr_code_2_rounded, size: 18),
            label: Text(
              ArabicContentHelper.isArabic
                  ? 'عرض رمز QR / الموعد'
                  : 'Voir mon QR Code / Rendez-vous',
            ),
          ),
        );
      }

      final isCreator = active.isInitiator(uid);
      final slotText =
          '${active.proposedLocation} · ${_fmtMeetingSlot(active.scheduledAt)}';

      if (isCreator) {
        return Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.hourglass_top_rounded,
                      size: 16, color: AppColors.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ArabicContentHelper.isArabic
                          ? 'في انتظار التأكيد...'
                          : 'En attente de confirmation...',
                      style: AppTypography.sans(
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: AppColors.accentTextLight,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                slotText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _compactBtn(
                      label: ArabicContentHelper.isArabic
                          ? 'التفاصيل'
                          : 'Voir détails',
                      borderColor: AppColors.accent.withValues(alpha: 0.4),
                      fg: AppColors.accentTextLight,
                      onTap: () => Get.toNamed('/my-qr/${active.id}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _compactBtn(
                      label: ArabicContentHelper.isArabic ? 'إلغاء' : 'Annuler',
                      borderColor: AppColors.error.withValues(alpha: 0.35),
                      fg: AppColors.error,
                      onTap: () async {
                        await mc.cancelMeeting(
                          active.id,
                          reason: 'Annulé par le proposant',
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.accentLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_available_rounded,
                    size: 16, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ArabicContentHelper.isArabic
                        ? 'مقترح موعد QR جديد'
                        : 'Proposition de rendez-vous QR reçue',
                    style: AppTypography.sans(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: AppColors.accentTextLight,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              slotText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sans(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _compactBtn(
                    label: ArabicContentHelper.isArabic
                        ? 'وقت آخر / رفض'
                        : 'Autre créneau',
                    borderColor: AppColors.line,
                    fg: AppColors.textSecondary,
                    onTap: () async {
                      final cancelled = await mc.cancelMeeting(
                        active.id,
                        reason: 'Autre créneau souhaité',
                      );
                      if (cancelled != null) {
                        Get.toNamed('/plan-meeting/$offerId', arguments: {
                          'offerId': offerId,
                          'responderId': otherUserId,
                          'otherUserName': otherName,
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _compactBtn(
                    label: ArabicContentHelper.isArabic ? 'قبول' : 'Accepter',
                    bg: AppColors.accent,
                    fg: Colors.white,
                    onTap: () async {
                      final accepted = await mc.acceptMeeting(active.id);
                      if (accepted != null) {
                        Get.toNamed('/my-qr/${accepted.id}');
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _compactBtn({
    required String label,
    Color? bg,
    Color? borderColor,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg ?? Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: borderColor != null ? Border.all(color: borderColor) : null,
        ),
        child: Text(
          label,
          style: AppTypography.sans(size: 12.5, weight: FontWeight.w600, color: fg),
        ),
      ),
    );
  }
}
