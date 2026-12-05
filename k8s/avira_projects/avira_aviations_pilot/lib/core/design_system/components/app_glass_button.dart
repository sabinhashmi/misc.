import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// Circular glass-style icon button for gradient header regions.
class AppGlassButton extends StatelessWidget {
  final IconData? icon;
  final Widget? child;
  final VoidCallback? onTap;
  final int badgeCount;
  final String? semanticsLabel;
  final bool dark;

  const AppGlassButton({
    super.key,
    this.icon,
    this.child,
    this.onTap,
    this.badgeCount = 0,
    this.semanticsLabel,
    this.dark = false,
  }) : assert(icon != null || child != null, 'Provide icon or child');

  @override
  Widget build(BuildContext context) {
    final bg = dark
        ? Colors.black.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.24);

    Widget button = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      child: Center(child: child ?? Icon(icon, size: 20, color: Colors.white)),
    );

    if (badgeCount > 0) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: AppColors.danger,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$badgeCount',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Semantics(
      label: semanticsLabel,
      button: true,
      child: GestureDetector(onTap: onTap, child: button),
    );
  }
}
