import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/chat_controller.dart';

/// Floating Pill Dock navigation bar with an elevated glowing coral `+` publish CTA
/// and an expandable active pill. Uses sibling replacement (`Get.offNamed`) across top-level tabs.
class TroclyBottomNav extends StatelessWidget {
  final int currentIndex;

  const TroclyBottomNav({
    Key? key,
    required this.currentIndex,
  }) : super(key: key);

  void _onTap(int index) {
    if (index == currentIndex) return;
    TroclyHaptics.selection();
    final auth =
        Get.isRegistered<AuthController>() ? Get.find<AuthController>() : null;
    final isLoggedIn = auth != null && auth.authToken.value.isNotEmpty;

    switch (index) {
      case 0:
        Get.offAllNamed('/feed');
        break;
      case 1:
        Get.offNamed('/search');
        break;
      case 2:
        if (!isLoggedIn) {
          auth?.setPendingRedirect('/publish');
          Get.toNamed('/login');
        } else {
          Get.toNamed('/publish');
        }
        break;
      case 3:
        Get.offNamed('/messages');
        break;
      case 4:
        Get.offNamed('/profile');
        break;
    }
  }

  String _t(String key, String fallback) {
    final v = key.tr;
    return v == key ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final chatCtrl = Get.isRegistered<ChatController>()
        ? Get.find<ChatController>()
        : null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context).withValues(alpha: 0.97),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: AppColors.lineOf(context),
                  width: 1,
                ),
                boxShadow: AppColors.navShadow,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _PillNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: _t('nav_home', 'Accueil'),
                    isActive: currentIndex == 0,
                    onTap: () => _onTap(0),
                  ),
                  _PillNavItem(
                    icon: Icons.search_rounded,
                    activeIcon: Icons.search_rounded,
                    label: _t('nav_explore', 'Explorer'),
                    isActive: currentIndex == 1,
                    onTap: () => _onTap(1),
                  ),
                  _CenterPublishButton(
                    tooltip: _t('nav_publish', 'Publier'),
                    isActive: currentIndex == 2,
                    onTap: () => _onTap(2),
                  ),
                  chatCtrl != null
                      ? Obx(() => _PillNavItem(
                            icon: Icons.chat_bubble_outline_rounded,
                            activeIcon: Icons.chat_bubble_rounded,
                            label: _t('nav_messages', 'Messages'),
                            isActive: currentIndex == 3,
                            badgeCount: chatCtrl.unreadCount.value,
                            onTap: () => _onTap(3),
                          ))
                      : _PillNavItem(
                          icon: Icons.chat_bubble_outline_rounded,
                          activeIcon: Icons.chat_bubble_rounded,
                          label: _t('nav_messages', 'Messages'),
                          isActive: currentIndex == 3,
                          onTap: () => _onTap(3),
                        ),
                  _PillNavItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: _t('nav_profile', 'Profil'),
                    isActive: currentIndex == 4,
                    onTap: () => _onTap(4),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterPublishButton extends StatelessWidget {
  final String tooltip;
  final bool isActive;
  final VoidCallback onTap;

  const _CenterPublishButton({
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEB764E), Color(0xFFD95B34)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: AppColors.coralShadow,
            border: isActive
                ? Border.all(color: Colors.white, width: 2)
                : null,
          ),
          child: const Icon(
            Icons.add_rounded,
            size: 25,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _PillNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final int badgeCount;
  final VoidCallback onTap;

  const _PillNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 13 : 10,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: isActive ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isActive ? AppColors.coralShadow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isActive ? activeIcon : icon,
                  size: 21,
                  color:
                      isActive ? AppColors.onAccent : AppColors.subTextOf(context),
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -5,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC62828),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isActive
                              ? AppColors.accent
                              : AppColors.surfaceOf(context),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.sans(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.onAccent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
