import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SupplierListItem extends ConsumerWidget {
  final Supplier supplier;
  final VoidCallback onViewSupplier;
  final VoidCallback onRequest;

  const SupplierListItem({
    super.key,
    required this.supplier,
    required this.onViewSupplier,
    required this.onRequest,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final priceText = supplier.pricing.isNotEmpty
        ? supplier.pricing.entries.first.value
        : 'Price on request';

    return GestureDetector(
      onTap: onViewSupplier,
      child: AppCard.elevated(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SupplierThumbnail(
                    imagePath: supplier.imageUrl ?? '',
                    fallbackText: _buildInitials(),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          supplier.name,
                          style: AppTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          runSpacing: AppSpacing.xs,
                          spacing: AppSpacing.sm,
                          children: [
                            _InfoChip(
                              icon: Icons.attach_money,
                              label: priceText,
                              iconColor: AppColors.inkSubtle,
                            ),
                            _InfoChip(
                              icon: Icons.star_rounded,
                              label:
                                  '${supplier.rating.toStringAsFixed(1)} (${supplier.reviewCount})',
                              iconColor: AppColors.warning,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 14,
                              color: AppColors.inkSubtle,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                '\$${supplier.fees.toStringAsFixed(0)} callout · taxes extra',
                                style: AppTextStyles.bodySm.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Est. Total',
                        style: AppTextStyles.bodySm.copyWith(
                          color: AppColors.inkSubtle,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '\$${supplier.estimatedTotal.toStringAsFixed(0)}',
                        style: AppTextStyles.h4.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.md),
                  AppButton.primary(
                    text: 'Request Fuel',
                    onPressed: onRequest,
                    size: AppButtonSize.medium,
                    icon: const Icon(
                      Icons.local_gas_station_rounded,
                      color: Colors.white,
                      size: 16,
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

  String _buildInitials() {
    final names = supplier.name.trim().split(RegExp(r'\s+')).take(2).toList();
    if (names.isEmpty) return 'AA';
    return names
        .map((part) => part.isNotEmpty ? part[0] : '')
        .join()
        .toUpperCase();
  }
}

class _SupplierThumbnail extends StatelessWidget {
  const _SupplierThumbnail({
    required this.imagePath,
    required this.fallbackText,
  });

  final String imagePath;
  final String fallbackText;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: Container(
        width: 80,
        height: 80,
        color: AppColors.surfaceDim,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imagePath.isNotEmpty)
              imagePath.startsWith('http')
                  ? Image.network(
                      imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, _) => _buildFallback(),
                    )
                  : Image.asset(
                      imagePath.startsWith('assets/')
                          ? imagePath
                          : 'assets/$imagePath',
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, _) => _buildFallback(),
                    )
            else
              _buildFallback(),
          ],
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Container(
      color: AppColors.brand,
      child: Center(
        child: Text(
          fallbackText,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label, this.iconColor});

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: iconColor ?? AppColors.inkSubtle),
        const SizedBox(width: 4),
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
