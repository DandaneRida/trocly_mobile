import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/favorites_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trocly_image.dart';

/// Mode « Swipe & Match » (Tinder du Troc) :
/// Glissez à droite (♥ Favori + Proposer un troc) ou à gauche (✕ Passer).
class SwipeMatchScreen extends StatefulWidget {
  const SwipeMatchScreen({super.key});

  @override
  State<SwipeMatchScreen> createState() => _SwipeMatchScreenState();
}

class _SwipeMatchScreenState extends State<SwipeMatchScreen> {
  final ListingsController _listingsCtrl = Get.find<ListingsController>();
  int _index = 0;
  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;

  List<ListingModel> get _deck {
    final myId = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().userId.value
        : '';
    return _listingsCtrl.visibleFeedListings
        .where((item) => myId.isEmpty || item.userId != myId)
        .toList();
  }

  void _swipeLeft(List<ListingModel> deck) {
    if (_index >= deck.length) return;
    TroclyHaptics.light();
    setState(() {
      _index++;
      _dragOffset = Offset.zero;
      _isDragging = false;
    });
  }

  void _swipeRight(List<ListingModel> deck, {bool openOffer = false}) {
    if (_index >= deck.length) return;
    final item = deck[_index];
    TroclyHaptics.medium();

    if (Get.isRegistered<FavoritesController>()) {
      final fav = Get.find<FavoritesController>();
      if (!fav.isFavorite(item.id)) {
        fav.toggleFavorite(item);
      }
    }

    setState(() {
      _index++;
      _dragOffset = Offset.zero;
      _isDragging = false;
    });

    if (openOffer) {
      Get.toNamed('/propose-offer/${item.id}', arguments: item);
      return;
    }

    final isAr = ArabicContentHelper.isArabic;
    Get.snackbar(
      isAr ? 'تمت الإضافة للمفضلة ♥' : 'Ajouté aux favoris ♥',
      isAr
          ? '« ${item.localizedTitle} » محفوظ. اضغط لاقتراح مقايضة!'
          : '« ${item.localizedTitle} » sauvegardé !',
      mainButton: TextButton(
        onPressed: () =>
            Get.toNamed('/propose-offer/${item.id}', arguments: item),
        child: Text(
          isAr ? 'اقترح مقايضة' : 'Proposer',
          style: const TextStyle(
            color: AppColors.accent,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      duration: const Duration(seconds: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final bg = AppColors.bgOf(context);
    final surface = AppColors.surfaceOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);
    final line = AppColors.lineOf(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: TroclyCircleIconBtn(
              icon: Icons.arrow_back_rounded,
              tooltip: isAr ? 'رجوع' : 'Retour',
              onTap: () => Get.back(),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isAr ? 'اكتشف بالمقايضة السريعة ✨' : 'Swipe & Match ✨',
              style: AppTypography.sans(
                size: 16,
                weight: FontWeight.w800,
                color: ink,
              ),
            ),
            Text(
              isAr
                  ? 'اسحب يميناً للإعجاب أو يساراً للتمرير'
                  : 'Glissez à droite ♥ ou à gauche ✕',
              style: AppTypography.sans(
                size: 11,
                weight: FontWeight.w600,
                color: AppColors.accentTextOf(context),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: TroclyCircleIconBtn(
                icon: Icons.refresh_rounded,
                tooltip: isAr ? 'إعادة من البداية' : 'Recommencer',
                onTap: () => setState(() {
                  _index = 0;
                  _dragOffset = Offset.zero;
                }),
              ),
            ),
          ),
        ],
      ),
      body: Obx(() {
        final deck = _deck;
        if (deck.isEmpty || _index >= deck.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.style_rounded,
                      size: 34,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr
                        ? 'لقد تصفحت جميع الإعلانات!'
                        : 'Vous avez tout parcouru !',
                    textAlign: TextAlign.center,
                    style: AppTypography.serif(size: 20, color: ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'عد إلى البداية أو غيّر المدينة لاكتشاف المزيد.'
                        : 'Recommencez la pile ou explorez une autre ville.',
                    textAlign: TextAlign.center,
                    style: AppTypography.sans(size: 13, color: sub),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => setState(() {
                      _index = 0;
                      _dragOffset = Offset.zero;
                    }),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: Text(
                      isAr ? 'إعادة التصفح' : 'Revoir la pile',
                      style: AppTypography.sans(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final current = deck[_index];
        final next = _index + 1 < deck.length ? deck[_index + 1] : null;
        final angle = (_dragOffset.dx / 320).clamp(-0.22, 0.22);
        final likeOpacity = (_dragOffset.dx / 110).clamp(0.0, 1.0);
        final passOpacity = (-_dragOffset.dx / 110).clamp(0.0, 1.0);

        return Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (next != null)
                          Transform.scale(
                            scale: 0.94,
                            child: Opacity(
                              opacity: 0.72,
                              child: _buildDeckCard(
                                context,
                                next,
                                surface,
                                ink,
                                sub,
                                line,
                                isAr,
                              ),
                            ),
                          ),
                        GestureDetector(
                          onPanStart: (_) => setState(() => _isDragging = true),
                          onPanUpdate: (details) {
                            setState(() {
                              _dragOffset += details.delta;
                            });
                          },
                          onPanEnd: (_) {
                            if (_dragOffset.dx > 95) {
                              _swipeRight(deck);
                            } else if (_dragOffset.dx < -95) {
                              _swipeLeft(deck);
                            } else {
                              setState(() {
                                _dragOffset = Offset.zero;
                                _isDragging = false;
                              });
                            }
                          },
                          onTap: () => Get.toNamed(
                            '/listing/${current.id}',
                            arguments: current,
                          ),
                          child: AnimatedContainer(
                            duration: _isDragging
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutBack,
                            transform: Matrix4.identity()
                              ..translateByDouble(
                                _dragOffset.dx,
                                _dragOffset.dy * 0.25,
                                0,
                                1,
                              )
                              ..rotateZ(angle),
                            child: Stack(
                              children: [
                                _buildDeckCard(
                                  context,
                                  current,
                                  surface,
                                  ink,
                                  sub,
                                  line,
                                  isAr,
                                ),
                                if (likeOpacity > 0.05)
                                  Positioned(
                                    top: 24,
                                    left: 20,
                                    child: Opacity(
                                      opacity: likeOpacity,
                                      child: _swipeStamp(
                                        isAr ? 'أعجبني ♥' : 'J’AIME ♥',
                                        AppColors.success,
                                      ),
                                    ),
                                  ),
                                if (passOpacity > 0.05)
                                  Positioned(
                                    top: 24,
                                    right: 20,
                                    child: Opacity(
                                      opacity: passOpacity,
                                      child: _swipeStamp(
                                        isAr ? 'تخطي ✕' : 'PASSER ✕',
                                        AppColors.error,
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
                ),
              ),
            ),
            // Bottom action buttons
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _roundActionBtn(
                      icon: Icons.close_rounded,
                      color: AppColors.error,
                      surface: surface,
                      line: line,
                      size: 56,
                      tooltip: isAr ? 'تخطي' : 'Passer',
                      onTap: () => _swipeLeft(deck),
                    ),
                    const SizedBox(width: 18),
                    _roundActionBtn(
                      icon: Icons.swap_horiz_rounded,
                      color: Colors.white,
                      bgColor: AppColors.accent,
                      surface: surface,
                      line: line,
                      size: 64,
                      tooltip: isAr ? 'اقترح مقايضة الآن' : 'Proposer un troc',
                      onTap: () => _swipeRight(deck, openOffer: true),
                    ),
                    const SizedBox(width: 18),
                    _roundActionBtn(
                      icon: Icons.favorite_rounded,
                      color: AppColors.success,
                      surface: surface,
                      line: line,
                      size: 56,
                      tooltip: isAr ? 'إضافة للمفضلة' : 'Aimer & sauvegarder',
                      onTap: () => _swipeRight(deck),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _swipeStamp(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _roundActionBtn({
    required IconData icon,
    required Color color,
    required Color surface,
    required Color line,
    Color? bgColor,
    required double size,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size / 2),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bgColor ?? surface,
            shape: BoxShape.circle,
            border: bgColor == null ? Border.all(color: line) : null,
            boxShadow:
                bgColor != null ? AppColors.coralShadow : AppColors.cardShadow,
          ),
          child: Icon(icon, color: color, size: size * 0.46),
        ),
      ),
    );
  }

  Widget _buildDeckCard(
    BuildContext context,
    ListingModel item,
    Color surface,
    Color ink,
    Color sub,
    Color line,
    bool isAr,
  ) {
    final photo = item.photos.isNotEmpty ? item.photos.first : null;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: line),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(25)),
                  child: photo != null
                      ? TroclyImage(
                          url: photo,
                          targetWidth: 700,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: AppColors.imagePlaceholder,
                          child: const Icon(Icons.inventory_2_outlined, size: 54),
                        ),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 13,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.localizedCity,
                          style: AppTypography.sans(
                            size: 12,
                            weight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (item.fashionBadge != null || item.campus != null)
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        item.fashionBadge ?? '🎓 ${item.campus}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        item.localizedCondition,
                        style: AppTypography.sans(
                          size: 11,
                          weight: FontWeight.w800,
                          color: AppColors.accentTextOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.localizedCategory,
                      style: AppTypography.sans(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: sub,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.localizedTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.serif(size: 19, color: ink),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${isAr ? 'يبحث عن:' : 'Cherche :'} ${item.localizedWishSummary}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sans(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: AppColors.accentTextOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
