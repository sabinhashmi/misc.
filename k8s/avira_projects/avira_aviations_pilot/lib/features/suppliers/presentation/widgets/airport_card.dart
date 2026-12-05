import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';

/// Figma-aligned airport card used in both list and map views.
///
/// Layout: 156px cover image → name + code → details row.
class AirportCard extends ConsumerWidget {
  final Airport airport;
  final VoidCallback? onTap;

  const AirportCard({super.key, required this.airport, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suppliersAsync = ref.watch(suppliersForAirportProvider(airport.code));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Cover image ─────────────────────────────────────────────
            SizedBox(
              height: 156,
              width: double.infinity,
              child: Container(
                color: AppColors.surfaceLow,
                child: const Center(
                  child: Icon(
                    Icons.flight_rounded,
                    size: 48,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ),

            // ── Info section ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Airport name (code)
                  Text(
                    '${airport.name} (${airport.iataCode})',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                      fontSize: 18,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Details: location • suppliers • price
                  suppliersAsync.when(
                    data: (suppliers) {
                      final supplierCount = suppliers.length;
                      final bestPrice = suppliers.isNotEmpty
                          ? suppliers
                                .map((s) => s.pricePerLitreGbp)
                                .reduce((a, b) => a < b ? a : b)
                          : null;

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Location
                          Expanded(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: AppColors.inkMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${airport.city}, ${airport.country}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.inkMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          _Dot(),

                          // Suppliers
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.local_gas_station_outlined,
                                size: 16,
                                color: AppColors.inkMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$supplierCount Suppliers',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),

                          if (bestPrice != null) ...[
                            _Dot(),

                            // Best Price
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.attach_money,
                                  size: 16,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '£${bestPrice.toStringAsFixed(2)}/L',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 20,
                      child: Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: AppLoadingIndicator(),
                        ),
                      ),
                    ),
                    error: (_, _) => Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${airport.city}, ${airport.country}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: AppColors.inkMuted,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
