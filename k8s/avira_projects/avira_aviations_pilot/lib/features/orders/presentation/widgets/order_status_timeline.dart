import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

// Token aliases used in this file.
const Color _kHeading = AppColors.ink;
const Color _kFeatured = AppColors.warning; // calendar icon accent
const Color _kDashedLine = AppColors.borderStrong;

enum _StepState { completed, active, pending, rejected }

/// Vertical status timeline used in both [OrderTrackingScreen] and
/// [OrderDetailScreen] to keep the two views consistent.
class OrderStatusTimeline extends StatelessWidget {
  final RecentOrder order;

  const OrderStatusTimeline({super.key, required this.order});

  // ── Step state resolution ─────────────────────────────────────────────────

  _StepState _state(int i) {
    final s = order.status;
    // 4-step skeleton: Payment → Supplier Review → In Progress → Completed.
    // The badge in the order summary card carries the precise current
    // status (info_requested, payment_pending, etc.) — this widget only
    // surfaces the major phase transitions.
    switch (s) {
      case 'completed':
        return _StepState.completed;
      case 'rejected':
        if (i == 0) return _StepState.completed;
        if (i == 1) return _StepState.rejected;
        return _StepState.pending;
      case 'cancelled':
        if (i == 0) return _StepState.rejected;
        return _StepState.pending;
      case 'in_progress':
        if (i <= 1) return _StepState.completed;
        if (i == 2) return _StepState.active;
        return _StepState.pending;
      case 'accepted':
        if (i <= 1) return _StepState.completed;
        if (i == 2) return _StepState.active;
        return _StepState.pending;
      case 'info_requested':
      case 'supplier_notified':
        if (i == 0) return _StepState.completed;
        if (i == 1) return _StepState.active;
        return _StepState.pending;
      case 'pending':
      case 'payment_pending':
      case 'payment_held':
      default:
        if (i == 0) return _StepState.active;
        return _StepState.pending;
    }
  }

  // ── Step content ──────────────────────────────────────────────────────────

  static const List<String> _titles = [
    'Payment',
    'Supplier Review',
    'In Progress',
    'Completed',
  ];

  String _description(int i) {
    final s = order.status;
    switch (i) {
      case 0:
        if (s == 'pending') return 'Awaiting payment to start escrow.';
        if (s == 'payment_pending') return 'Payment in progress with TrustAp.';
        if (s == 'cancelled') return 'Order was cancelled before payment.';
        return 'Funds held in escrow by TrustAp.';
      case 1:
        if (s == 'rejected') return 'Request was declined by supplier.';
        if (s == 'cancelled') return 'Cancelled before supplier review.';
        if (s == 'info_requested') {
          return 'Supplier needs more info — see panel above.';
        }
        if (s == 'supplier_notified') {
          return 'Sent to ${order.supplierName} for review.';
        }
        return 'Supplier accepted your request.';
      case 2:
        if (order.terminal != null && order.terminal!.isNotEmpty) {
          return 'Fuel truck en route to ${order.terminal}.';
        }
        return 'Fuel service is underway.';
      case 3:
        return 'Fueling completed successfully. Invoice ready.';
      default:
        return '';
    }
  }

  String? _timestamp(int i) {
    switch (i) {
      case 0:
        return _fmt(order.requestedDate, order.requestedTime);
      case 2:
        return order.supplierConfirmedAt != null
            ? _fmt(order.supplierConfirmedAt!)
            : null;
      case 3:
        return order.pilotConfirmedAt != null
            ? _fmt(order.pilotConfirmedAt!)
            : null;
      default:
        return null;
    }
  }

  static String _fmt(DateTime d, [String? time]) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final base = '${months[d.month - 1]} ${d.day}, ${d.year}';
    return time != null ? '$base – $time' : base;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (int i = 0; i < 4; i++) {
      items.add(
        _StepRow(
          state: _state(i),
          title: _titles[i],
          description: _description(i),
          timestamp: _timestamp(i),
        ),
      );
      if (i < 3) items.add(const _StepConnector());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items,
    );
  }
}

// ─── Step Row ─────────────────────────────────────────────────────────────────

class _StepRow extends StatelessWidget {
  final _StepState state;
  final String title;
  final String description;
  final String? timestamp;

  const _StepRow({
    required this.state,
    required this.title,
    required this.description,
    this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = state == _StepState.active;
    final isDone = state == _StepState.completed;
    final isRejected = state == _StepState.rejected;
    final titleColor = (isDone || isActive || isRejected)
        ? _kHeading
        : AppColors.inkMuted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _StepDot(state: state),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 18,
                  color: titleColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
              ),
              if (timestamp != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.calendar,
                      size: 16,
                      color: _kFeatured,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timestamp!,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Step Dot ─────────────────────────────────────────────────────────────────

class _StepDot extends StatelessWidget {
  final _StepState state;

  const _StepDot({required this.state});

  Color get _borderColor {
    switch (state) {
      case _StepState.completed:
        return AppColors.success;
      case _StepState.active:
        return AppColors.warning;
      case _StepState.rejected:
        return AppColors.error;
      case _StepState.pending:
        return AppColors.inkMuted.withValues(alpha: 0.54);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: _borderColor, width: 1.6),
      ),
      child: Center(child: _content()),
    );
  }

  Widget _content() {
    switch (state) {
      case _StepState.completed:
        return const Icon(
          LucideIcons.checkCircle,
          size: 20,
          color: AppColors.success,
        );
      case _StepState.active:
        return Container(
          width: 14,
          height: 14,
          decoration: const BoxDecoration(
            color: AppColors.warning,
            shape: BoxShape.circle,
          ),
        );
      case _StepState.rejected:
        return const Icon(LucideIcons.x, size: 18, color: AppColors.error);
      case _StepState.pending:
        return Icon(
          LucideIcons.checkCircle,
          size: 20,
          color: AppColors.inkMuted.withValues(alpha: 0.54),
        );
    }
  }
}

// ─── Step Connector ───────────────────────────────────────────────────────────

class _StepConnector extends StatelessWidget {
  const _StepConnector();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 32,
          child: Center(
            child: SizedBox(
              width: 2,
              height: 48,
              child: CustomPaint(painter: _DashedLinePainter()),
            ),
          ),
        ),
        const Expanded(child: SizedBox()),
      ],
    );
  }
}

// ─── Dashed Line Painter ──────────────────────────────────────────────────────

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const dashHeight = 5.0;
    const dashSpace = 4.0;
    final paint = Paint()
      ..color = _kDashedLine
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(Offset(1, y), Offset(1, y + dashHeight), paint);
      y += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => false;
}
