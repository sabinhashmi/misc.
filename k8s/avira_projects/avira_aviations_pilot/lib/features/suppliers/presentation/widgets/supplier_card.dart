import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/features/suppliers/data/models/airport.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

// Token aliases used in this file.
const Color _heading = AppColors.ink;
const Color _grey = AppColors.inkMuted;
const Color _stroke = AppColors.border;

class SupplierCard extends StatelessWidget {
  final Supplier supplier;
  final Airport? airport;
  final VoidCallback? onTap;

  const SupplierCard({
    super.key,
    required this.supplier,
    this.airport,
    this.onTap,
  });

  Color _parseHex(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return AppColors.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final brandColor = _parseHex(supplier.brandColorPrimary);
    final estTotal =
        supplier.pricePerLitreGbp * supplier.minimumOrderLitres + supplier.fees;

    return GestureDetector(
      onTap:
          onTap ??
          () => context.push(
            NavigationConstants.supplierProfile,
            extra: {'supplier': supplier, 'airport': airport},
          ),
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
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top: logo tile + info
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: 'supplier-logo-${supplier.id}',
                    child: SupplierLogoTile(
                      supplier: supplier,
                      brandColor: brandColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          supplier.companyName,
                          style: AppTextStyles.h3.copyWith(
                            color: _heading,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Fuel type pill badges
                        if (supplier.fuelTypesAvailable.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: supplier.fuelTypesAvailable
                                .map(
                                  (fuel) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.brandTint,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      fuel,
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        const SizedBox(height: 8),
                        // Price + rating
                        Row(
                          children: [
                            const Icon(
                              Icons.monetization_on_outlined,
                              size: 16,
                              color: _grey,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '£${supplier.pricePerLitreGbp.toStringAsFixed(2)}/L',
                                style: AppTextStyles.caption.copyWith(
                                  color: _heading,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: _grey,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '(${supplier.rating.toStringAsFixed(1)}) ${supplier.reviewCount} reviews',
                                style: AppTextStyles.caption.copyWith(
                                  color: _grey,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Fees
                        RichText(
                          text: TextSpan(
                            style: AppTextStyles.caption,
                            children: [
                              const TextSpan(
                                text: 'Fees: ',
                                style: TextStyle(
                                  color: _heading,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '£${supplier.fees.toStringAsFixed(0)} callout',
                                style: const TextStyle(color: _grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1, color: _stroke),
              const SizedBox(height: AppSpacing.md),
              // Footer: Est. Total + Request button
              Row(
                children: [
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: AppTextStyles.body,
                        children: [
                          const TextSpan(
                            text: 'Est. Total: ',
                            style: TextStyle(
                              color: _heading,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextSpan(
                            text: '£${estTotal.toStringAsFixed(0)}',
                            style: const TextStyle(color: _grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SupplierRequestButton(
                    onTap:
                        onTap ??
                        () => context.push(
                          NavigationConstants.requestFuel,
                          extra: {'supplier': supplier, 'airport': airport},
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SupplierLogoTile extends StatelessWidget {
  final Supplier supplier;
  final Color brandColor;

  const SupplierLogoTile({
    super.key,
    required this.supplier,
    required this.brandColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 120,
        height: 120,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background: brand color
            Container(color: brandColor),
            // Logo image if available
            if (supplier.logoUrl != null)
              Image.network(
                supplier.logoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox(),
              ),
            // Brand color overlay
            Container(color: brandColor.withValues(alpha: 0.75)),
            // Company name centered
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  supplier.companyName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SupplierRequestButton extends StatelessWidget {
  final VoidCallback onTap;

  const SupplierRequestButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.coral,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Request',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Transform.rotate(
              angle: -0.7854, // -45°
              child: const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
