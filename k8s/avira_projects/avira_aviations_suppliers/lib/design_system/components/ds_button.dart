import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Visual style variant of [DSButton].
enum ButtonVariant { primary, secondary, ghost, danger, iconOnly }

/// Size variant of [DSButton].
enum ButtonSize { sm, md, lg }

/// A full-featured button widget with press-scale animation, loading state,
/// and disabled opacity.
///
/// Usage:
/// ```dart
/// DSButton(
///   label: 'Accept Order',
///   variant: ButtonVariant.primary,
///   onPressed: _accept,
/// )
/// ```
class DSButton extends StatefulWidget {
  const DSButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.size = ButtonSize.md,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final Widget? icon;
  final bool isLoading;
  final ButtonSize size;

  @override
  State<DSButton> createState() => _DSButtonState();
}

class _DSButtonState extends State<DSButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleCtrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = _scaleCtrl;
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  bool get _isDisabled => widget.onPressed == null || widget.isLoading;

  void _onTapDown(TapDownDetails _) {
    if (!_isDisabled) _scaleCtrl.reverse();
  }

  void _onTapUp(TapUpDetails _) {
    _scaleCtrl.forward();
  }

  void _onTapCancel() {
    _scaleCtrl.forward();
  }

  // ---------------------------------------------------------------------------
  // Size metrics
  // ---------------------------------------------------------------------------
  double get _height {
    return switch (widget.size) {
      ButtonSize.sm => 32,
      ButtonSize.md => 40,
      ButtonSize.lg => 48,
    };
  }

  EdgeInsets get _padding {
    return switch (widget.size) {
      ButtonSize.sm => const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 0,
      ),
      ButtonSize.md => const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 0,
      ),
      ButtonSize.lg => const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: 0,
      ),
    };
  }

  TextStyle get _labelStyle {
    final base = switch (widget.size) {
      ButtonSize.sm => AppTypography.caption.copyWith(
        fontWeight: FontWeight.w600,
      ),
      ButtonSize.md => AppTypography.body.copyWith(fontWeight: FontWeight.w600),
      ButtonSize.lg => AppTypography.subheading,
    };
    return base.copyWith(color: _fg);
  }

  double get _iconSize {
    return switch (widget.size) {
      ButtonSize.sm => 14,
      ButtonSize.md => 16,
      ButtonSize.lg => 18,
    };
  }

  // ---------------------------------------------------------------------------
  // Colors per variant
  // ---------------------------------------------------------------------------
  Color get _bg {
    if (_isDisabled) {
      return switch (widget.variant) {
        ButtonVariant.primary => AppColors.accent.withValues(alpha: 0.4),
        ButtonVariant.danger => AppColors.statusCancelled.withValues(
          alpha: 0.4,
        ),
        ButtonVariant.secondary ||
        ButtonVariant.ghost ||
        ButtonVariant.iconOnly => Colors.transparent,
      };
    }
    return switch (widget.variant) {
      ButtonVariant.primary => AppColors.accent,
      ButtonVariant.secondary => Colors.transparent,
      ButtonVariant.ghost => Colors.transparent,
      ButtonVariant.danger => AppColors.statusCancelled,
      ButtonVariant.iconOnly => Colors.transparent,
    };
  }

  Color get _fg {
    if (_isDisabled) return AppColors.inkSubtle;
    return switch (widget.variant) {
      ButtonVariant.primary => AppColors.onAccent,
      ButtonVariant.secondary => AppColors.accent,
      ButtonVariant.ghost => AppColors.inkMuted,
      ButtonVariant.danger => AppColors.onAccent,
      ButtonVariant.iconOnly => AppColors.inkMuted,
    };
  }

  BorderSide get _border {
    return switch (widget.variant) {
      ButtonVariant.secondary => BorderSide(
        color: _isDisabled ? AppColors.border : AppColors.accent,
        width: 1.5,
      ),
      ButtonVariant.ghost ||
      ButtonVariant.iconOnly ||
      ButtonVariant.primary ||
      ButtonVariant.danger => BorderSide.none,
    };
  }

  Color get _spinnerColor {
    return switch (widget.variant) {
      ButtonVariant.primary || ButtonVariant.danger => AppColors.ink,
      _ => AppColors.accent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isIconOnly = widget.variant == ButtonVariant.iconOnly;

    final Widget content = widget.isLoading
        ? SizedBox(
            width: _iconSize + 2,
            height: _iconSize + 2,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(_spinnerColor),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                IconTheme(
                  data: IconThemeData(color: _fg, size: _iconSize),
                  child: widget.icon!,
                ),
                if (!isIconOnly) const SizedBox(width: AppSpacing.xxs + 2),
              ],
              if (!isIconOnly) Text(widget.label, style: _labelStyle),
            ],
          );

    final Widget button = GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: _isDisabled ? null : widget.onPressed,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: AnimatedOpacity(
          opacity: _isDisabled ? 0.5 : 1.0,
          duration: const Duration(milliseconds: 150),
          child: Container(
            height: _height,
            padding: isIconOnly
                ? EdgeInsets.all((_height - _iconSize) / 2 - 2)
                : _padding,
            decoration: BoxDecoration(
              color: (widget.variant == ButtonVariant.primary && !_isDisabled)
                  ? null
                  : _bg,
              gradient:
                  (widget.variant == ButtonVariant.primary && !_isDisabled)
                  ? const LinearGradient(
                      colors: [AppColors.accent, AppColors.accentMuted],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  : null,
              borderRadius: BorderRadius.circular(AppRadius.tag),
              border: Border.fromBorderSide(_border),
              boxShadow:
                  (widget.variant == ButtonVariant.primary && !_isDisabled)
                  ? [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.32),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Center(widthFactor: 1, child: content),
          ),
        ),
      ),
    );

    return button;
  }
}
