import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/favorites_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/auth_guard_bottom_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trocly_image.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({Key? key}) : super(key: key);

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  final AuthController _authController = Get.find<AuthController>();
  ListingModel? _listing;
  List<ListingModel> _similar = const [];
  bool _isLoadingListing = false;
  String _heroSource = 'feed';
  int _currentPhotoIndex = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    final arguments = Get.arguments;
    if (arguments is ListingModel) {
      _listing = arguments;
      _loadSimilar(_listing!.id);
    } else if (arguments is Map && arguments['listing'] is ListingModel) {
      _listing = arguments['listing'] as ListingModel;
      final source = arguments['heroSource'];
      if (source is String && source.isNotEmpty) _heroSource = source;
      _loadSimilar(_listing!.id);
    } else {
      final paramId = Get.parameters['id'];
      if (paramId != null && paramId.isNotEmpty) {
        _loadListingById(paramId);
      }
    }
  }

  Future<void> _loadSimilar(String id) async {
    if (!Get.isRegistered<ListingsController>()) return;
    final list = await Get.find<ListingsController>().fetchSimilarListings(id);
    if (mounted) {
      setState(() => _similar = list);
    }
  }

  Future<void> _loadListingById(String id) async {
    if (!Get.isRegistered<ListingsController>()) return;
    final ctrl = Get.find<ListingsController>();
    final cached =
        ctrl.listings.firstWhereOrNull((l) => l.id == id) ??
        ctrl.myListings.firstWhereOrNull((l) => l.id == id);
    if (cached != null) {
      if (mounted) setState(() => _listing = cached);
      _loadSimilar(id);
      return;
    }
    setState(() => _isLoadingListing = true);
    final fetched = await ctrl.fetchListingById(id);
    if (mounted) {
      setState(() {
        _listing = fetched;
        _isLoadingListing = false;
      });
      if (fetched != null) _loadSimilar(fetched.id);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _onProposeTroc() async {
    final ok = await AuthGuardBottomSheet.checkAuthOrShow(
      context,
      isLoggedIn: _authController.authToken.value.isNotEmpty,
      redirectRoute: _listing != null ? '/listing/${_listing!.id}' : null,
      redirectArguments: _listing,
    );
    if (!ok) return;
    if (_listing != null) {
      Get.toNamed('/propose-offer/${_listing!.id}', arguments: _listing);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingListing) {
      return Scaffold(
        backgroundColor: AppColors.bgOf(context),
        bottomNavigationBar: const TroclyBottomNav(currentIndex: 0),
        appBar: AppBar(title: const TroclyAppBarTitle(pageTitle: 'Détails')),
        body: const SingleChildScrollView(child: ListingDetailSkeleton()),
      );
    }
    if (_listing == null) {
      return Scaffold(
        backgroundColor: AppColors.bgOf(context),
        bottomNavigationBar: const TroclyBottomNav(currentIndex: 0),
        appBar: AppBar(title: const TroclyAppBarTitle(pageTitle: 'Détails')),
        body: const Center(child: Text('Annonce introuvable')),
      );
    }

    final item = _listing!;
    final photos = item.photos;
    final specs = Map<String, dynamic>.from(item.attributes)
      ..remove('wishes')
      ..removeWhere((_, v) => v == null || v.toString().trim().isEmpty);

    final sellerName =
        (item.userName != null && item.userName!.trim().isNotEmpty)
        ? item.userName!.trim()
        : 'Membre Trocly';
    final initials = sellerName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 0),
      appBar: AppBar(
        backgroundColor: AppColors.bgOf(context),
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: TroclyCircleIconBtn(
              icon: Icons.arrow_back_ios_new_rounded,
              onTap: () => Get.back(),
            ),
          ),
        ),
        centerTitle: true,
        title: const TroclyAppBarTitle(pageTitle: 'Détails'),
        actions: [
          if (Get.isRegistered<FavoritesController>())
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Obx(() {
                  final favCtrl = Get.find<FavoritesController>();
                  final liked = favCtrl.isFavorite(item.id);
                  return TroclyCircleIconBtn(
                    icon: liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    iconColor: liked
                        ? AppColors.accentTextOf(context)
                        : AppColors.inkOf(context),
                    tooltip: 'Favori',
                    onTap: () => favCtrl.toggleFavorite(item),
                  );
                }),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: TroclyCircleIconBtn(
                icon: Icons.ios_share_rounded,
                tooltip: 'Partager sur WhatsApp',
                onTap: () {
                  final shareText =
                      '🔄 Découvre « ${item.title} » à échanger sur Trocly (${item.city}) !\n'
                      'Souhait en échange : ${item.wishSummary}\n'
                      '👉 https://troclyapi-production.up.railway.app/listings/${item.id}';
                  Share.share(shareText, subject: 'Trocly — ${item.title}');
                },
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Photo encadrée arrondie 24px (style carte produit moderne)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        height: 290,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.isDark(context)
                              ? AppColors.surfaceOf(context)
                              : AppColors.imagePlaceholder,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: photos.isEmpty
                              ? Center(
                                  child: Icon(
                                    Icons.photo_outlined,
                                    size: 48,
                                    color: AppColors.subTextOf(context),
                                  ),
                                )
                              : PageView.builder(
                                  controller: _pageController,
                                  itemCount: photos.length,
                                  onPageChanged: (idx) =>
                                      setState(() => _currentPhotoIndex = idx),
                                  itemBuilder: (_, i) => TroclyImage(
                                    url: photos[i],
                                    fit: BoxFit.cover,
                                    targetWidth: 1200,
                                    heroTag: i == 0
                                        ? listingHeroTag(
                                            item.id,
                                            source: _heroSource,
                                          )
                                        : null,
                                    semanticLabel: item.localizedTitle,
                                  ),
                                ),
                        ),
                      ),
                      // Pilule flottante en bas à droite de la photo
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceOf(context),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: AppColors.pillShadow,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: const BoxDecoration(
                                      color: AppColors.accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.swap_horiz_rounded,
                                      size: 14,
                                      color: AppColors.onAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'barter_badge'.tr,
                                    style: AppTypography.sans(
                                      size: 12,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceOf(context),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: AppColors.pillShadow,
                              ),
                              child: Text(
                                item.localizedCondition,
                                style: AppTypography.sans(
                                  size: 11.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.inkOf(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Indicateurs pagination photo
                  if (photos.length > 1) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        photos.length,
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _currentPhotoIndex ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i == _currentPhotoIndex
                                ? AppColors.accent
                                : AppColors.borderStrong,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // Titre & métadonnées en pilules
                  Text(
                    item.localizedTitle,
                    style: AppTypography.serif(size: 23),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _infoPill(
                        context,
                        Icons.category_outlined,
                        item.localizedCategory,
                      ),
                      _infoPill(
                        context,
                        Icons.location_on_outlined,
                        item.localizedCity,
                      ),
                      _infoPill(
                        context,
                        Icons.verified_outlined,
                        item.localizedCondition,
                      ),
                      if ((item.attributes['views'] is num
                              ? (item.attributes['views'] as num).toInt()
                              : 0) >
                          0)
                        _infoPill(
                          context,
                          Icons.visibility_outlined,
                          ArabicContentHelper.isArabic
                              ? '${item.attributes['views']} مشاهدة'
                              : '${item.attributes['views']} vue(s)',
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Carte souhait d'échange
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.isDark(context)
                          ? AppColors.surfaceOf(context)
                          : AppColors.accentLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.isDark(context)
                            ? AppColors.lineOf(context)
                            : AppColors.accent.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            size: 20,
                            color: AppColors.onAccent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'wishes_label'.tr,
                                style: AppTypography.eyebrow(
                                  color: AppColors.accentTextOf(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.localizedWishSummary,
                                style: AppTypography.sans(
                                  size: 14,
                                  weight: FontWeight.w600,
                                  color: AppColors.inkOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Carte description + spécifications
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'description_label'.tr,
                          style: AppTypography.sans(
                            size: 15,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.localizedDescription.isNotEmpty
                              ? item.localizedDescription
                              : 'no_description'.tr,
                          style: AppTypography.sans(
                            size: 13.5,
                            color: AppColors.subTextOf(context),
                            height: 1.55,
                          ),
                        ),
                        if (specs.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const Divider(),
                          ...specs.entries.map(
                            (e) => _specRow(
                              context,
                              e.key[0].toUpperCase() + e.key.substring(1),
                              e.value.toString(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Carte vendeur blanche moderne (cliquable -> profil public)
                  GestureDetector(
                    onTap: () {
                      if (item.userId.isNotEmpty) {
                        Get.toNamed('/user/${item.userId}');
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 23,
                            backgroundColor: AppColors.isDark(context)
                                ? AppColors.surfaceOf(context)
                                : AppColors.accentLight,
                            child: Text(
                              initials.isEmpty ? 'T' : initials,
                              style: AppTypography.sans(
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.accentTextOf(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        sellerName,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.sans(
                                          size: 14.5,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 16,
                                      color: AppColors.isDark(context)
                                          ? AppColors.successLight
                                          : AppColors.success,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Téléphone vérifié · ${item.city}',
                                  style: AppTypography.sans(
                                    size: 12,
                                    color: AppColors.subTextOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: AppColors.subTextOf(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_similar.isNotEmpty) ...[
                    Text(
                      ArabicContentHelper.isArabic
                          ? 'إعلانات مشابهة للتبادل'
                          : 'Annonces similaires à échanger',
                      style: AppTypography.serif(size: 18),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 168,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _similar.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (ctx, idx) {
                          final sim = _similar[idx];
                          return GestureDetector(
                            onTap: () => Get.offNamed(
                              '/listing/${sim.id}',
                              arguments: {
                                'listing': sim,
                                'heroSource': 'similar',
                              },
                              preventDuplicates: false,
                            ),
                            child: Container(
                              width: 144,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceOf(ctx),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: AppColors.cardShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: double.infinity,
                                        color: AppColors.isDark(ctx)
                                            ? AppColors.surfaceOf(ctx)
                                            : AppColors.imagePlaceholder,
                                        child: sim.photos.isNotEmpty
                                            ? TroclyImage(
                                                url: sim.photos.first,
                                                fit: BoxFit.cover,
                                                heroTag: listingHeroTag(
                                                  sim.id,
                                                  source: 'similar',
                                                ),
                                              )
                                            : Icon(
                                                Icons.inventory_2_outlined,
                                                color: AppColors.subTextOf(ctx),
                                              ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    sim.localizedTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.sans(
                                      size: 12.5,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    sim.localizedCity,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.sans(
                                      size: 11,
                                      color: AppColors.subTextOf(ctx),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  Obx(() {
                    final isOwner =
                        _authController.userId.value.isNotEmpty &&
                        item.userId.isNotEmpty &&
                        item.userId == _authController.userId.value;
                    if (isOwner) return const SizedBox.shrink();
                    return Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Get.toNamed(
                            '/report',
                            arguments: {
                              'listingId': item.id,
                              'userId': item.userId,
                            },
                          );
                        },
                        icon: Icon(
                          Icons.flag_outlined,
                          size: 15,
                          color: AppColors.subTextOf(context),
                        ),
                        label: Text(
                          'report_listing'.tr,
                          style: AppTypography.sans(
                            size: 12.5,
                            color: AppColors.subTextOf(context),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Barre CTA collée au-dessus de la bottom nav
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgOf(context),
              border: Border(top: BorderSide(color: AppColors.lineOf(context))),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Obx(() {
              final isOwner =
                  _authController.userId.value.isNotEmpty &&
                  item.userId.isNotEmpty &&
                  item.userId == _authController.userId.value;
              if (isOwner) {
                return Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: PrimaryButton(
                        label: 'my_listings'.tr,
                        isOutlined: true,
                        onPressed: () => Get.toNamed('/my-listings'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: PrimaryButton(
                        label: 'edit_listing'.tr,
                        icon: Icons.edit_outlined,
                        onPressed: () =>
                            Get.toNamed('/publish', arguments: item),
                      ),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  SizedBox(
                    width: 118,
                    child: PrimaryButton(
                      label: 'nav_messages'.tr,
                      isOutlined: true,
                      onPressed: _onProposeTroc,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'propose_swap'.tr,
                      icon: Icons.swap_horiz_rounded,
                      onPressed: _onProposeTroc,
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _infoPill(BuildContext context, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.pillShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.accentTextOf(context)),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.sans(
              size: 12,
              weight: FontWeight.w600,
              color: AppColors.inkOf(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _specRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.sans(
              size: 13,
              color: AppColors.subTextOf(context),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.sans(size: 13, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
