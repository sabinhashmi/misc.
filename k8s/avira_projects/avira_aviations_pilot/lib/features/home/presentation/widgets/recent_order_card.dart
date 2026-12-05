import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class RecentOrderCard extends StatelessWidget {
  final RecentOrder order;

  const RecentOrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return AppCard.elevated(
      padding: EdgeInsets.zero,
      onTap: () {
        context.push(
          NavigationConstants.trackOrder,
          extra: {'orderId': order.id},
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Airport code badge
                Hero(
                  tag: 'order-badge-${order.id}',
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        order.airportIata,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontSize: 13,
                          letterSpacing: 0.5,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              order.referenceCode,
                              style: AppTextStyles.bodyMd.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                                fontFamily: 'monospace',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _StatusBadge(
                            status: order.statusLabel,
                            color: order.statusColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        order.supplierName,
                        style: AppTextStyles.bodySm.copyWith(
                          color: AppColors.inkMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // Divider
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.md),

            // Details row
            Row(
              children: [
                _InfoChip(
                  icon: LucideIcons.fuel,
                  label: '${order.quantity}L ${order.fuelType}',
                ),
                const Spacer(),
                _InfoChip(icon: LucideIcons.calendar, label: order.requestDate),
                const SizedBox(width: AppSpacing.md),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.inkSubtle,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.coral),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.bodySm.copyWith(
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final Color color;

  const _StatusBadge({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTextStyles.label.copyWith(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
