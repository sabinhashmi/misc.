import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/models/supplier.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Feature-specific widget for displaying a supplier in the favorites list
/// Uses core design system components (AppColors, AppSpacing, AppTextStyles)
class FavoriteSupplierTile extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback onToggleFavorite;

  const FavoriteSupplierTile({
    super.key,
    required this.supplier,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push(NavigationConstants.supplierProfile, extra: supplier);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(AppSpacing.sm),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Toggle Favorite Button
            IconButton(
              icon: const Icon(Icons.favorite, color: AppColors.brand),
              onPressed: onToggleFavorite,
            ),
            const SizedBox(width: AppSpacing.md),
            // Supplier Image
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.sm),
              child:
                  (supplier.imageUrl != null &&
                      supplier.imageUrl!.startsWith('http'))
                  ? Image.network(
                      supplier.imageUrl!,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildPlaceholder(),
                    )
                  : Image.asset(
                      supplier.imageUrl != null &&
                              supplier.imageUrl!.startsWith('assets/')
                          ? supplier.imageUrl!
                          : 'assets/${supplier.imageUrl}',
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildPlaceholder(),
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            // Supplier Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    supplier.name,
                    style: AppTextStyles.h4.copyWith(color: AppColors.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.sm / 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: AppColors.warning,
                        size: 16,
                      ),
                      const SizedBox(width: AppSpacing.sm / 2),
                      Text(
                        '${supplier.rating} (${supplier.kycStatus})',
                        style: AppTextStyles.bodyMd.copyWith(
                          color: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Arrow to detail page
            const Icon(
              Icons.arrow_forward_ios,
              color: AppColors.brand,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 60,
      height: 60,
      color: AppColors.brand.withValues(alpha: 0.1),
      child: const Icon(Icons.business, color: AppColors.brand, size: 30),
    );
  }
}
