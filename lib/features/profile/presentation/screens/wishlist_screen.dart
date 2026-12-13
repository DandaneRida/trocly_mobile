import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../controllers/wishlist_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/listing_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({Key? key}) : super(key: key);

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late final WishlistController _ctrl;
  final _titleController = TextEditingController();
  String _selectedCategory = 'Vêtements';
  int _priority = 2;

  static const List<String> _categories = [
    'Vêtements',
    'Électronique',
    'Maison',
    'Véhicules',
    'Sport',
    'Livres',
    'Bricolage',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = Get.isRegistered<WishlistController>()
        ? Get.find<WishlistController>()
        : Get.put(WishlistController(), permanent: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ctrl.loadAll();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _submitWish() async {
    final txt = _titleController.text.trim();
    if (txt.length < 2) return;
    final ok = await _ctrl.addWishlist(
      title: txt,
      category: _selectedCategory,
      priority: _priority,
    );
    if (ok) {
      _titleController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 4),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(
          pageTitle: isAr ? 'قائمة رغباتي والتوصيات' : 'Ma Wishlist & Recommandations',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _ctrl.loadAll,
        color: AppColors.accent,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            // Add New DB-Backed Wishlist Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(22),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded,
                          size: 19, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'ماذا تبحث عنه للمقايضة؟'
                              : 'Que recherchez-vous en échange ?',
                          style: AppTypography.serif(size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'تُحفظ رغباتك في قاعدة البيانات لتشغيل محرك التوصيات المخصص لك.'
                        : 'Enregistré en base de données pour alimenter vos recommandations personnalisées.',
                    style: AppTypography.sans(
                        size: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _titleController,
                    onSubmitted: (_) => _submitWish(),
                    decoration: InputDecoration(
                      hintText: isAr
                          ? 'مثال: سماعات بلوتوث، دراجة جبلية، كتاب...'
                          : 'Ex : Casque Bluetooth, Vélo VTT, Console…',
                      prefixIcon: const Icon(Icons.bookmark_add_outlined, size: 19),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.bgOf(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.lineOf(context)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCategory,
                              isExpanded: true,
                              items: _categories
                                  .map((c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(
                                          ArabicContentHelper.translateCategory(c),
                                          style: AppTypography.sans(size: 12.5),
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedCategory = v);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ChoiceChip(
                        label: Text(
                          isAr ? 'أولوية عالية' : 'Priorité haute',
                          style: AppTypography.sans(
                            size: 12,
                            weight: FontWeight.w600,
                            color: _priority == 3 ? Colors.white : AppColors.inkOf(context),
                          ),
                        ),
                        selected: _priority == 3,
                        selectedColor: AppColors.accent,
                        backgroundColor: AppColors.bgOf(context),
                        onSelected: (sel) =>
                            setState(() => _priority = sel ? 3 : 2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Obx(
                    () => PrimaryButton(
                      label: isAr ? 'إضافة إلى قائمة رغباتي' : 'Publier dans ma Wishlist',
                      height: 44,
                      isLoading: _ctrl.isSaving.value,
                      onPressed: _submitWish,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Published DB Wishlists Pills
            Obx(() {
              if (_ctrl.wishlists.isEmpty) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'رغباتي المنشورة' : 'MES SOUHAITS ENREGISTRÉS',
                    style: AppTypography.eyebrow(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _ctrl.wishlists.map((w) {
                      return Container(
                        padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                        decoration: BoxDecoration(
                          color: w.priority >= 3
                              ? (AppColors.isDark(context)
                                  ? AppColors.accent.withValues(alpha: 0.22)
                                  : AppColors.accentLight)
                              : AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: w.priority >= 3
                                ? AppColors.accent
                                : AppColors.lineOf(context),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (w.priority >= 3) ...[
                              const Icon(Icons.bolt_rounded,
                                  size: 15, color: AppColors.accent),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              w.localizedTitle,
                              style: AppTypography.sans(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: AppColors.inkOf(context),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => _ctrl.deleteWishlist(w.id),
                              child: Icon(Icons.close_rounded,
                                  size: 15, color: AppColors.subTextOf(context)),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                ],
              );
            }),

            // Personalized Recommendations Grid
            Text(
              isAr
                  ? 'توصيات مخصصة لك حسب رغباتك'
                  : 'Recommandations personnalisées pour vous',
              style: AppTypography.serif(size: 19),
            ),
            const SizedBox(height: 12),
            Obx(() {
              if (_ctrl.isLoading.value && _ctrl.recommendations.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                );
              }
              if (_ctrl.recommendations.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    isAr
                        ? 'أضف رغباتك أعلاه للحصول على اقتراحات فورية.'
                        : 'Ajoutez vos souhaits ci-dessus pour recevoir des recommandations sur mesure.',
                    style: AppTypography.sans(
                        size: 13, color: AppColors.textSecondary),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.68,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 20,
                ),
                itemCount: _ctrl.recommendations.length,
                itemBuilder: (_, idx) {
                  final item = _ctrl.recommendations[idx];
                  return ListingCard(
                    id: item.id,
                    title: item.localizedTitle,
                    condition: item.condition,
                    cityName: item.city,
                    photoUrl: item.photos.isNotEmpty ? item.photos.first : null,
                    wishLabel: item.matchReason ?? item.localizedWishSummary,
                    listingModel: item,
                    onTap: () =>
                        Get.toNamed('/listing/${item.id}', arguments: item),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}
