import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// A centered empty state for zero-data screens or filtered list results.
///
/// Usage:
/// ```dart
/// AppEmptyState(
///   icon: Icons.inbox_outlined,
///   title: 'No Orders Yet',
///   description: 'New fuel requests will appear here.',
///   action: AppButton(label: 'Refresh', onPressed: _refresh),
/// )
/// ```
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ----- Icon container -----
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border, width: 1),
              ),
              child: Icon(icon, size: 32, color: AppColors.inkSubtle),
            ),

            const SizedBox(height: AppSpacing.md),

            // ----- Title -----
            Text(
              title,
              style: AppTextStyles.subheading,
              textAlign: TextAlign.center,
            ),

            // ----- Description -----
            if (description != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                description!,
                style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
                textAlign: TextAlign.center,
              ),
            ],

            // ----- Action -----
            if (action != null) ...[
              const SizedBox(height: AppSpacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
