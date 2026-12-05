import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/listings_controller.dart';
import '../i18n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import 'trocly_image.dart';

/// Carte d'annonce moderne : photo en cache disque/mémoire (CachedNetworkImage),
/// bouton Favori cœur flottant, badge ville et pilule « Troc / État » — zéro prix.
class ListingCard extends StatelessWidget {
  final String id;
  final String title;
  final String? condition;
  final String? cityName;
  final String? relativeTime;
  final String? photoUrl;
  final String? wishLabel;
  final ListingModel? listingModel;
  final String heroSource;
  final VoidCallback onTap;

  const ListingCard({
    Key? key,
    required this.id,
    required this.title,
    this.condition,
    this.cityName,
    this.relativeTime,
    this.photoUrl,
    this.wishLabel,
    this.listingModel,
    this.heroSource = 'feed',
    required this.onTap,
  }) : super(key: key);

  String _formatCondition(String? raw) {
    return ArabicContentHelper.translateCondition(raw);
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    final displayTitle = listingModel?.localizedTitle ?? title;
    final displayCity = listingModel != null
        ? listingModel!.localizedCity
        : ArabicContentHelper.translateCity(cityName ?? 'Meknès');
    final displayWish = listingModel != null
        ? listingModel!.localizedWishSummary
        : (wishLabel != null && wishLabel!.trim().isNotEmpty
            ? wishLabel!.trim()
            : 'open_swap'.tr);
    final isSpecificWish = listingModel != null
        ? listingModel!.localizedWishes.isNotEmpty
        : (wishLabel != null &&
            wishLabel!.trim().isNotEmpty &&
            wishLabel!.toLowerCase() != 'échange ouvert' &&
            wishLabel!.toLowerCase() != 'ouvert aux propositions');
    final favCtrl = Get.isRegistered<FavoritesController>()
        ? Get.find<FavoritesController>()
        : null;

    final surface = AppColors.surfaceOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);

    return Semantics(
      button: true,
      label: '$displayTitle, $displayCity, $displayWish',
      child: GestureDetector(
        onTap: () {
          TroclyHaptics.selection();
          onTap();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.isDark(context)
                          ? const Color(0xFF2A2522)
                          : AppColors.imagePlaceholder,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: TroclyImage(
                      url: photoUrl,
                      targetWidth: 400,
                      borderRadius: BorderRadius.circular(20),
                      heroTag: listingHeroTag(id, source: heroSource),
                      semanticLabel: displayTitle,
                    ),
                  ),
                // Badge ville en haut à gauche
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 11,
                          color: AppColors.accentTextOf(context),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          displayCity,
                          style: AppTypography.sans(
                            size: 10.5,
                            weight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Bouton Favori cœur en haut à droite (Phase 1.3)
                if (favCtrl != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Obx(() {
                      final liked = favCtrl.isFavorite(id);
                      return GestureDetector(
                        onTap: () {
                          TroclyHaptics.light();
                          final model = listingModel ??
                              ListingModel(
                                id: id,
                                title: title,
                                description: '',
                                category: '',
                                condition: condition ?? 'bon',
                                estimatedValue: 0,
                                city: cityName ?? 'Meknès',
                                photos: hasPhoto ? [photoUrl!] : const [],
                                status: 'active',
                                userId: '',
                              );
                          favCtrl.toggleFavorite(model);
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: surface.withValues(alpha: 0.94),
                            shape: BoxShape.circle,
                            boxShadow: AppColors.pillShadow,
                          ),
                          child: Icon(
                            liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 16,
                            color: liked
                                ? AppColors.accentTextOf(context)
                                : ink,
                          ),
                        ),
                      );
                    }),
                  ),
                // Pilule flottante « Troc / État » en bas
                Positioned(
                  bottom: -10,
                  left: 10,
                  right: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: AppColors.pillShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 13,
                                  color: AppColors.onAccent,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  _formatCondition(condition),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.sans(
                                    size: 10.5,
                                    weight: FontWeight.w700,
                                    color: ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Text(
            displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.sans(
              size: 14,
              weight: FontWeight.w700,
              color: ink,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 12,
                color: isSpecificWish
                    ? AppColors.accentTextOf(context)
                    : sub,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  displayWish,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sans(
                    size: 11.5,
                    weight: isSpecificWish ? FontWeight.w600 : FontWeight.w500,
                    color: isSpecificWish
                        ? AppColors.accentTextOf(context)
                        : sub,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
