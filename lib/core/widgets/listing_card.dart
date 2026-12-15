import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/favorites_controller.dart';
import '../../controllers/listings_controller.dart';
import '../i18n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import 'trocly_image.dart';

/// Carte d'annonce moderne : carrousel multi-photos glissable (swipe + indicateurs),
/// badge Mode (Femme/Homme · Taille) & Campus, bouton Favori cœur flottant,
/// badge ville et pilule « Troc / État » — zéro prix.
class ListingCard extends StatefulWidget {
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

  @override
  State<ListingCard> createState() => _ListingCardState();
}

class _ListingCardState extends State<ListingCard> {
  int _photoIndex = 0;
  bool _pressed = false;

  String _formatCondition(String? raw) {
    return ArabicContentHelper.translateCondition(raw);
  }

  Color _conditionAccentColor(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'neuf':
      case 'comme_neuf':
        return AppColors.success;
      case 'bon':
      case 'use':
        return AppColors.warning;
      default:
        return AppColors.accent;
    }
  }

  List<String> _resolvedPhotos() {
    final modelPhotos = widget.listingModel?.photos ?? const <String>[];
    if (modelPhotos.isNotEmpty) return modelPhotos;
    if (widget.photoUrl != null && widget.photoUrl!.isNotEmpty) {
      return [widget.photoUrl!];
    }
    return const <String>[];
  }

  @override
  Widget build(BuildContext context) {
    final photos = _resolvedPhotos();
    final hasPhoto = photos.isNotEmpty;
    final displayTitle = widget.listingModel?.localizedTitle ?? widget.title;
    final displayCity = widget.listingModel != null
        ? widget.listingModel!.localizedCity
        : ArabicContentHelper.translateCity(widget.cityName ?? 'Meknès');
    final displayWish = widget.listingModel != null
        ? widget.listingModel!.localizedWishSummary
        : (widget.wishLabel != null && widget.wishLabel!.trim().isNotEmpty
            ? widget.wishLabel!.trim()
            : 'open_swap'.tr);
    final isSpecificWish = widget.listingModel != null
        ? widget.listingModel!.localizedWishes.isNotEmpty
        : (widget.wishLabel != null &&
            widget.wishLabel!.trim().isNotEmpty &&
            widget.wishLabel!.toLowerCase() != 'échange ouvert' &&
            widget.wishLabel!.toLowerCase() != 'ouvert aux propositions');
    final favCtrl = Get.isRegistered<FavoritesController>()
        ? Get.find<FavoritesController>()
        : null;

    final fashionBadge = widget.listingModel?.fashionBadge;
    final campusBadge = widget.listingModel?.campus;
    final extraBadge = fashionBadge ??
        (campusBadge != null ? '🎓 $campusBadge' : null);

    final surface = AppColors.surfaceOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);

    return Semantics(
      button: true,
      label: '$displayTitle, $displayCity, $displayWish',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          TroclyHaptics.selection();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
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
                        border: AppColors.isDark(context)
                            ? Border.all(
                                color: AppColors.lineOf(context),
                                width: 1,
                              )
                            : null,
                        boxShadow: AppColors.cardShadow,
                      ),
                    child: photos.length > 1
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: PageView.builder(
                              itemCount: photos.length,
                              onPageChanged: (idx) {
                                setState(() => _photoIndex = idx);
                              },
                              itemBuilder: (ctx, idx) => TroclyImage(
                                url: photos[idx],
                                targetWidth: 400,
                                heroTag: idx == 0
                                    ? listingHeroTag(
                                        widget.id,
                                        source: widget.heroSource,
                                      )
                                    : null,
                                semanticLabel: displayTitle,
                              ),
                            ),
                          )
                        : TroclyImage(
                            url: hasPhoto ? photos.first : widget.photoUrl,
                            targetWidth: 400,
                            borderRadius: BorderRadius.circular(20),
                            heroTag: listingHeroTag(
                              widget.id,
                              source: widget.heroSource,
                            ),
                            semanticLabel: displayTitle,
                          ),
                  ),
                  // Points indicateurs multi-photos
                  if (photos.length > 1)
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          photos.length.clamp(0, 5),
                          (idx) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 2.2),
                            width: _photoIndex == idx ? 12 : 5.5,
                            height: 5.5,
                            decoration: BoxDecoration(
                              color: _photoIndex == idx
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Badge ville en haut à gauche
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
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
                  // Bouton Favori cœur en haut à droite
                  if (favCtrl != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Obx(() {
                        final liked = favCtrl.isFavorite(widget.id);
                        return GestureDetector(
                          onTap: () {
                            TroclyHaptics.light();
                            final model = widget.listingModel ??
                                ListingModel(
                                  id: widget.id,
                                  title: widget.title,
                                  description: '',
                                  category: '',
                                  condition: widget.condition ?? 'bon',
                                  estimatedValue: 0,
                                  city: widget.cityName ?? 'Meknès',
                                  photos: hasPhoto ? [photos.first] : const [],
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
                  // Pilule flottante « Troc / État » + badge Mode / Campus en bas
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
                                  decoration: BoxDecoration(
                                    color: _conditionAccentColor(widget.condition),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    _formatCondition(widget.condition),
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
                        if (extraBadge != null) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: AppColors.pillShadow,
                              ),
                              child: Text(
                                extraBadge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.sans(
                                  size: 10,
                                  weight: FontWeight.w800,
                                  color: AppColors.accentTextOf(context),
                                ),
                              ),
                            ),
                          ),
                        ],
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
      ),
    );
  }
}
