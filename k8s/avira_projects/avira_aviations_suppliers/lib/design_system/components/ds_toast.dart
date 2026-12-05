import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Toast variant types.
enum ToastVariant { success, error, warning, info }

/// A dismissible overlay toast with auto-dismiss.
/// Slides in from bottom and auto-dismisses after 3 seconds.
///
/// Usage:
/// ```dart
/// DSToast.show(
///   context: context,
///   message: 'Order accepted successfully',
///   variant: ToastVariant.success,
/// );
/// ```
class DSToast extends StatelessWidget {
  const DSToast({
    super.key,
    required this.message,
    required this.variant,
    this.onDismiss,
    this.duration = const Duration(seconds: 3),
  });

  final String message;
  final ToastVariant variant;
  final VoidCallback? onDismiss;
  final Duration duration;

  /// Shows a toast at the bottom of the screen.
  static void show({
    required BuildContext context,
    required String message,
    ToastVariant variant = ToastVariant.info,
    VoidCallback? onDismiss,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => _ToastOverlay(
        message: message,
        variant: variant,
        duration: duration,
        onDismiss: () {
          entry.remove();
          onDismiss?.call();
        },
      ),
    );

    overlay.insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color, bgColor) = _variantData(variant);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.tag),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              message,
              style: AppTypography.body.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color, Color) _variantData(ToastVariant variant) {
    return switch (variant) {
      ToastVariant.success => (
        LucideIcons.checkCircle,
        AppColors.statusCompleted,
        AppColors.statusCompletedBg,
      ),
      ToastVariant.error => (
        LucideIcons.xCircle,
        AppColors.statusCancelled,
        AppColors.statusCancelledBg,
      ),
      ToastVariant.warning => (
        LucideIcons.alertTriangle,
        AppColors.statusWarning,
        AppColors.statusWarningBg,
      ),
      ToastVariant.info => (
        LucideIcons.info,
        AppColors.accent,
        AppColors.accentSubtle,
      ),
    };
  }
}

/// Internal widget for toast overlay positioning.
class _ToastOverlay extends StatefulWidget {
  const _ToastOverlay({
    required this.message,
    required this.variant,
    required this.duration,
    required this.onDismiss,
  });

  final String message;
  final ToastVariant variant;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<_ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<_ToastOverlay> {
  @override
  void initState() {
    super.initState();
    Future.delayed(widget.duration, () {
      if (mounted) {
        widget.onDismiss();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: AppSpacing.md,
      right: AppSpacing.md,
      bottom: MediaQuery.of(context).padding.bottom + AppSpacing.xl,
      child:
          DSToast(
                message: widget.message,
                variant: widget.variant,
                onDismiss: widget.onDismiss,
              )
              .animate()
              .fadeIn(duration: 200.ms)
              .slideY(
                begin: 0.3,
                end: 0,
                duration: 250.ms,
                curve: Curves.easeOut,
              ),
    );
  }
}

/// Show a success toast.
void showSuccessToast(BuildContext context, String message) {
  DSToast.show(
    context: context,
    message: message,
    variant: ToastVariant.success,
  );
}

/// Show an error toast.
void showErrorToast(BuildContext context, String message) {
  DSToast.show(context: context, message: message, variant: ToastVariant.error);
}

/// Show a warning toast.
void showWarningToast(BuildContext context, String message) {
  DSToast.show(
    context: context,
    message: message,
    variant: ToastVariant.warning,
  );
}

/// Show an info toast.
void showInfoToast(BuildContext context, String message) {
  DSToast.show(context: context, message: message, variant: ToastVariant.info);
}
