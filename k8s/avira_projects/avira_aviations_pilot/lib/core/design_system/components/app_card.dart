import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_dimensions.dart';
import '../motion.dart';

enum AppCardVariant { elevated, outlined, filled, glass }

class AppCard extends StatefulWidget {
  final Widget child;
  final AppCardVariant variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final bool hasBorder;
  final bool enableScaleOnPress;
  final bool enableHover;

  const AppCard({
    super.key,
    required this.child,
    this.variant = AppCardVariant.outlined,
    this.padding,
    this.margin,
    this.onTap,
    this.width,
    this.height,
    this.hasBorder = true,
    this.enableScaleOnPress = true,
    this.enableHover = true,
  });

  const AppCard.elevated({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.width,
    this.height,
    this.hasBorder = true,
    this.enableScaleOnPress = true,
    this.enableHover = true,
  }) : variant = AppCardVariant.elevated;

  const AppCard.outlined({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.width,
    this.height,
    this.hasBorder = true,
    this.enableScaleOnPress = true,
    this.enableHover = true,
  }) : variant = AppCardVariant.outlined;

  const AppCard.filled({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.width,
    this.height,
    this.hasBorder = true,
    this.enableScaleOnPress = true,
    this.enableHover = true,
  }) : variant = AppCardVariant.filled;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    const radius = AppDimensions.radiusCard;
    final effectivePadding =
        widget.padding ?? const EdgeInsets.all(AppSpacing.md);
    final effectiveBg = _backgroundColor();

    final content = Padding(
      padding: effectivePadding,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.child,
      ),
    );

    final cardWidget = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.easeOut,
      margin: widget.margin,
      decoration: _buildDecoration(effectiveBg, radius),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );

    if (widget.onTap != null) {
      return _PressableCard(
        onTap: widget.onTap!,
        enableScale: widget.enableScaleOnPress,
        enableHover: widget.enableHover,
        isHovered: _isHovered,
        onHoverChanged: (hovered) => setState(() => _isHovered = hovered),
        decoration: _buildDecoration(effectiveBg, radius),
        radius: radius,
        margin: widget.margin,
        child: content,
      );
    }

    return cardWidget;
  }

  BoxDecoration _buildDecoration(Color bg, double radius) {
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      border: widget.hasBorder ? Border.all(color: _borderColor()) : null,
      boxShadow: _buildShadow(),
    );
  }

  Color _borderColor() {
    if (_isHovered && widget.variant == AppCardVariant.outlined) {
      return AppColors.primary.withValues(alpha: 0.5);
    }
    return AppColors.border;
  }

  List<BoxShadow>? _buildShadow() {
    if (widget.variant == AppCardVariant.outlined && !_isHovered) return null;

    if (_isHovered) {
      return [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.15),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
    }

    return [
      BoxShadow(
        color: AppColors.primary.withValues(alpha: 0.08),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];
  }

  Color _backgroundColor() {
    switch (widget.variant) {
      case AppCardVariant.elevated:
      case AppCardVariant.outlined:
        return _isHovered ? AppColors.surfaceElevated : AppColors.surface;
      case AppCardVariant.filled:
        return AppColors.surfaceElevated;
      case AppCardVariant.glass:
        return AppColors.surface.withValues(alpha: 0.85);
    }
  }
}

class _PressableCard extends StatefulWidget {
  final VoidCallback onTap;
  final bool enableScale;
  final bool enableHover;
  final bool isHovered;
  final ValueChanged<bool> onHoverChanged;
  final BoxDecoration decoration;
  final double radius;
  final EdgeInsetsGeometry? margin;
  final Widget child;

  const _PressableCard({
    required this.onTap,
    required this.enableScale,
    required this.enableHover,
    required this.isHovered,
    required this.onHoverChanged,
    required this.decoration,
    required this.radius,
    this.margin,
    required this.child,
  });

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.easeOut,
      margin: widget.margin,
      decoration: widget.decoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: widget.child,
      ),
    );

    Widget result = GestureDetector(
      onTapDown: (_) {
        if (widget.enableScale) {
          HapticFeedback.selectionClick();
          setState(() => _isPressed = true);
        }
      },
      onTapUp: (_) {
        if (widget.enableScale) {
          setState(() => _isPressed = false);
          widget.onTap();
        }
      },
      onTapCancel: () {
        if (widget.enableScale) {
          setState(() => _isPressed = false);
        }
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: AppMotion.fast,
        curve: AppMotion.easeOut,
        child: card,
      ),
    );

    if (widget.enableHover) {
      result = MouseRegion(
        onEnter: (_) => widget.onHoverChanged(true),
        onExit: (_) => widget.onHoverChanged(false),
        cursor: SystemMouseCursors.click,
        child: result,
      );
    }

    return result;
  }
}
