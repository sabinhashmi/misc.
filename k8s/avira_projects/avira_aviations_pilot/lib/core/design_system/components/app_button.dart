import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_spacing.dart';
import '../motion.dart';
import 'app_skeleton.dart';

enum AppButtonVariant { primary, secondary, outline, text, destructive }

enum AppButtonSize { small, medium, large }

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final Widget? icon;
  final Widget? trailingIcon;
  final bool isFullWidth;
  final bool isLoading;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isFullWidth = false,
    this.isLoading = false,
  });

  const AppButton.primary({
    super.key,
    required this.text,
    this.onPressed,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isFullWidth = false,
    this.isLoading = false,
  }) : variant = AppButtonVariant.primary;

  const AppButton.secondary({
    super.key,
    required this.text,
    this.onPressed,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isFullWidth = false,
    this.isLoading = false,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.outline({
    super.key,
    required this.text,
    this.onPressed,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isFullWidth = false,
    this.isLoading = false,
  }) : variant = AppButtonVariant.outline;

  const AppButton.text({
    super.key,
    required this.text,
    this.onPressed,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isFullWidth = false,
    this.isLoading = false,
  }) : variant = AppButtonVariant.text;

  const AppButton.destructive({
    super.key,
    required this.text,
    this.onPressed,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isFullWidth = false,
    this.isLoading = false,
  }) : variant = AppButtonVariant.destructive;

  @override
  Widget build(BuildContext context) {
    Widget btn = _buildButton();

    if (!isFullWidth) {
      btn = IntrinsicWidth(child: btn);
    }

    return SizedBox(width: isFullWidth ? double.infinity : null, child: btn);
  }

  Widget _buildButton() {
    final buttonWidget = ElevatedButton(
      onPressed: isLoading
          ? () {}
          : onPressed != null
          ? () {
              HapticFeedback.mediumImpact();
              onPressed!();
            }
          : null,
      style: _resolveStyle(),
      child: _buildContent(),
    );

    // Add press scale animation with spring curve for micro-interaction
    if (onPressed != null && !isLoading) {
      return buttonWidget
          .animate(onPlay: (controller) => controller.stop())
          .scale(
            begin: const Offset(1, 1),
            end: const Offset(0.97, 0.97),
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
          )
          .then()
          .scale(
            begin: const Offset(0.97, 0.97),
            end: const Offset(1, 1),
            duration: AppMotion.medium,
            curve: AppMotion.spring,
          );
    }

    return buttonWidget;
  }

  Widget _buildContent() {
    final iconSizeValue = _iconSize();

    if (isLoading) {
      return Stack(
        alignment: Alignment.center,
        children: [
          // Shimmer overlay
          AppSkeleton(
                height: iconSizeValue,
                width: iconSizeValue,
                borderRadius: iconSizeValue / 2,
              )
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(duration: 1200.ms, delay: 0.ms),
          // Hidden content behind shimmer
          Opacity(opacity: 0, child: _buildButtonContent(iconSizeValue)),
        ],
      );
    }

    return _buildButtonContent(iconSizeValue);
  }

  Widget _buildButtonContent(double iconSizeValue) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          IconTheme(
            data: IconThemeData(size: iconSizeValue),
            child: icon!,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
        if (trailingIcon != null) ...[
          const SizedBox(width: 8),
          IconTheme(
            data: IconThemeData(size: iconSizeValue),
            child: trailingIcon!,
          ),
        ],
      ],
    );
  }

  ButtonStyle _resolveStyle() {
    final double height = _height();
    final EdgeInsets padding = _padding();

    switch (variant) {
      case AppButtonVariant.primary:
        return ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.primary.withValues(
                alpha: AppOpacity.overlayMedium,
              );
            }
            if (states.contains(WidgetState.pressed)) {
              return AppColors.primaryDark;
            }
            return AppColors.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.onPrimary.withValues(
                alpha: AppOpacity.overlayMedium,
              );
            }
            return AppColors.onPrimary;
          }),
          textStyle: WidgetStateProperty.all(_textStyle()),
          elevation: WidgetStateProperty.all(0),
          shadowColor: WidgetStateProperty.all(Colors.transparent),
          overlayColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.primaryDark;
            }
            return Colors.transparent;
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
          ),
          minimumSize: WidgetStateProperty.all(Size(0, height)),
          padding: WidgetStateProperty.all(padding),
        );

      case AppButtonVariant.secondary:
        return ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return Colors.transparent;
            }
            if (states.contains(WidgetState.pressed)) {
              return AppColors.surfaceLow;
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.inkSecondary.withValues(
                alpha: AppOpacity.overlayMedium,
              );
            }
            return AppColors.inkSecondary;
          }),
          side: WidgetStateProperty.resolveWith<BorderSide>((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(
                color: AppColors.border.withValues(
                  alpha: AppOpacity.overlayLight,
                ),
              );
            }
            return const BorderSide(color: AppColors.border);
          }),
          textStyle: WidgetStateProperty.all(_textStyle()),
          elevation: WidgetStateProperty.all(0),
          shadowColor: WidgetStateProperty.all(Colors.transparent),
          overlayColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.surfaceLow;
            }
            return Colors.transparent;
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
          ),
          minimumSize: WidgetStateProperty.all(Size(0, height)),
          padding: WidgetStateProperty.all(padding),
        );

      case AppButtonVariant.outline:
        return ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return Colors.transparent;
            }
            if (states.contains(WidgetState.pressed)) {
              return AppColors.primary.withValues(alpha: 0.1);
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.primary.withValues(
                alpha: AppOpacity.overlayMedium,
              );
            }
            return AppColors.primary;
          }),
          side: WidgetStateProperty.resolveWith<BorderSide>((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(
                color: AppColors.primary.withValues(
                  alpha: AppOpacity.overlayLight,
                ),
              );
            }
            return const BorderSide(color: AppColors.primary);
          }),
          textStyle: WidgetStateProperty.all(_textStyle()),
          elevation: WidgetStateProperty.all(0),
          shadowColor: WidgetStateProperty.all(Colors.transparent),
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
          ),
          minimumSize: WidgetStateProperty.all(Size(0, height)),
          padding: WidgetStateProperty.all(padding),
        );

      case AppButtonVariant.text:
        return ButtonStyle(
          backgroundColor: WidgetStateProperty.all(Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.primary.withValues(
                alpha: AppOpacity.overlayMedium,
              );
            }
            return AppColors.primary;
          }),
          textStyle: WidgetStateProperty.all(_textStyle()),
          elevation: WidgetStateProperty.all(0),
          shadowColor: WidgetStateProperty.all(Colors.transparent),
          overlayColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.primary.withValues(alpha: 0.1);
            }
            return Colors.transparent;
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
          ),
          minimumSize: WidgetStateProperty.all(Size(0, height)),
          padding: WidgetStateProperty.all(padding),
        );

      case AppButtonVariant.destructive:
        return ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.error.withValues(alpha: AppOpacity.overlayLight);
            }
            if (states.contains(WidgetState.pressed)) {
              return AppColors.errorDark;
            }
            return AppColors.error;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.onPrimary.withValues(
                alpha: AppOpacity.overlayMedium,
              );
            }
            return AppColors.onPrimary;
          }),
          textStyle: WidgetStateProperty.all(_textStyle()),
          elevation: WidgetStateProperty.all(0),
          shadowColor: WidgetStateProperty.all(Colors.transparent),
          overlayColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors.errorDark;
            }
            return Colors.transparent;
          }),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
            ),
          ),
          minimumSize: WidgetStateProperty.all(Size(0, height)),
          padding: WidgetStateProperty.all(padding),
        );
    }
  }

  TextStyle _textStyle() {
    switch (size) {
      case AppButtonSize.small:
        return AppTextStyles.button.copyWith(fontSize: 12);
      case AppButtonSize.large:
        return AppTextStyles.button;
      case AppButtonSize.medium:
        return AppTextStyles.button;
    }
  }

  EdgeInsets _padding() {
    switch (size) {
      case AppButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 12, vertical: 8);
      case AppButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 0);
      case AppButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 0);
    }
  }

  double _height() {
    switch (size) {
      case AppButtonSize.small:
        return AppDimensions.buttonHeightSm;
      case AppButtonSize.large:
        return AppDimensions.buttonHeightLg;
      case AppButtonSize.medium:
        return AppDimensions.buttonHeightMd;
    }
  }

  double _iconSize() {
    switch (size) {
      case AppButtonSize.small:
        return 16;
      case AppButtonSize.large:
        return 20;
      case AppButtonSize.medium:
        return 18;
    }
  }
}

class AppIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? iconColor;
  final double? iconSize;
  final String? tooltip;

  const AppIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.iconColor,
    this.iconSize,
    this.tooltip,
  });

  const AppIconButton.back({
    super.key,
    this.onPressed,
    this.iconColor,
    this.iconSize,
    this.tooltip = 'Back',
  }) : icon = Icons.arrow_back_ios_new_rounded;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      color: iconColor ?? AppColors.inkSecondary,
      iconSize: iconSize ?? AppDimensions.iconMd,
      tooltip: tooltip,
      onPressed:
          onPressed ??
          (icon == Icons.arrow_back_ios_new_rounded
              ? () => context.pop()
              : null),
    );
  }
}
