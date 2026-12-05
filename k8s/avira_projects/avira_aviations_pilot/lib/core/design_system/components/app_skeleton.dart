import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

// -----------------------------------------------------------------------
// Base Skeleton Components
// -----------------------------------------------------------------------

/// A single shimmer block used as a loading placeholder.
///
/// Usage:
/// ```dart
/// AppSkeleton.rectangle(width: 120, height: 16)
/// ```
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  final double width;
  final double height;

  /// Defaults to [AppRadius.tag].
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceLow,
      highlightColor: AppColors.canvas,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius ?? AppRadius.tag),
        ),
      ),
    );
  }

  /// Create a circular skeleton (e.g. for avatars).
  factory AppSkeleton.circle({required double diameter}) {
    return AppSkeleton(
      width: diameter,
      height: diameter,
      borderRadius: diameter / 2,
    );
  }
}

// ---------------------------------------------------------------------------
// Skeleton Row — for table / list rows
// ---------------------------------------------------------------------------

/// A shimmer placeholder for a single table or list row.
///
/// Usage:
/// ```dart
/// AppSkeletonRow()
/// ```
class AppSkeletonRow extends StatelessWidget {
  const AppSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceLow,
      highlightColor: AppColors.canvas,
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

// ---------------------------------------------------------------------------
// Skeleton Card — for card-grid loading states
// ---------------------------------------------------------------------------

/// A shimmer placeholder shaped like an [AppCard].
class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({super.key, this.height = 148});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceLow,
      highlightColor: AppColors.canvas,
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

// ---------------------------------------------------------------------------
// Skeleton Chart — for chart loading states
// ---------------------------------------------------------------------------

/// A shimmer placeholder for analytics charts.
class AppSkeletonChart extends StatelessWidget {
  const AppSkeletonChart({super.key, this.height = 200});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceLow,
      highlightColor: AppColors.canvas,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          children: [
            // Title
            Container(
              height: 16,
              width: 100,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // Chart area (multiple bars)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  7,
                  (index) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                      ),
                      child: Container(
                        height: 20.0 + (index * 12.0) % 60,
                        decoration: const BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppRadius.tag),
                          ),
                        ),
                      ),
                    ),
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

// ---------------------------------------------------------------------------
// Specific Skeleton Variants — for different contexts
// ---------------------------------------------------------------------------

/// Refactored Order Card Skeleton using base components.
class OrderCardSkeleton extends StatelessWidget {
  const OrderCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppSkeleton(width: 120, height: 12),
                AppSkeleton(width: 80, height: 22),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            AppSkeleton(width: 140, height: 16),
            SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                AppSkeleton(width: 50, height: 22),
                SizedBox(width: AppSpacing.xs),
                AppSkeleton(width: 60, height: 22),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    AppSkeleton(width: 70, height: 10),
                    SizedBox(width: AppSpacing.xs),
                    AppSkeleton(width: 40, height: 10),
                  ],
                ),
                AppSkeleton(width: 80, height: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Refactored Airport Row Skeleton using base components.
class AirportRowSkeleton extends StatelessWidget {
  const AirportRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          AppSkeleton(width: 44, height: 44, borderRadius: 8),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSkeleton(width: 150, height: 14),
                SizedBox(height: AppSpacing.xxs),
                AppSkeleton(width: 100, height: 12),
              ],
            ),
          ),
          AppSkeleton(width: 30, height: 20, borderRadius: 10),
        ],
      ),
    );
  }
}

/// Refactored Supplier Card Skeleton using base components.
class SupplierCardSkeleton extends StatelessWidget {
  const SupplierCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppSkeleton(width: 48, height: 48, borderRadius: 24),
                SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeleton(width: 120, height: 16),
                    SizedBox(height: AppSpacing.xxs),
                    AppSkeleton(width: 80, height: 12),
                  ],
                ),
              ],
            ),
            SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppSkeleton(width: 80, height: 40),
                AppSkeleton(width: 80, height: 40),
                AppSkeleton(width: 80, height: 40),
              ],
            ),
            SizedBox(height: AppSpacing.lg),
            AppSkeleton(width: double.infinity, height: 48, borderRadius: 8),
          ],
        ),
      ),
    );
  }
}
