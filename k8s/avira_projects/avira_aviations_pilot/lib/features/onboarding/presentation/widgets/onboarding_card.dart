import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

class OnboardingCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String description;
  final Color color;
  final double elevation;

  const OnboardingCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
    this.color = AppColors.brand,
    this.elevation = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard.elevated(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image section
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12.0),
              topRight: Radius.circular(12.0),
            ),
            child: AspectRatio(
              aspectRatio: 1.5,
              child: Image.asset(imagePath, fit: BoxFit.cover),
            ),
          ),

          // Content section
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title with accent line
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 3,
                      margin: const EdgeInsets.only(right: AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Text(
                      title,
                      style: AppTextStyles.heading3.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sm),

                // Description
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Text(
                      description,
                      style: AppTextStyles.bodyLg.copyWith(
                        color: AppColors.inkMuted,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
