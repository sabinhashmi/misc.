import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Visual variant of [DSCard].
enum CardVariant { defaultCard, elevated, bordered, colored }

/// A card container with hover lift animation and multiple visual variants.
///
/// The [colored] variant renders a 3-px left border in [accentColor].
///
/// Usage:
/// ```dart
/// DSCard(
///   variant: CardVariant.colored,
///   accentColor: AppColors.statusCompleted,
///   child: Text('Hello'),
/// )
/// ```
class DSCard extends StatefulWidget {
  const DSCard({
    super.key,
    required this.child,
    this.variant = CardVariant.defaultCard,
    this.accentColor,
    this.padding,
    this.onTap,
  });

  final Widget child;
  final CardVariant variant;

  /// Required when [variant] is [CardVariant.colored].
  final Color? accentColor;

  /// Defaults to `EdgeInsets.all(AppSpacing.md)`.
  final EdgeInsets? padding;

  /// If provided, the card becomes tappable with ink ripple.
  final VoidCallback? onTap;

  @override
  State<DSCard> createState() => _DSCardState();
}

class _DSCardState extends State<DSCard> {
  bool _hovered = false;

  Color get _bgColor {
    return switch (widget.variant) {
      CardVariant.defaultCard => AppColors.surface,
      CardVariant.elevated => AppColors.surface,
      CardVariant.bordered => AppColors.surface,
      CardVariant.colored => AppColors.surface,
    };
  }

  Border? get _border {
    return switch (widget.variant) {
      CardVariant.defaultCard => Border.all(
        color: AppColors.borderSubtle,
        width: 1,
      ),
      CardVariant.elevated => Border.all(
        color: AppColors.borderSubtle,
        width: 1,
      ),
      CardVariant.bordered => Border.all(color: AppColors.border, width: 1),
      CardVariant.colored => Border.all(color: AppColors.border, width: 1),
    };
  }

  List<BoxShadow> get _shadow {
    if (!_hovered) return AppShadows.card;
    return AppShadows.elevated;
  }

  @override
  Widget build(BuildContext context) {
    final effectivePadding =
        widget.padding ?? const EdgeInsets.all(AppSpacing.md);

    // For 'colored' variant the left accent bar is rendered inside via Stack
    // so the outer BoxDecoration can use a uniform border with borderRadius.
    final Widget cardChild = widget.variant == CardVariant.colored
        ? ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    effectivePadding.left + 3,
                    effectivePadding.top,
                    effectivePadding.right,
                    effectivePadding.bottom,
                  ),
                  child: widget.child,
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 3,
                  child: ColoredBox(
                    color: widget.accentColor ?? AppColors.accent,
                  ),
                ),
              ],
            ),
          )
        : Padding(padding: effectivePadding, child: widget.child);

    Widget card = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      transform: _hovered
          ? (Matrix4.identity()..translateByDouble(0.0, -2.0, 0.0, 1.0))
          : Matrix4.identity(),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: _border,
        boxShadow: _shadow,
      ),
      child: cardChild,
    );

    if (widget.onTap != null) {
      card = MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: widget.onTap, child: card),
      );
    } else {
      card = MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: card,
      );
    }

    return card;
  }
}
