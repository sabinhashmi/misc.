import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

enum AppStatTrend { up, down, neutral }

class AppStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final AppStatTrend trend;
  final IconData? icon;
  final bool useGradient;
  final VoidCallback? onTap;

  const AppStatCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.trend = AppStatTrend.neutral,
    this.icon,
    this.useGradient = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: 160,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: useGradient
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: useGradient ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: useGradient ? null : Border.all(color: AppColors.border),
        boxShadow: useGradient
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: useGradient
                      ? AppColors.white.withValues(alpha: 0.8)
                      : AppColors.inkMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.label.copyWith(
                    color: useGradient
                        ? AppColors.white.withValues(alpha: 0.8)
                        : AppColors.inkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style:
                (useGradient ? AppTextStyles.displayXl : AppTextStyles.heading)
                    .copyWith(
                      color: useGradient ? AppColors.white : AppColors.ink,
                    ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                _buildTrendIcon(),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    subtitle!,
                    style: AppTextStyles.caption.copyWith(
                      color: useGradient
                          ? AppColors.white.withValues(alpha: 0.7)
                          : AppColors.inkSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: content,
      );
    }

    return content;
  }

  Widget _buildTrendIcon() {
    if (trend == AppStatTrend.neutral) {
      return const SizedBox.shrink();
    }

    final isUp = trend == AppStatTrend.up;
    final color = isUp ? AppColors.success : AppColors.error;

    return Icon(
      isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
      size: 14,
      color: useGradient ? AppColors.white : color,
    );
  }
}
