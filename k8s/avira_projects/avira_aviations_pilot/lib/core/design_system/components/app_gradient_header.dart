import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/notifications/data/providers/notification_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

/// Shared gradient header: back button + title + optional notification bell.
///
/// Reads [unreadNotificationsCountProvider] internally so the badge stays live
/// without extra wiring at each call site.
class AppGradientHeader extends ConsumerWidget {
  final String title;
  final VoidCallback? onBack;
  final bool showNotification;

  const AppGradientHeader({
    super.key,
    required this.title,
    this.onBack,
    this.showNotification = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topPadding = MediaQuery.of(context).padding.top;
    final unreadCount = showNotification
        ? ref.watch(unreadNotificationsCountProvider)
        : 0;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + AppSpacing.md,
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandGradientStart, AppColors.brandGradientEnd],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppDimensions.radiusXl),
          bottomRight: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      child: Row(
        children: [
          AppGlassButton(
            icon: LucideIcons.arrowLeft,
            onTap: onBack ?? (context.canPop() ? () => context.pop() : null),
            semanticsLabel: 'Back',
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.h2.copyWith(color: Colors.white),
            ),
          ),
          if (showNotification)
            AppGlassButton(
              icon: LucideIcons.bell,
              onTap: () => context.push(NavigationConstants.notifications),
              badgeCount: unreadCount,
              semanticsLabel: 'Notifications',
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }
}
