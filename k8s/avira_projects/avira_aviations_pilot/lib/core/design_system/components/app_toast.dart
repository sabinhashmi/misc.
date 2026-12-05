import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

enum AppToastVariant { success, error, warning, info }

class AppToast extends StatelessWidget {
  final String message;
  final AppToastVariant variant;
  final IconData? icon;
  final Duration duration;
  final VoidCallback? onTap;
  final bool showCloseButton;

  const AppToast({
    super.key,
    required this.message,
    this.variant = AppToastVariant.info,
    this.icon,
    this.duration = const Duration(seconds: 3),
    this.onTap,
    this.showCloseButton = true,
  });

  Color get _backgroundColor {
    switch (variant) {
      case AppToastVariant.success:
        return AppColors.successTint;
      case AppToastVariant.error:
        return AppColors.errorTint;
      case AppToastVariant.warning:
        return AppColors.warningTint;
      case AppToastVariant.info:
        return AppColors.infoTint;
    }
  }

  Color get _iconColor {
    switch (variant) {
      case AppToastVariant.success:
        return AppColors.success;
      case AppToastVariant.error:
        return AppColors.error;
      case AppToastVariant.warning:
        return AppColors.warning;
      case AppToastVariant.info:
        return AppColors.info;
    }
  }

  IconData get _defaultIcon {
    switch (variant) {
      case AppToastVariant.success:
        return LucideIcons.checkCircle;
      case AppToastVariant.error:
        return LucideIcons.xCircle;
      case AppToastVariant.warning:
        return LucideIcons.alertTriangle;
      case AppToastVariant.info:
        return LucideIcons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: _backgroundColor,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(
              color: _iconColor.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon ?? _defaultIcon, color: _iconColor, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  message,
                  style: AppTextStyles.body.copyWith(color: AppColors.ink),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showCloseButton) ...[
                const SizedBox(width: AppSpacing.sm),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: const Icon(
                    LucideIcons.x,
                    color: AppColors.inkMuted,
                    size: 18,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a toast using the current BuildContext's navigator
Future<void> showAppToast(
  BuildContext context, {
  required String message,
  AppToastVariant variant = AppToastVariant.info,
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
}) async {
  final overlay = Navigator.of(context).overlay;
  if (overlay == null) return;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Positioned(
      top: MediaQuery.of(context).padding.top + AppSpacing.md,
      left: AppSpacing.md,
      right: AppSpacing.md,
      child: _ToastAnimatedWidget(
        child: AppToast(message: message, variant: variant, icon: icon),
      ),
    ),
  );

  overlay.insert(entry);
  await Future.delayed(duration);
  entry.remove();
}

class _ToastAnimatedWidget extends StatefulWidget {
  final Widget child;

  const _ToastAnimatedWidget({required this.child});

  @override
  State<_ToastAnimatedWidget> createState() => _ToastAnimatedWidgetState();
}

class _ToastAnimatedWidgetState extends State<_ToastAnimatedWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(opacity: _fadeAnimation, child: widget.child),
    );
  }
}
