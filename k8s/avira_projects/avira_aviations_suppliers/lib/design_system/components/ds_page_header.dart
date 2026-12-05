import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A compact page header with optional breadcrumb, title, subtitle,
/// and right-aligned action widgets.
///
/// Usage:
/// ```dart
/// DSPageHeader(
///   title: 'Orders',
///   subtitle: 'Manage and track fuel orders',
///   breadcrumb: ['Dashboard', 'Orders'],
///   actions: [
///     DSButton(label: 'Export', variant: ButtonVariant.secondary),
///   ],
/// )
/// ```
class DSPageHeader extends StatelessWidget {
  const DSPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.breadcrumb,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final List<String>? breadcrumb;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ----- Breadcrumb -----
        if (breadcrumb != null && breadcrumb!.isNotEmpty) ...[
          _Breadcrumb(crumbs: breadcrumb!),
          const SizedBox(height: AppSpacing.xs),
        ],

        // ----- Title row -----
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Accent bar
            Container(
              width: 3,
              height: subtitle != null ? 42 : 26,
              margin: const EdgeInsets.only(right: AppSpacing.sm),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.accentMuted],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.heading.copyWith(
                      fontSize: 22,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppTypography.bodyMuted),
                  ],
                ],
              ),
            ),
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.md),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < actions!.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    actions![i],
                  ],
                ],
              ),
            ],
          ],
        ),

        const SizedBox(height: AppSpacing.md),

        // ----- Divider -----
        const Divider(color: AppColors.borderSubtle, thickness: 1, height: 1),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Breadcrumb
// -----------------------------------------------------------------------------
class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.crumbs});

  final List<String> crumbs;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];

    for (int i = 0; i < crumbs.length; i++) {
      final isLast = i == crumbs.length - 1;
      items.add(
        Text(
          crumbs[i],
          style: AppTypography.caption.copyWith(
            color: isLast ? AppColors.inkMuted : AppColors.inkSubtle,
            fontWeight: isLast ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      );

      if (!isLast) {
        items.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            child: Text('›', style: AppTypography.caption),
          ),
        );
      }
    }

    return Row(mainAxisSize: MainAxisSize.min, children: items);
  }
}
