import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Visual variant of [DSAlertBanner].
enum AlertVariant { info, warning, error }

/// A dismissible top alert banner with slide-down entrance animation.
///
/// Usage:
/// ```dart
/// DSAlertBanner(
///   message: 'Payment failed for order AVR-20240301-A1B2.',
///   variant: AlertVariant.error,
///   actionLabel: 'Retry',
///   onAction: _retry,
///   onDismiss: () => setState(() => _showBanner = false),
/// )
/// ```
class DSAlertBanner extends StatelessWidget {
  const DSAlertBanner({
    super.key,
    required this.message,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
    this.variant = AlertVariant.info,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismiss;
  final AlertVariant variant;

  Color get _accentColor {
    return switch (variant) {
      AlertVariant.info => AppColors.accent,
      AlertVariant.warning => AppColors.statusWarning,
      AlertVariant.error => AppColors.statusCancelled,
    };
  }

  Color get _bgColor {
    return switch (variant) {
      AlertVariant.info => AppColors.accentSubtle,
      AlertVariant.warning => AppColors.statusWarningBg,
      AlertVariant.error => AppColors.statusCancelledBg,
    };
  }

  IconData get _icon {
    return switch (variant) {
      AlertVariant.info => Icons.info_outline_rounded,
      AlertVariant.warning => Icons.warning_amber_rounded,
      AlertVariant.error => Icons.error_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
          decoration: BoxDecoration(
            color: _bgColor,
            border: Border(
              left: BorderSide(color: _accentColor, width: 3),
              bottom: BorderSide(
                color: _accentColor.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              // ----- Icon -----
              Icon(_icon, size: 18, color: _accentColor),
              const SizedBox(width: AppSpacing.sm),

              // ----- Message -----
              Expanded(
                child: Text(
                  message,
                  style: AppTypography.body.copyWith(color: AppColors.ink),
                ),
              ),

              // ----- Action button -----
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(width: AppSpacing.sm),
                GestureDetector(
                  onTap: onAction,
                  child: Text(
                    actionLabel!,
                    style: AppTypography.body.copyWith(
                      color: _accentColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              // ----- Dismiss -----
              const SizedBox(width: AppSpacing.sm),
              GestureDetector(
                onTap: onDismiss,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.inkSubtle,
                ),
              ),
            ],
          ),
        )
        .animate()
        .slideY(begin: -1, end: 0, duration: 280.ms, curve: Curves.easeOutCubic)
        .fadeIn(duration: 200.ms);
  }
}
