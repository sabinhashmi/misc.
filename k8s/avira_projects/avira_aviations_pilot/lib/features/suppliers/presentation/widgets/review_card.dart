import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Feature-specific widget for displaying a supplier review
/// Uses core design system components (AppColors, AppSpacing, AppTextStyles)
class ReviewCard extends StatelessWidget {
  final String avatarPath;
  final String name;
  final String timeAgo;
  final int rating;
  final String reviewText;
  final int likes;
  final int dislikes;
  final String? supplierResponse;
  final String? supplierResponseAvatarPath;

  const ReviewCard({
    super.key,
    required this.avatarPath,
    required this.name,
    required this.timeAgo,
    required this.rating,
    required this.reviewText,
    required this.likes,
    required this.dislikes,
    this.supplierResponse,
    this.supplierResponseAvatarPath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.md,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: AssetImage(avatarPath),
                onBackgroundImageError: (exception, stackTrace) {},
                child: avatarPath.isEmpty
                    ? const Icon(Icons.person, color: AppColors.inkSubtle)
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.h4.copyWith(color: AppColors.ink),
                  ),
                  Text(
                    timeAgo,
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.inkSubtle,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: List.generate(5, (index) {
                  return Icon(
                    index < rating ? Icons.star : Icons.star_border,
                    color: AppColors.warning,
                    size: 18,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            reviewText,
            style: AppTextStyles.bodyMd.copyWith(
              color: AppColors.inkMuted,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Icon(
                Icons.thumb_up_alt_outlined,
                color: AppColors.inkSubtle,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.sm / 2),
              Text(
                '$likes',
                style: AppTextStyles.bodySm.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(width: AppSpacing.md),
              const Icon(
                Icons.thumb_down_alt_outlined,
                color: AppColors.inkSubtle,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.sm / 2),
              Text(
                '$dislikes',
                style: AppTextStyles.bodySm.copyWith(color: AppColors.inkMuted),
              ),
            ],
          ),
          if (supplierResponse != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Supplier Response',
              style: AppTextStyles.bodyMd.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(AppSpacing.sm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.canvas,
                    backgroundImage: supplierResponseAvatarPath != null
                        ? AssetImage(supplierResponseAvatarPath!)
                        : null,
                    onBackgroundImageError: (exception, stackTrace) {},
                    child: supplierResponseAvatarPath == null
                        ? const Icon(Icons.person, color: AppColors.inkSubtle)
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Avira Aviation',
                          style: AppTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '1 week ago',
                          style: AppTextStyles.bodySm.copyWith(
                            color: AppColors.inkSubtle,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          supplierResponse!,
                          style: AppTextStyles.bodyMd.copyWith(
                            color: AppColors.inkMuted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
