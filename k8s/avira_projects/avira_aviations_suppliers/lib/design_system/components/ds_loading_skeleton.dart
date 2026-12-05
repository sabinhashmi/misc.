import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A single shimmer block used as a loading placeholder.
///
/// Usage:
/// ```dart
/// DSLoadingSkeleton(width: 120, height: 16)
/// ```
class DSLoadingSkeleton extends StatelessWidget {
  const DSLoadingSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.radius,
  });

  final double width;
  final double height;

  /// Defaults to [AppRadius.tag].
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceElevated,
      highlightColor: AppColors.border,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(radius ?? AppRadius.tag),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Row skeleton — for table / list rows
// -----------------------------------------------------------------------------
/// A shimmer placeholder for a single table or list row.
class DSSkeletonRow extends StatelessWidget {
  const DSSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceElevated,
      highlightColor: AppColors.border,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            // Avatar/icon placeholder
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Title + subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 13,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Container(
                    height: 11,
                    width: 140,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Badge placeholder
            Container(
              width: 72,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Card skeleton — for card-grid loading states
// -----------------------------------------------------------------------------
/// A shimmer placeholder shaped like a [DSCard].
class DSSkeletonCard extends StatelessWidget {
  const DSSkeletonCard({super.key, this.height = 148});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceElevated,
      highlightColor: AppColors.border,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon bubble
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Value line
            Container(
              height: 22,
              width: 80,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            // Label line
            Container(
              height: 12,
              width: 120,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
