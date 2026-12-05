import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class OrderTrackingScreen extends ConsumerWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersStream = ref.watch(ordersStreamProvider);

    return ordersStream.when(
      data: (orders) {
        final matches = orders.where((o) => o.id == orderId).toList();
        if (matches.isEmpty) {
          return const Scaffold(
            appBar: AviAppBar(title: 'Track Order'),
            body: Center(child: Text('Order not found')),
          );
        }
        return _TrackingContent(order: matches.first);
      },
      loading: () => const Scaffold(
        appBar: AviAppBar(title: 'Track Order'),
        body: Center(child: AppLoadingIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: const AviAppBar(title: 'Track Order'),
        body: Center(child: Text('Error: $err')),
      ),
    );
  }
}

class _TrackingContent extends StatelessWidget {
  final RecentOrder order;

  const _TrackingContent({required this.order});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            // ── Map background ─────────────────────────────────────────
            const Positioned.fill(child: _TrackingMap()),

            // ── Bottom status card ─────────────────────────────────────
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              bottom: MediaQuery.of(context).padding.bottom + AppSpacing.md,
              child: _StatusCard(order: order),
            ),

            // ── Overlay header ─────────────────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _TrackingHeader(referenceCode: order.referenceCode),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackingHeader extends StatelessWidget {
  final String referenceCode;

  const _TrackingHeader({required this.referenceCode});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(
        top: topPadding + AppSpacing.md,
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandGradientStart, AppColors.brandGradientEnd],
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
          AppGlassButton(
            icon: LucideIcons.arrowLeft,
            onTap: () => context.pop(),
            semanticsLabel: 'Back',
          ),
          Expanded(
            child: Column(
              children: [
                const Text(
                  'Track Order',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  referenceCode,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 48), // Spacer to balance back button
        ],
      ),
    );
  }
}

class _TrackingMap extends StatelessWidget {
  const _TrackingMap();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/map_view_background.png',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: AppColors.canvas,
        child: const Center(
          child: Icon(LucideIcons.map, size: 80, color: AppColors.border),
        ),
      ),
    );
    // Note: In a real app, this would be a GoogleMap widget with markers
    // for the airport and the fuel truck moving in real-time.
  }
}

class _StatusCard extends StatelessWidget {
  final RecentOrder order;

  const _StatusCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final status = order.status;
    final isCompleted = status == 'completed';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.successTint
                      : AppColors.brandTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isCompleted ? LucideIcons.checkCircle : LucideIcons.truck,
                  color: isCompleted ? AppColors.success : AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _statusTitle(status),
                      style: AppTextStyles.h3.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _statusSubtitle(status),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.inkMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _InfoTile(
                label: 'Supplier',
                value: order.supplierName,
                icon: LucideIcons.building,
              ),
              _InfoTile(
                label: 'Estimated Time',
                value: isCompleted ? 'Completed' : '15-20 mins',
                icon: LucideIcons.clock,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            text: 'View Order Details',
            onPressed: () => context.push(
              NavigationConstants.orderDetail,
              extra: {'orderId': order.id},
            ),
            isFullWidth: true,
          ),
        ],
      ),
    );
  }

  String _statusTitle(String status) {
    return switch (status) {
      'pending' => 'Request Sent',
      'accepted' => 'Order Accepted',
      'in_progress' => 'Fueling in progress',
      'completed' => 'Fueling complete',
      'rejected' => 'Order Rejected',
      'cancelled' => 'Order Cancelled',
      _ => 'Processing Request',
    };
  }

  String _statusSubtitle(String status) {
    return switch (status) {
      'in_progress' => 'The fuel truck is currently fueling your aircraft.',
      'accepted' => 'Supplier has accepted and is preparing for delivery.',
      'completed' => 'Your aircraft has been successfully fueled.',
      'pending' => 'Waiting for supplier to accept your request.',
      'rejected' => 'Supplier was unable to fulfill your request.',
      _ => 'Live status updates for your fuel order.',
    };
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.inkSubtle),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(color: AppColors.inkSubtle),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}
