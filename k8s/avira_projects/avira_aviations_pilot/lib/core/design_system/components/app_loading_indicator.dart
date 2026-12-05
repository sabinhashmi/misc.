import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/theme/app_colors.dart';
import 'package:avira_aviations/core/design_system/theme/app_spacing.dart';
import 'package:avira_aviations/core/design_system/theme/app_text_styles.dart';

/// Standardized loading indicator component.
class AppLoadingIndicator extends StatelessWidget {
  final AppLoadingSize size;
  final Color? color;
  final String? message;
  final bool fullScreen;

  const AppLoadingIndicator({
    super.key,
    this.size = AppLoadingSize.medium,
    this.color,
    this.message,
    this.fullScreen = false,
  });

  const AppLoadingIndicator.small({super.key, this.color, this.message})
    : size = AppLoadingSize.small,
      fullScreen = false;

  const AppLoadingIndicator.large({super.key, this.color, this.message})
    : size = AppLoadingSize.large,
      fullScreen = false;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.brand;
    final indicatorSize = _getSize();

    final Widget indicator = SizedBox(
      height: indicatorSize,
      width: indicatorSize,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
      ),
    );

    Widget content = indicator;

    if (message != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          indicator,
          const SizedBox(height: AppSpacing.md),
          Text(
            message!,
            style: AppTextStyles.caption.copyWith(color: AppColors.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    if (fullScreen) {
      return Container(
        color: AppColors.canvas,
        width: double.infinity,
        height: double.infinity,
        child: Center(child: content),
      );
    }

    return content;
  }

  double _getSize() {
    switch (size) {
      case AppLoadingSize.small:
        return 16;
      case AppLoadingSize.medium:
        return 20;
      case AppLoadingSize.large:
        return 32;
    }
  }
}

/// Full-screen loading overlay with optional message.
class AppLoadingOverlay extends StatelessWidget {
  final String? message;
  final bool isVisible;
  final Color? backgroundColor;

  const AppLoadingOverlay({
    super.key,
    this.message,
    this.isVisible = true,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    return Container(
      color: backgroundColor ?? Colors.black.withValues(alpha: 0.4),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: AppLoadingIndicator.large(message: message),
        ),
      ),
    );
  }
}

/// Centered loading state for content areas.
class AppLoadingContent extends StatelessWidget {
  final String? message;
  final Widget? icon;

  const AppLoadingContent({super.key, this.message = 'Loading...', this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              SizedBox(height: 48, width: 48, child: icon),
              const SizedBox(height: AppSpacing.lg),
            ],
            const AppLoadingIndicator.large(),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                message!,
                style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Skeleton loading for list items.
class AppSkeletonLoader extends StatefulWidget {
  final double? height;
  final double? width;
  final BorderRadius? borderRadius;

  const AppSkeletonLoader({
    super.key,
    this.height = 20,
    this.width,
    this.borderRadius,
  });

  const AppSkeletonLoader.card({super.key, this.width})
    : height = 120,
      borderRadius = const BorderRadius.all(Radius.circular(12));

  const AppSkeletonLoader.text({super.key, this.width})
    : height = 16,
      borderRadius = const BorderRadius.all(Radius.circular(4));

  const AppSkeletonLoader.avatar({super.key})
    : height = 40,
      width = 40,
      borderRadius = const BorderRadius.all(Radius.circular(20));

  @override
  State<AppSkeletonLoader> createState() => _AppSkeletonLoaderState();
}

class _AppSkeletonLoaderState extends State<AppSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: AppColors.border.withValues(alpha: _animation.value * 0.6),
            borderRadius: widget.borderRadius ?? BorderRadius.circular(4),
          ),
        );
      },
    );
  }
}

/// List of skeleton loaders for content loading states.
class AppSkeletonList extends StatelessWidget {
  final int itemCount;
  final Widget Function(int index) itemBuilder;

  const AppSkeletonList({
    super.key,
    this.itemCount = 5,
    required this.itemBuilder,
  });

  const AppSkeletonList.cards({super.key, this.itemCount = 3})
    : itemBuilder = _buildCardSkeleton;

  const AppSkeletonList.listItems({super.key, this.itemCount = 5})
    : itemBuilder = _buildListItemSkeleton;

  static Widget _buildCardSkeleton(int index) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: AppSkeletonLoader.card(),
    );
  }

  static Widget _buildListItemSkeleton(int index) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          AppSkeletonLoader.avatar(),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSkeletonLoader.text(width: 200),
                SizedBox(height: AppSpacing.xs),
                AppSkeletonLoader.text(width: 150),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      itemBuilder: (context, index) => itemBuilder(index),
    );
  }
}

enum AppLoadingSize { small, medium, large }
