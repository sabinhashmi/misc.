import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/presentation/widgets/review_card.dart';

class SupplierReviewsTabContent extends StatelessWidget {
  const SupplierReviewsTabContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Reviews',
                style: AppTextStyles.h2.copyWith(fontWeight: FontWeight.w700),
              ),
              AppButton.secondary(text: 'Write a review', onPressed: () {}),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Overall Rating
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '4.7',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Row(
                    children: List.generate(5, (index) {
                      return Icon(
                        index < 4 ? Icons.star : Icons.star_half,
                        color: AppColors.warning,
                        size: 18,
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '1,234 reviews',
                    style: AppTextStyles.bodyMd.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: AppSpacing.xl),
              // Rating Breakdown
              Expanded(
                child: Column(
                  children: [
                    _buildRatingBar(5, 0.7), // 70% for 5 stars
                    _buildRatingBar(4, 0.2), // 20% for 4 stars
                    _buildRatingBar(3, 0.05), // 5% for 3 stars
                    _buildRatingBar(2, 0.03), // 3% for 2 stars
                    _buildRatingBar(1, 0.02), // 2% for 1 star
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Filter Chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _buildFilterChip('All', isSelected: true),
              _buildFilterChip('5★'),
              _buildFilterChip('4★'),
              _buildFilterChip('With Replies'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Reviews List
        const ReviewCard(
          avatarPath: 'assets/images/avatars/ethan_carter_avatar.png',
          name: 'Ethan Carter',
          timeAgo: '2 weeks ago',
          rating: 5,
          reviewText:
              'Absolutely fantastic experience! The flight was smooth, the pilot was professional, and the views were breathtaking. Highly recommend!',
          likes: 12,
          dislikes: 2,
          supplierResponse:
              'Thank you for your kind words, Ethan! We\'re thrilled you enjoyed your flight and the stunning views. We look forward to welcoming you back on board soon!',
          supplierResponseAvatarPath:
              'assets/images/avatars/avira_aviation_response_1.png',
        ),
        const ReviewCard(
          avatarPath: 'assets/images/avatars/sophia_bennett_avatar.png',
          name: 'Sophia Bennett',
          timeAgo: '1 month ago',
          rating: 4,
          reviewText:
              'Great flight overall. The pilot was friendly and knowledgeable, and the scenery was beautiful. Only minor issue was a slight delay.',
          likes: 8,
          dislikes: 1,
          supplierResponse:
              'Thank you for your feedback, Sophia. We\'re glad you enjoyed the flight and the pilot\'s expertise. We apologize for the slight delay and are working to improve our scheduling. We hope to see you again!',
          supplierResponseAvatarPath:
              'assets/images/avatars/avira_aviation_response_2.png',
        ),
        const ReviewCard(
          avatarPath: 'assets/images/avatars/liam_harper_avatar.png',
          name: 'Liam Harper',
          timeAgo: '2 months ago',
          rating: 3,
          reviewText:
              'The flight was okay, but not as impressive as I expected. The pilot was competent, but the route wasn\'t very scenic.',
          likes: 5,
          dislikes: 3,
        ),
      ],
    );
  }

  Widget _buildRatingBar(int stars, double percentage) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            '$stars',
            style: AppTextStyles.bodyMd.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage,
                backgroundColor: AppColors.surfaceDim,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.brand,
                ),
                minHeight: 8,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${(percentage * 100).toInt()}%',
            style: AppTextStyles.bodyMd.copyWith(color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, {bool isSelected = false}) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        // Handle filter selection
      },
      selectedColor: AppColors.brand,
      backgroundColor: AppColors.canvas,
      labelStyle: isSelected
          ? AppTextStyles.bodyMd.copyWith(color: AppColors.canvas)
          : AppTextStyles.bodyMd.copyWith(color: AppColors.inkMuted),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        side: BorderSide(
          color: isSelected ? AppColors.brand : AppColors.border,
          width: 1,
        ),
      ),
    );
  }
}
