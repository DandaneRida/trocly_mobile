import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/cycles_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../controllers/notifications_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/listing_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/state_page.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trocly_image.dart';
import '../../../../core/widgets/feed_stories_bar.dart';
import '../../../../core/widgets/zellige_pattern.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({Key? key}) : super(key: key);

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ListingsController _listingsController = Get.find<ListingsController>();
  final AuthController _authController = Get.find<AuthController>();
  final NotificationsController _notifController = Get.find<NotificationsController>();

  int _selectedCategoryIndex = 0;
  String _activeStoryKey = 'all';
  static const List<String> _fashionSizes = [
    'XS', 'S', 'M', 'L', 'XL', '37', '38', '39', '40', '41', '42', '43', '44',
  ];

  void _onSelectStory(String key) {
    if (key == 'swipe') {
      Get.toNamed('/swipe');
      return;
    }
    setState(() {
      if (_activeStoryKey == key && key != 'all') {
        _activeStoryKey = 'all';
        _selectedCategoryIndex = 0;
        _listingsController.clearSubFilters();
        _listingsController.filterByCategory('Tous');
        return;
      }
      _activeStoryKey = key;
      _listingsController.clearSubFilters();
      switch (key) {
        case 'femme':
        case 'homme':
        case 'enfant':
          _selectedCategoryIndex = 1; // Vêtements
          _listingsController.selectedGenderFilter.value = key;
          _listingsController.filterByCategory('Vêtements');
          break;
        case 'campus':
          _selectedCategoryIndex = 0;
          _listingsController.campusOnlyFilter.value = true;
          _listingsController.filterByCategory('Tous');
          break;
        case 'tech':
          _selectedCategoryIndex = 2; // Électronique
          _listingsController.filterByCategory('Électronique');
          break;
        case 'sport':
          _selectedCategoryIndex = 6; // Sport
          _listingsController.filterByCategory('Sport');
          break;
        default:
          _selectedCategoryIndex = 0;
          _listingsController.filterByCategory('Tous');
      }
    });
  }
  final List<String> _categories = const [
    'Tout',
    'Vêtements',
    'Électronique',
    'Maison',
    'Véhicules',
    'Livres',
    'Sport',
    'Bricolage',
  ];

  String _translateCategory(String cat) {
    return ArabicContentHelper.translateCategory(cat);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listingsController.fetchCities();
      _listingsController.fetchListings();
      _listingsController.fetchSmartMatches();
      _notifController.fetchUnreadCount();
      if (Get.isRegistered<CyclesController>()) {
        Get.find<CyclesController>().refreshAll();
      }
    });
  }

  void _showCityPicker() {
    if (_listingsController.cities.isEmpty) {
      _listingsController.fetchCities();
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgOf(context),
      builder: (ctx) {
        return SafeArea(
          child: Obx(() {
            final cities = _listingsController.cities;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('choose_city'.tr, style: AppTypography.serif(size: 21)),
                  const SizedBox(height: 4),
                  Text(
                    'choose_city_sub'.tr,
                    style: AppTypography.sans(size: 12.5, color: AppColors.subTextOf(context)),
                  ),
                  const SizedBox(height: 14),
                  if (cities.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: AppColors.accentTextOf(context),
                              strokeWidth: 2,
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () => _listingsController.fetchCities(),
                              child: Text(
                                'Réessayer',
                                style: AppTypography.sans(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: AppColors.accentTextOf(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: cities.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final isAll = idx == 0;
                          final city = isAll ? null : cities[idx - 1];
                          final isSelected = isAll
                              ? _listingsController.selectedCityId.value == null
                              : (city!.name == _listingsController.selectedCity.value &&
                                  _listingsController.selectedCityId.value != null);
                          final label = isAll
                              ? (ArabicContentHelper.isArabic ? 'كل المدن' : 'Toutes les villes')
                              : city!.localizedName;
                          return InkWell(
                            onTap: () {
                              if (isAll) {
                                _authController.selectedCity.value = 'Toutes les villes';
                                _listingsController.changeCity('Toutes les villes');
                              } else {
                                _authController.selectedCity.value = city!.name;
                                _listingsController.changeCity(city.name);
                              }
                              Navigator.pop(ctx);
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.accentLight : AppColors.surfaceOf(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.accent
                                      : AppColors.lineOf(context),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    label,
                                    style: AppTypography.sans(
                                      size: 14.5,
                                      weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.accentTextOf(context)
                                          : AppColors.inkOf(context),
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 19,
                                      color: AppColors.accentTextOf(context),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 0),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'trocly_ai_fab',
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        onPressed: () => Get.toNamed('/ai-assistant'),
        icon: const Icon(Icons.mic_rounded, size: 20),
        label: Text(
          ArabicContentHelper.isArabic ? 'مساعد ذكي ✨' : 'Assistant IA ✨',
          style: AppTypography.sans(
            size: 13,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(
        child: NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                scrollInfo.metrics.maxScrollExtent - 240) {
              _listingsController.fetchMoreListings();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: () async {
              await _listingsController.fetchListings();
              await _listingsController.fetchSmartMatches();
            },
            color: AppColors.accentTextOf(context),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                final crossAxisCount = maxW >= 960
                    ? 4
                    : maxW >= 640
                        ? 3
                        : 2;
                final sidePad = maxW > 1120 ? (maxW - 1120) / 2 + 20 : 20.0;
                final isDark = AppColors.isDark(context);

                return CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
              // Top header + pill search + hero banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Logo « trocly. » + boutons circulaires blancs
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AppTypography.wordmark(
                            size: 27,
                            color: AppColors.inkOf(context),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TroclyCircleIconBtn(
                                icon: Icons.style_rounded,
                                tooltip: ArabicContentHelper.isArabic
                                    ? 'تصفح بالسحب'
                                    : 'Swipe & Match',
                                onTap: () => Get.toNamed('/swipe'),
                              ),
                              const SizedBox(width: 8),
                              Obx(() {
                            final loggedIn = _authController.authToken.value.isNotEmpty;
                            if (!loggedIn) {
                              return Row(
                                children: [
                                  TroclyCircleIconBtn(
                                    icon: Icons.location_on_outlined,
                                    onTap: _showCityPicker,
                                    tooltip: 'Changer de ville',
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      _authController.clearPendingRedirect();
                                      Get.toNamed('/login');
                                    },
                                    child: Container(
                                      height: 40,
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      decoration: BoxDecoration(
                                        color: AppColors.accent,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: AppColors.coralShadow,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        'login_btn'.tr,
                                        style: AppTypography.sans(
                                          size: 13,
                                          weight: FontWeight.w700,
                                          color: AppColors.onAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }
                            final unreadNotifs = _notifController.unreadCount.value;
                            return Row(
                              children: [
                                TroclyCircleIconBtn(
                                  icon: Icons.notifications_none_rounded,
                                  badgeCount: unreadNotifs,
                                  tooltip: 'Notifications',
                                  onTap: () async {
                                    await Get.toNamed('/notifications');
                                    _notifController.fetchUnreadCount();
                                  },
                                ),
                                const SizedBox(width: 8),
                                TroclyCircleIconBtn(
                                  icon: Icons.inventory_2_outlined,
                                  tooltip: 'Mes annonces',
                                  onTap: () => Get.toNamed('/my-listings'),
                                ),
                              ],
                            );
                          }),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Pill search bar blanche avec icône filtre intégrée
                      GestureDetector(
                        onTap: () => Get.toNamed('/search'),
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: AppColors.cardShadow,
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.search_rounded,
                                  size: 20, color: AppColors.subTextOf(context)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'search_hint'.tr,
                                  style: AppTypography.sans(
                                    size: 13.5,
                                    color: AppColors.subTextOf(context),
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Get.toNamed('/ai-assistant'),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.mic_rounded,
                                    size: 17,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.bgOf(context),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.tune_rounded,
                                    size: 17, color: AppColors.inkOf(context)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Sélecteur de ville moderne
                      GestureDetector(
                        onTap: _showCityPicker,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.lineOf(context)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_rounded,
                                size: 15,
                                color: AppColors.accentTextOf(context),
                              ),
                              const SizedBox(width: 5),
                              Obx(() => Text(
                                    ArabicContentHelper.translateCity(
                                        _listingsController.selectedCity.value),
                                    style: AppTypography.sans(
                                      size: 12.5,
                                      weight: FontWeight.w700,
                                      color: AppColors.inkOf(context),
                                    ),
                                  )),
                              Text(
                                ' · ${'change_city'.tr}',
                                style: AppTypography.sans(
                                  size: 12,
                                  color: AppColors.subTextOf(context),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 16, color: AppColors.subTextOf(context)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Bannière héro Terracotta & Zellige marocain moderne
                      Container(
                        height: 142,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: LinearGradient(
                            colors: isDark
                                ? const [Color(0xFF3E2218), Color(0xFF251813)]
                                : const [Color(0xFFEB764E), Color(0xFFC8522B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: isDark
                              ? Border.all(
                                  color: AppColors.lineOf(context),
                                  width: 1,
                                )
                              : null,
                          boxShadow: AppColors.coralShadow,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Stack(
                            children: [
                              const Positioned.fill(
                                child: ZelligePatternOverlay(
                                  color: Colors.white,
                                  opacity: 0.08,
                                  tileSize: 42,
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        18,
                                        16,
                                        8,
                                        16,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'hero_title'.tr,
                                                style: AppTypography.serif(
                                                  size: 18,
                                                  color: Colors.white,
                                                  height: 1.18,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'hero_sub'.tr,
                                                style: AppTypography.sans(
                                                  size: 11.5,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.9),
                                                ),
                                              ),
                                            ],
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              if (_authController
                                                  .authToken.value.isEmpty) {
                                                _authController
                                                    .setPendingRedirect(
                                                        '/publish');
                                                Get.toNamed('/login');
                                              } else {
                                                Get.toNamed('/publish');
                                              }
                                            },
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 7),
                                              decoration: BoxDecoration(
                                                color: AppColors.surfaceOf(
                                                    context),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                'publish_item'.tr,
                                                style: AppTypography.sans(
                                                  size: 11.5,
                                                  weight: FontWeight.w700,
                                                  color:
                                                      AppColors.inkOf(context),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Image.asset(
                                          'assets/images/welcome_exchange.jpg',
                                          height: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Stories visuelles (Pour vous, Femme, Homme, Enfant, Campus, Tech, Sport)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: FeedStoriesBar(
                    activeStoryKey: _activeStoryKey,
                    onSelectStory: _onSelectStory,
                  ),
                ),
              ),

              // Pilules de catégories horizontales (Vêtements en 1ère catégorie)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 56,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 9),
                    itemBuilder: (context, index) {
                      final isSelected = _selectedCategoryIndex == index;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategoryIndex = index;
                            _activeStoryKey = index == 0 ? 'all' : '';
                          });
                          if (index != 1) {
                            _listingsController.selectedGenderFilter.value = '';
                            _listingsController.selectedSizeFilter.value = '';
                          }
                          _listingsController.campusOnlyFilter.value = false;
                          _listingsController.filterByCategory(
                            index == 0 ? 'Tous' : _categories[index],
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.accent : AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: isSelected
                                ? AppColors.coralShadow
                                : AppColors.pillShadow,
                          ),
                          child: Text(
                            _translateCategory(_categories[index]),
                            style: AppTypography.sans(
                              size: 13,
                              weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.onAccent
                                  : AppColors.inkOf(context),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Sous-filtres Mode (Femme / Homme / Enfant + Taille / Pointure) & Campus
              Obx(() {
                final showFashionBar = _selectedCategoryIndex == 1 ||
                    _listingsController.selectedGenderFilter.value.isNotEmpty;
                final campusOnly = _listingsController.campusOnlyFilter.value;
                if (!showFashionBar && !campusOnly) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                final isAr = ArabicContentHelper.isArabic;
                final curGender = _listingsController.selectedGenderFilter.value;
                final curSize = _listingsController.selectedSizeFilter.value;

                if (campusOnly && !showFashionBar) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.school_rounded,
                                  size: 15,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isAr
                                      ? 'تصفية: إعلانات الجامعات والحرم الجامعي'
                                      : 'Filtre actif : Campus & Étudiants',
                                  style: AppTypography.sans(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: AppColors.success,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    setState(() => _activeStoryKey = 'all');
                                    _listingsController.clearSubFilters();
                                  },
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final genderItems = [
                  {'k': '', 'label': isAr ? 'الكل' : 'Tous'},
                  {'k': 'femme', 'label': isAr ? '👗 نساء' : '👗 Femme'},
                  {'k': 'homme', 'label': isAr ? '👔 رجال' : '👔 Homme'},
                  {'k': 'enfant', 'label': isAr ? '🧸 أطفال' : '🧸 Enfant'},
                ];

                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            itemCount: genderItems.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (ctx, i) {
                              final g = genderItems[i];
                              final sel = curGender == g['k'];
                              return ChoiceChip(
                                label: Text(g['label']!),
                                selected: sel,
                                selectedColor: AppColors.accent,
                                backgroundColor: AppColors.surfaceOf(ctx),
                                labelStyle: AppTypography.sans(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: sel ? Colors.white : AppColors.inkOf(ctx),
                                ),
                                onSelected: (_) {
                                  _listingsController.selectedGenderFilter.value = g['k']!;
                                  setState(() {
                                    _activeStoryKey = g['k']!.isEmpty ? '' : g['k']!;
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 32,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            itemCount: _fashionSizes.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 6),
                            itemBuilder: (ctx, i) {
                              final sz = _fashionSizes[i];
                              final sel = curSize == sz;
                              return ChoiceChip(
                                label: Text(sz),
                                selected: sel,
                                visualDensity: VisualDensity.compact,
                                selectedColor: AppColors.inkOf(ctx),
                                backgroundColor: AppColors.surfaceOf(ctx),
                                labelStyle: AppTypography.sans(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: sel
                                      ? AppColors.bgOf(ctx)
                                      : AppColors.subTextOf(ctx),
                                ),
                                onSelected: (v) {
                                  _listingsController.selectedSizeFilter.value =
                                      v ? sz : '';
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // Phase 2.1: Smart Matching horizontal carousel (« Double Coïncidence »)
              Obx(() {
                final matches = _listingsController.smartMatches;
                if (matches.isEmpty) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                return SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                              color: AppColors.accentTextOf(context),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'smart_matches'.tr,
                                style: AppTypography.serif(size: 17),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 158,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          scrollDirection: Axis.horizontal,
                          itemCount: matches.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (_, idx) {
                            final m = matches[idx];
                            return GestureDetector(
                              onTap: () =>
                                  Get.toNamed('/listing/${m.id}', arguments: m),
                              child: Container(
                                width: 250,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceOf(context),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: AppColors.cardShadow,
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        width: 82,
                                        height: double.infinity,
                                        color: AppColors.imagePlaceholder,
                                        child: m.photos.isNotEmpty
                                            ? TroclyImage(
                                                url: m.photos.first,
                                                fit: BoxFit.cover,
                                              )
                                            : const Icon(Icons.photo_outlined),
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppColors.accentLight,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '${m.matchScore ?? 85}% match',
                                              style: AppTypography.sans(
                                                size: 10.5,
                                                weight: FontWeight.w700,
                                                color: AppColors.onAccent,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            m.localizedTitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.sans(
                                                size: 13,
                                                weight: FontWeight.w700),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            ArabicContentHelper.isArabic
                                                ? m.localizedCity
                                                : (m.matchReason ?? m.localizedCity),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.sans(
                                              size: 11,
                                              color: AppColors.subTextOf(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // 3-Way Triangular Barter Cycle Discovery Banner (A -> B -> C -> A)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: Obx(() {
                    final loggedIn = _authController.authToken.value.isNotEmpty;
                    final cyclesCtrl = Get.isRegistered<CyclesController>()
                        ? Get.find<CyclesController>()
                        : null;
                    final count = cyclesCtrl != null
                        ? cyclesCtrl.discoveredCycles.length
                        : 0;
                    final isAr = ArabicContentHelper.isArabic;

                    return GestureDetector(
                      onTap: () {
                        if (!loggedIn) {
                          _authController.setPendingRedirect('/cycles');
                          Get.toNamed('/login');
                        } else {
                          Get.toNamed('/cycles');
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.28),
                          ),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.accentLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.hub_rounded,
                                size: 20,
                                color: AppColors.accentTextOf(context),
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
                                          isAr
                                              ? 'مقايضة ثلاثية ذكية (A ⇄ B ⇄ C)'
                                              : 'Échange à 3 · Cycles A ⇄ B ⇄ C',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.sans(
                                            size: 13,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (count > 0) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.accent,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '$count',
                                            style: const TextStyle(
                                              color: AppColors.onAccent,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isAr
                                        ? 'اكتشف دورات التبادل بين 3 أعضاء عندما لا يكفي التبادل الثنائي'
                                        : 'Quand A veut B, B veut C et C veut A — échangez à trois !',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.sans(
                                      size: 11.5,
                                      color: AppColors.subTextOf(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 19,
                              color: AppColors.accentTextOf(context),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),

              // Titre de section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text('recent_nearby'.tr,
                            style: AppTypography.serif(size: 19)),
                      ),
                      Obx(() {
                        final n = _listingsController.visibleFeedListings.length;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            ArabicContentHelper.isArabic
                                ? '$n إعلان'
                                : '$n annonce${n > 1 ? 's' : ''}',
                            style: AppTypography.sans(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: AppColors.subTextOf(context),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              // Grille d'annonces / Skeletons (Phase 1.4) / états vides
              Obx(() {
                if (_listingsController.isLoading.value &&
                    _listingsController.listings.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: ListingGridSkeleton(count: 4),
                  );
                }

                final visible = _listingsController.visibleFeedListings;
                if (visible.isEmpty) {
                  final hasSubFilter = _listingsController
                          .selectedGenderFilter.value.isNotEmpty ||
                      _listingsController.selectedSizeFilter.value.isNotEmpty ||
                      _listingsController.campusOnlyFilter.value;
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: StatePage(
                      type: StatePageType.emptyCity,
                      actionLabel: hasSubFilter
                          ? (ArabicContentHelper.isArabic
                              ? 'إزالة الفلاتر'
                              : 'Réinitialiser les filtres')
                          : 'Changer de ville',
                      onAction: hasSubFilter
                          ? () {
                              setState(() => _activeStoryKey = 'all');
                              _listingsController.clearSubFilters();
                            }
                          : _showCityPicker,
                    ),
                  );
                }

                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, 28),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: crossAxisCount >= 3 ? 0.72 : 0.68,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 20,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index == visible.length - 4 &&
                            _listingsController.hasMore.value &&
                            !_listingsController.isLoadingMore.value) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _listingsController.fetchMoreListings();
                          });
                        }
                        final item = visible[index];
                        return ListingCard(
                          id: item.id,
                          title: item.title,
                          condition: item.condition,
                          cityName: item.city,
                          photoUrl: item.photos.isNotEmpty ? item.photos.first : null,
                          wishLabel: item.wishSummary,
                          listingModel: item,
                          heroSource: 'feed',
                          onTap: () => Get.toNamed('/listing/${item.id}', arguments: item),
                        );
                      },
                      childCount: visible.length,
                    ),
                  ),
                );
              }),
              Obx(() {
                if (!_listingsController.isLoadingMore.value) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: AppColors.accentTextOf(context),
                          strokeWidth: 2.2,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
              },
            ),
        ),
        ),
      ),
    );
  }
}
