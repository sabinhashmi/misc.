import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// A small pill badge used to show a count, e.g. on tab bar labels.
/// Shows nothing when count is 0.
class AppCountBadge extends StatelessWidget {
  final int count;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AppCountBadge({
    super.key,
    required this.count,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();

    final bg = backgroundColor ?? AppColors.brand;
    final fg = foregroundColor ?? AppColors.white;

    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Center(
        child: Text(
          count > 99 ? '99+' : count.toString(),
          style: AppTextStyles.label.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: fg,
            height: 1,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}
