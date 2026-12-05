import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:go_router/go_router.dart';

class RequestFuelCard extends StatelessWidget {
  const RequestFuelCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Request Fuel',
            style: AppTextStyles.h3.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Complete in just 3 easy steps with trusted suppliers across global airports.',
            style: AppTextStyles.body.copyWith(
              color: AppColors.inkSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.primary(
            text: 'Request',
            onPressed: () => context.go(NavigationConstants.airports),
            trailingIcon: const Icon(LucideIcons.arrowRight, size: 18),
            isFullWidth: true,
            size: AppButtonSize.large,
          ),
        ],
      ),
    );
  }
}
