import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../theme/app_dimensions.dart';
import 'package:avira_aviations/features/notifications/data/providers/notification_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

enum AviAppBarVariant { gradient, transparent }

/// Gradient hero app bar used across all authenticated screens.
///
/// Uses the dark-blue gradient + rounded-bottom-corners design established in
/// the Figma redesign. Automatically shows a glass back button when the route
/// can pop. Wraps itself in an [AnnotatedRegion] so status-bar icons are white
/// even when the surrounding [AppShell] requests dark icons.
///
/// Pass [showNotificationButton] = true on tab screens (Orders, Profile) to
/// render a glass notification bell with an unread badge on the right.
/// For push screens with a contextual action (e.g. "Save"), pass it via
/// [actions] — it is rendered as-is on the right side.
class AviAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const AviAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.showNotificationButton = false,
    this.variant = AviAppBarVariant.gradient,
    this.showBorder = true,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showNotificationButton;
  final AviAppBarVariant variant;
  final bool showBorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canPop = context.canPop();
    final unreadCount = showNotificationButton
        ? ref.watch(unreadNotificationsCountProvider)
        : 0;

    final isGradient = variant == AviAppBarVariant.gradient;
    final textColor = isGradient ? Colors.white : AppColors.ink;

    // Left widget
    final Widget leftWidget =
        leading ??
        (canPop
            ? _GlassIconButton(
                icon: LucideIcons.arrowLeft,
                onTap: () => context.pop(),
                iconColor: textColor,
                isLight: isGradient,
              )
            : const SizedBox(width: 40, height: 40));

    // Right widget
    final Widget rightWidget;
    if (actions != null && actions!.isNotEmpty) {
      rightWidget = Row(mainAxisSize: MainAxisSize.min, children: actions!);
    } else if (showNotificationButton) {
      rightWidget = _GlassIconButton(
        icon: LucideIcons.bell,
        badgeCount: unreadCount,
        onTap: () => context.push(NavigationConstants.notifications),
        iconColor: textColor,
        isLight: isGradient,
      );
    } else {
      rightWidget = const SizedBox(width: 40, height: 40);
    }

    if (variant == AviAppBarVariant.transparent) {
      return _TransparentAppBar(
        title: title,
        leftWidget: leftWidget,
        rightWidget: rightWidget,
        showBorder: showBorder,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.gradientStart, AppColors.gradientEnd],
          ),
          image: DecorationImage(
            image: AssetImage('assets/images/app_bar_background-566ec7.png'),
            fit: BoxFit.cover,
            opacity: 0.15,
          ),
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(AppDimensions.radiusXl),
            bottomRight: Radius.circular(AppDimensions.radiusXl),
          ),
        ),
        child: Row(
          children: [
            leftWidget,
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.heading.copyWith(
                  color: textColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            rightWidget,
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(88);
}

/// Transparent app bar with blur for detail screens
class _TransparentAppBar extends StatelessWidget {
  final String title;
  final Widget leftWidget;
  final Widget rightWidget;
  final bool showBorder;

  const _TransparentAppBar({
    required this.title,
    required this.leftWidget,
    required this.rightWidget,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.9),
            border: showBorder
                ? const Border(
                    bottom: BorderSide(color: AppColors.borderSubtle),
                  )
                : null,
          ),
          child: Row(
            children: [
              leftWidget,
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading.copyWith(color: AppColors.ink),
                ),
              ),
              rightWidget,
            ],
          ),
        ),
      ),
    );
  }
}

/// Legacy alias — screens still referencing [AppBarWidget] keep compiling.
typedef AppBarWidget = AviAppBar;

// ─── Glass Icon Button ────────────────────────────────────────────────────────

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;
  final Color? iconColor;
  final bool isLight;

  const _GlassIconButton({
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
    this.iconColor,
    this.isLight = true,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isLight
        ? Colors.white.withValues(alpha: 0.24)
        : AppColors.inkMuted.withValues(alpha: 0.1);
    final borderColor = isLight
        ? Colors.white.withValues(alpha: 0.3)
        : AppColors.inkMuted.withValues(alpha: 0.2);
    final color = iconColor ?? (isLight ? Colors.white : AppColors.ink);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 0.3),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
