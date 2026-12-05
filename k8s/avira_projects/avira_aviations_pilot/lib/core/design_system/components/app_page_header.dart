import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// Standardized page header component for consistent app bar styling.
class AppPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.centerTitle = false,
    this.backgroundColor,
    this.elevation = 0,
    this.showBottomDivider = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool centerTitle;
  final Color? backgroundColor;
  final double elevation;
  final bool showBottomDivider;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppBar(
          backgroundColor: backgroundColor ?? AppColors.canvas,
          elevation: elevation,
          centerTitle: centerTitle,
          leading:
              leading ??
              (Navigator.canPop(context)
                  ? AppBackButton(onPressed: () => Navigator.maybePop(context))
                  : null),
          title: subtitle != null
              ? Column(
                  crossAxisAlignment: centerTitle
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.subheading,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.inkMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                )
              : Text(
                  title,
                  style: AppTextStyles.subheading,
                  overflow: TextOverflow.ellipsis,
                ),
          actions: actions,
        ),
        if (showBottomDivider)
          const Divider(height: 1, thickness: 1, color: AppColors.border),
      ],
    );
  }
}

/// Back button with consistent styling.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: AppIconSize.md),
      onPressed: onPressed,
      color: AppColors.ink,
      tooltip: 'Back',
    );
  }
}

/// Action button for app bar.
class AppHeaderAction extends StatelessWidget {
  const AppHeaderAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: AppIconSize.md),
      onPressed: onPressed,
      color: AppColors.ink,
      tooltip: tooltip,
    );
  }
}
