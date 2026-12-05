import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

class AirportGrid extends StatelessWidget {
  final String airportName;
  final String airportCode;
  // final String location;
  final int suppliersCount;
  // final double rating;
  // final int reviewsCount;
  final String backgroundImage;
  final VoidCallback? onTap;

  const AirportGrid({
    super.key,
    required this.airportName,
    required this.airportCode,
    // required this.location,
    required this.suppliersCount,
    // required this.rating,
    // required this.reviewsCount,
    required this.backgroundImage,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Image Section
            Stack(
              children: [
                Hero(
                  tag: 'airport_image_$airportCode',
                  child: Container(
                    height: 160,
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: backgroundImage.startsWith('http')
                            ? NetworkImage(backgroundImage)
                            : AssetImage(backgroundImage) as ImageProvider,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                // Gradient Overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.black.withValues(alpha: 0.4),
                        ],
                      ),
                    ),
                  ),
                ),
                // Airport Code Badge
                Positioned(
                  top: AppSpacing.md,
                  right: AppSpacing.md,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                    ),
                    child: Text(
                      airportCode,
                      style: AppTextStyles.bodyLg.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          airportName,
                          style: AppTextStyles.h4.copyWith(
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // _RatingBadge(rating: rating, count: reviewsCount),
                    ],
                  ),
                  // const SizedBox(height: AppSpacing.xs),

                  // Row(
                  //   children: [
                  //     Icon(
                  //       Icons.location_on_outlined,
                  //       size: 16,
                  //       color: AppColors.inkMuted,
                  //     ),
                  //     const SizedBox(width: 4),
                  // Expanded(
                  //   child: Text(
                  //     location,
                  //     style: AppTextStyles.bodySm.copyWith(
                  //       color: AppColors.inkMuted,
                  //     ),
                  //     maxLines: 1,
                  //     overflow: TextOverflow.ellipsis,
                  //   ),
                  // ),
                  //   ],
                  // ),

                  // const SizedBox(height: AppSpacing.md),
                  // const Divider(height: 1, color: AppColors.border),
                  // const SizedBox(height: AppSpacing.md),

                  // Row(
                  //   children: [
                  //     Icon(
                  //       Icons.local_gas_station_outlined,
                  //       size: 16,
                  //       color: AppColors.brand,
                  //     ),
                  //     const SizedBox(width: AppSpacing.xs),
                  //     Text(
                  //       '$suppliersCount Suppliers Available',
                  //       style: AppTextStyles.bodySm.copyWith(
                  //         color: AppColors.brand,
                  //         fontWeight: FontWeight.w600,
                  //       ),
                  //     ),
                  //     const Spacer(),
                  //     Icon(
                  //       Icons.arrow_forward_ios,
                  //       size: 14,
                  //       color: AppColors.inkSubtle,
                  //     ),
                  //   ],
                  // ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// class _RatingBadge extends StatelessWidget {
//   final double rating;
//   final int count;

//   const _RatingBadge({required this.rating, required this.count});

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//       decoration: BoxDecoration(
//         color: AppColors.warning.withValues(alpha: 0.1),
//         borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(Icons.star, size: 12, color: AppColors.warning),
//           const SizedBox(width: 4),
//           Text(
//             rating.toString(),
//             style: AppTextStyles.caption.copyWith(
//               fontWeight: FontWeight.bold,
//               color: AppColors.warning,
//             ),
//           ),
//           const SizedBox(width: 2),
//           Text(
//             '($count)',
//             style: AppTextStyles.caption.copyWith(
//               color: AppColors.warning.withValues(alpha: 0.8),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
