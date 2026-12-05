import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/theme/app_colors.dart';
import 'package:avira_aviations/core/design_system/theme/app_spacing.dart';
import 'package:avira_aviations/core/design_system/theme/app_text_styles.dart';

/// Standardized list tile with Avira earthy design tokens.
class AppListTile extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final bool dense;
  final EdgeInsets? contentPadding;
  final bool isDestructive;
  final bool showChevron;
  final bool showDivider;

  const AppListTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.dense = false,
    this.contentPadding,
    this.isDestructive = false,
    this.showChevron = true,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final Widget? effectiveTrailing =
        trailing ??
        (showChevron && onTap != null
            ? const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.inkSubtle,
              )
            : null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: enabled ? onTap : null,
          splashColor: AppColors.surfaceDim,
          highlightColor: AppColors.surfaceDim.withValues(alpha: 0.5),
          child: Padding(
            padding:
                contentPadding ??
                const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (leading != null) ...[
                    SizedBox(width: 40, child: Center(child: leading)),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.body.copyWith(
                            color: isDestructive
                                ? AppColors.error
                                : (enabled
                                      ? AppColors.ink
                                      : AppColors.inkMuted),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (effectiveTrailing != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    effectiveTrailing,
                  ],
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            indent: leading != null
                ? AppSpacing.md + 40 + AppSpacing.sm
                : AppSpacing.md,
            endIndent: AppSpacing.md,
            color: AppColors.border,
          ),
      ],
    );
  }
}

/// Settings list tile — convenience wrapper used in profile/settings screens.
class AppSettingsListTile extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final bool showDivider;
  final bool isDestructive;

  const AppSettingsListTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.showDivider = true,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      leading: leading != null
          ? SizedBox(height: 24, width: 24, child: leading)
          : null,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
      enabled: enabled,
      showDivider: showDivider,
      isDestructive: isDestructive,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
    );
  }
}
