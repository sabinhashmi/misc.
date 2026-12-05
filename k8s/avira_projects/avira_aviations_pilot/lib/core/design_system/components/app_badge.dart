import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum AppBadgeVariant {
  pending,
  accepted,
  inProgress,
  completed,
  rejected,
  cancelled,
  infoRequested,
}

/// Status badge for order display with full 6-colour taxonomy
class AppBadge extends StatelessWidget {
  final String label;
  final AppBadgeVariant variant;
  final bool pulse;
  final bool compact;

  const AppBadge({
    super.key,
    required this.label,
    required this.variant,
    this.pulse = false,
    this.compact = false,
  });

  /// Creates a badge from an order status string
  factory AppBadge.fromOrderStatus(String status, {bool pulse = false}) {
    return AppBadge(
      label: _formatLabel(status),
      variant: _variantFromStatus(status),
      pulse: pulse,
    );
  }

  static String _formatLabel(String status) {
    switch (status.toLowerCase()) {
      case 'in_progress':
        return 'Fueling';
      case 'info_requested':
        return 'Info Requested';
      case 'payment_pending':
        return 'Payment Pending';
      case 'payment_held':
        return 'Payment Held';
      case 'supplier_notified':
        return 'Awaiting Review';
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
        return 'Completed';
      case 'pending':
        return 'Pending';
      default:
        return status
            .split('_')
            .map(
              (w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}',
            )
            .join(' ');
    }
  }

  static AppBadgeVariant _variantFromStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'payment_pending':
      case 'payment_held':
        return AppBadgeVariant.pending;
      case 'accepted':
        return AppBadgeVariant.accepted;
      case 'in_progress':
        return AppBadgeVariant.inProgress;
      case 'completed':
        return AppBadgeVariant.completed;
      case 'rejected':
        return AppBadgeVariant.rejected;
      case 'cancelled':
        return AppBadgeVariant.cancelled;
      case 'info_requested':
      case 'supplier_notified':
        return AppBadgeVariant.infoRequested;
      default:
        return AppBadgeVariant.pending;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = _backgroundColor();
    final fg = _foregroundColor();

    final badge = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: (compact ? AppTextStyles.caption : AppTextStyles.label).copyWith(
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w500,
          color: fg,
          letterSpacing: 0,
          height: 1.4,
        ),
      ),
    );

    // Add pulse animation for pending state
    if (pulse && variant == AppBadgeVariant.pending) {
      return badge
          .animate(onPlay: (controller) => controller.repeat())
          .scale(
            begin: const Offset(1, 1),
            end: const Offset(1.05, 1.05),
            duration: 800.ms,
          )
          .then()
          .scale(
            begin: const Offset(1.05, 1.05),
            end: const Offset(1, 1),
            duration: 800.ms,
          );
    }

    return badge;
  }

  Color _backgroundColor() {
    switch (variant) {
      case AppBadgeVariant.pending:
        return AppColors.statusPendingBg;
      case AppBadgeVariant.accepted:
        return AppColors.statusAcceptedBg;
      case AppBadgeVariant.inProgress:
        return AppColors.statusInProgressBg;
      case AppBadgeVariant.completed:
        return AppColors.statusCompletedBg;
      case AppBadgeVariant.rejected:
        return AppColors.statusRejectedBg;
      case AppBadgeVariant.cancelled:
        return AppColors.statusCancelledBg;
      case AppBadgeVariant.infoRequested:
        return AppColors.statusInfoReqBg;
    }
  }

  Color _foregroundColor() {
    switch (variant) {
      case AppBadgeVariant.pending:
        return AppColors.statusPending;
      case AppBadgeVariant.accepted:
        return AppColors.statusAccepted;
      case AppBadgeVariant.inProgress:
        return AppColors.statusInProgress;
      case AppBadgeVariant.completed:
        return AppColors.statusCompleted;
      case AppBadgeVariant.rejected:
        return AppColors.statusRejected;
      case AppBadgeVariant.cancelled:
        return AppColors.statusCancelled;
      case AppBadgeVariant.infoRequested:
        return AppColors.statusInfoReq;
    }
  }
}

/// Convenience factory for common status badges
class AppStatusBadges {
  static AppBadge pending({bool pulse = false, bool compact = false}) =>
      AppBadge(
        label: 'Pending',
        variant: AppBadgeVariant.pending,
        pulse: pulse,
        compact: compact,
      );

  static AppBadge accepted({bool compact = false}) => AppBadge(
    label: 'Accepted',
    variant: AppBadgeVariant.accepted,
    compact: compact,
  );

  static AppBadge inProgress({bool compact = false}) => AppBadge(
    label: 'In Progress',
    variant: AppBadgeVariant.inProgress,
    compact: compact,
  );

  static AppBadge completed({bool compact = false}) => AppBadge(
    label: 'Completed',
    variant: AppBadgeVariant.completed,
    compact: compact,
  );

  static AppBadge rejected({bool compact = false}) => AppBadge(
    label: 'Rejected',
    variant: AppBadgeVariant.rejected,
    compact: compact,
  );

  static AppBadge cancelled({bool compact = false}) => AppBadge(
    label: 'Cancelled',
    variant: AppBadgeVariant.cancelled,
    compact: compact,
  );

  static AppBadge infoRequested({bool compact = false}) => AppBadge(
    label: 'Info Requested',
    variant: AppBadgeVariant.infoRequested,
    compact: compact,
  );
}
