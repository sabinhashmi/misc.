import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Visual variant of [DSTabs].
enum TabVariant { underline, pill }

/// A custom tab bar widget with animated selection indicator.
///
/// Underline variant: a sliding bottom border tracks the selected tab.
/// Pill variant: the selected tab has an accent background fill.
///
/// Usage:
/// ```dart
/// DSTabs(
///   tabs: ['All', 'Pending', 'Completed'],
///   selectedIndex: _tab,
///   onChanged: (i) => setState(() => _tab = i),
///   variant: TabVariant.underline,
/// )
/// ```
class DSTabs extends StatelessWidget {
  const DSTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.variant = TabVariant.underline,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final TabVariant variant;

  @override
  Widget build(BuildContext context) {
    return switch (variant) {
      TabVariant.underline => _UnderlineTabs(
        tabs: tabs,
        selectedIndex: selectedIndex,
        onChanged: onChanged,
      ),
      TabVariant.pill => _PillTabs(
        tabs: tabs,
        selectedIndex: selectedIndex,
        onChanged: onChanged,
      ),
    };
  }
}

// =============================================================================
// Underline variant
// =============================================================================
class _UnderlineTabs extends StatelessWidget {
  const _UnderlineTabs({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: List.generate(tabs.length, (i) {
            final isSelected = i == selectedIndex;
            return GestureDetector(
              onTap: () => onChanged(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < tabs.length - 1 ? AppSpacing.xl : 0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 150),
                      style: AppTypography.body.copyWith(
                        color: isSelected ? AppColors.ink : AppColors.inkSubtle,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      child: Text(tabs[i]),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                      height: 2,
                      width: isSelected ? _estimateTextWidth(tabs[i]) : 0,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const Divider(color: AppColors.border, thickness: 1, height: 1),
      ],
    );
  }

  /// Rough approximation so the underline matches the text width.
  double _estimateTextWidth(String text) => (text.length * 8.5).clamp(24, 120);
}

// =============================================================================
// Pill variant
// =============================================================================
class _PillTabs extends StatelessWidget {
  const _PillTabs({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(tabs.length, (i) {
          final isSelected = i == selectedIndex;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs - 2,
              ),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
              child: Text(
                tabs[i],
                style: AppTypography.body.copyWith(
                  color: isSelected ? AppColors.onAccent : AppColors.inkMuted,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
