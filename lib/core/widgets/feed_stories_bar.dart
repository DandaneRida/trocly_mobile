import 'package:flutter/material.dart';

import '../i18n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';

class FeedStoryItem {
  final String key;
  final IconData icon;
  final String labelFr;
  final String labelAr;
  final List<Color> ringColors;

  const FeedStoryItem({
    required this.key,
    required this.icon,
    required this.labelFr,
    required this.labelAr,
    required this.ringColors,
  });
}

/// Barre horizontale « Stories / Univers » style Vinted / Instagram en haut du Feed.
class FeedStoriesBar extends StatelessWidget {
  final String activeStoryKey;
  final ValueChanged<String> onSelectStory;

  const FeedStoriesBar({
    super.key,
    required this.activeStoryKey,
    required this.onSelectStory,
  });

  static const List<FeedStoryItem> stories = [
    FeedStoryItem(
      key: 'all',
      icon: Icons.local_fire_department_rounded,
      labelFr: 'Pour vous',
      labelAr: 'لك',
      ringColors: [Color(0xFFEB764E), Color(0xFFF5A623)],
    ),
    FeedStoryItem(
      key: 'swipe',
      icon: Icons.style_rounded,
      labelFr: 'Swipe ✨',
      labelAr: 'سحب ✨',
      ringColors: [Color(0xFFEC4899), Color(0xFFEB764E)],
    ),
    FeedStoryItem(
      key: 'femme',
      icon: Icons.checkroom_rounded,
      labelFr: 'Femme',
      labelAr: 'نساء',
      ringColors: [Color(0xFFE85D75), Color(0xFFEB764E)],
    ),
    FeedStoryItem(
      key: 'homme',
      icon: Icons.dry_cleaning_rounded,
      labelFr: 'Homme',
      labelAr: 'رجال',
      ringColors: [Color(0xFF3B7DDD), Color(0xFF56B4D3)],
    ),
    FeedStoryItem(
      key: 'enfant',
      icon: Icons.child_care_rounded,
      labelFr: 'Enfant',
      labelAr: 'أطفال',
      ringColors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
    ),
    FeedStoryItem(
      key: 'campus',
      icon: Icons.school_rounded,
      labelFr: 'Campus',
      labelAr: 'الجامعة',
      ringColors: [Color(0xFF2B7A57), Color(0xFF4ADE80)],
    ),
    FeedStoryItem(
      key: 'tech',
      icon: Icons.devices_rounded,
      labelFr: 'Tech',
      labelAr: 'تقنية',
      ringColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    ),
    FeedStoryItem(
      key: 'sport',
      icon: Icons.directions_bike_rounded,
      labelFr: 'Sport',
      labelAr: 'رياضة',
      ringColors: [Color(0xFF0EA5E9), Color(0xFF22C55E)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final surface = AppColors.surfaceOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);

    return SizedBox(
      height: 88,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (ctx, i) {
          final item = stories[i];
          final active = activeStoryKey == item.key;
          return GestureDetector(
            onTap: () {
              TroclyHaptics.selection();
              onSelectStory(item.key);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.all(2.4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: active
                          ? item.ringColors
                          : [
                              item.ringColors.first.withValues(alpha: 0.45),
                              item.ringColors.last.withValues(alpha: 0.45),
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: active ? AppColors.coralShadow : null,
                  ),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: active
                          ? item.ringColors.first.withValues(alpha: 0.14)
                          : surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.bgOf(context),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      size: 23,
                      color: active ? item.ringColors.first : ink,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  isAr ? item.labelAr : item.labelFr,
                  style: AppTypography.sans(
                    size: 11,
                    weight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? ink : sub,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
