import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../../../shared/constants/navigation_constants.dart';
import '../../../features/notifications/data/providers/notification_provider.dart';

class _NavItem {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final String route;

  const _NavItem({
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.route,
  });
}

/// Derives the active tab index from GoRouter's current location.
int _indexFromLocation(String location) {
  if (location.startsWith(NavigationConstants.airports)) return 1;
  if (location.startsWith(NavigationConstants.orders)) return 2;
  if (location.startsWith(NavigationConstants.notifications)) return 3;
  if (location.startsWith(NavigationConstants.profile)) return 4;
  return 0;
}

/// Bottom navigation bar with Lucide icons, active state glow, and animated indicator
class AppNavBar extends ConsumerWidget {
  const AppNavBar({super.key});

  static const _navItems = [
    _NavItem(
      icon: LucideIcons.home,
      activeIcon: LucideIcons.home,
      label: 'Home',
      route: NavigationConstants.home,
    ),
    _NavItem(
      icon: LucideIcons.planeTakeoff,
      activeIcon: LucideIcons.planeTakeoff,
      label: 'Airports',
      route: NavigationConstants.airports,
    ),
    _NavItem(
      icon: LucideIcons.clipboardList,
      activeIcon: LucideIcons.clipboardList,
      label: 'Orders',
      route: NavigationConstants.orders,
    ),
    _NavItem(
      icon: LucideIcons.bell,
      activeIcon: LucideIcons.bell,
      label: 'Alerts',
      route: NavigationConstants.notifications,
    ),
    _NavItem(
      icon: LucideIcons.user,
      activeIcon: LucideIcons.user,
      label: 'Profile',
      route: NavigationConstants.profile,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _indexFromLocation(location);

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_navItems.length, (index) {
              final item = _navItems[index];
              final isSelected = currentIndex == index;

              return Expanded(
                child: _NavItemWidget(
                  item: item,
                  isSelected: isSelected,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go(item.route);
                  },
                  showNotificationBadge: index == 3,
                  notificationCount: index == 3
                      ? ref.watch(unreadNotificationsCountProvider)
                      : 0,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItemWidget extends StatelessWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showNotificationBadge;
  final int notificationCount;

  const _NavItemWidget({
    required this.item,
    required this.isSelected,
    required this.onTap,
    required this.showNotificationBadge,
    required this.notificationCount,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primary : AppColors.inkMuted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated pill indicator
          AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                width: isSelected ? 24 : 0,
                height: 3,
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              )
              .animate(target: isSelected ? 1 : 0)
              .fadeIn(duration: 150.ms)
              .slideY(begin: -0.2, end: 0, duration: 150.ms),
          // Icon with optional active state icon
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                isSelected ? (item.activeIcon ?? item.icon) : item.icon,
                color: color,
                size: 24,
              ),
              if (showNotificationBadge && notificationCount > 0)
                Positioned(
                  top: -2,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(minWidth: 16),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.surface, width: 1.5),
                    ),
                    child: Text(
                      notificationCount > 9
                          ? '9+'
                          : notificationCount.toString(),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            style: AppTextStyles.label.copyWith(
              fontSize: 10,
              color: color,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
