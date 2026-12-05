import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../theme/app_spacing.dart';
import '../theme/app_dimensions.dart';
import '../motion.dart';

class AppInputField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function()? onTap;
  final VoidCallback? onEditingComplete;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final int? maxLines;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool useFloatingLabel;

  const AppInputField({
    super.key,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.controller,
    this.validator,
    this.onChanged,
    this.onTap,
    this.onEditingComplete,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.inputFormatters,
    this.focusNode,
    this.autofocus = false,
    this.useFloatingLabel = true,
  });

  const AppInputField.email({
    super.key,
    this.label = 'Email',
    this.hint = 'Enter your email',
    this.helperText,
    this.errorText,
    this.controller,
    this.validator,
    this.onChanged,
    this.onTap,
    this.onEditingComplete,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon = const Icon(LucideIcons.mail),
    this.suffixIcon,
    this.focusNode,
    this.autofocus = false,
    this.textInputAction = TextInputAction.next,
    this.useFloatingLabel = true,
  }) : keyboardType = TextInputType.emailAddress,
       obscureText = false,
       maxLines = 1,
       maxLength = null,
       inputFormatters = null;

  const AppInputField.password({
    super.key,
    this.label = 'Password',
    this.hint = 'Enter your password',
    this.helperText,
    this.errorText,
    this.controller,
    this.validator,
    this.onChanged,
    this.onTap,
    this.onEditingComplete,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon = const Icon(LucideIcons.lock),
    this.suffixIcon,
    this.focusNode,
    this.autofocus = false,
    this.textInputAction = TextInputAction.done,
    this.useFloatingLabel = true,
  }) : keyboardType = TextInputType.visiblePassword,
       obscureText = true,
       maxLines = 1,
       maxLength = null,
       inputFormatters = null;

  const AppInputField.search({
    super.key,
    this.label,
    this.hint = 'Search',
    this.helperText,
    this.errorText,
    this.controller,
    this.validator,
    this.onChanged,
    this.onTap,
    this.onEditingComplete,
    this.enabled = true,
    this.readOnly = false,
    this.prefixIcon = const Icon(LucideIcons.search),
    this.suffixIcon,
    this.focusNode,
    this.autofocus = false,
    this.textInputAction = TextInputAction.search,
    this.useFloatingLabel = true,
  }) : keyboardType = TextInputType.text,
       obscureText = false,
       maxLines = 1,
       maxLength = null,
       inputFormatters = null;

  @override
  State<AppInputField> createState() => _AppInputFieldState();
}

class _AppInputFieldState extends State<AppInputField>
    with SingleTickerProviderStateMixin {
  bool _obscureText = false;
  late FocusNode _focusNode;
  bool _isFocused = false;
  final _shakeKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _obscureText = widget.obscureText;
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(AppInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText) {
      _obscureText = widget.obscureText;
    }
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  @override
  void dispose() {
    if (widget.focusNode == null) {
      _focusNode.dispose();
    } else {
      _focusNode.removeListener(_onFocusChange);
    }
    super.dispose();
  }

  void _triggerShake() {
    HapticFeedback.mediumImpact();
  }

  Color get _fillColor {
    if (widget.readOnly || !widget.enabled) return AppColors.surfaceLow;
    return AppColors.surfaceElevated;
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    Widget textField = TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      onChanged: (value) {
        if (widget.validator != null &&
            widget.validator!(value) != null &&
            _isFocused) {
          _triggerShake();
        }
        widget.onChanged?.call(value);
      },
      onTap: widget.onTap,
      onEditingComplete: widget.onEditingComplete,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      obscureText: _obscureText,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      inputFormatters: widget.inputFormatters,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      style: AppTextStyles.body.copyWith(
        color: widget.enabled ? AppColors.ink : AppColors.inkMuted,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: AppTextStyles.body.copyWith(color: AppColors.inkSubtle),
        errorText: hasError ? widget.errorText : null,
        errorStyle: AppTextStyles.caption.copyWith(color: AppColors.error),
        helperText: !hasError ? widget.helperText : null,
        helperStyle: AppTextStyles.caption.copyWith(color: AppColors.inkMuted),
        filled: true,
        fillColor: _fillColor,
        constraints: BoxConstraints(
          minHeight: widget.maxLines == 1 ? AppDimensions.inputHeight : 0,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        prefixIcon: widget.prefixIcon != null
            ? IconTheme(
                data: IconThemeData(
                  color: _isFocused ? AppColors.accent : AppColors.inkMuted,
                  size: 20,
                ),
                child: widget.prefixIcon!,
              )
            : null,
        suffixIcon: _buildSuffixIcon(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.border,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.border,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.border,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.accent,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );

    // Add floating label animation if enabled
    if (widget.useFloatingLabel && widget.label != null) {
      textField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.easeOut,
            child: Text(
              widget.label!.toUpperCase(),
              style: AppTextStyles.label.copyWith(
                color: _isFocused
                    ? AppColors.accent
                    : hasError
                    ? AppColors.error
                    : AppColors.inkMuted,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          textField,
        ],
      );
    } else if (widget.label != null) {
      textField = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.label!.toUpperCase(),
            style: AppTextStyles.label.copyWith(
              color: hasError ? AppColors.error : AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          textField,
        ],
      );
    }

    // Wrap with shake animation for error state
    if (hasError) {
      return textField
          .animate(key: _shakeKey)
          .shake(duration: 400.ms, hz: 4, rotation: 0.02);
    }

    return textField;
  }

  Widget? _buildSuffixIcon() {
    if (widget.obscureText) {
      return IconButton(
        icon: Icon(
          _obscureText ? LucideIcons.eyeOff : LucideIcons.eye,
          color: AppColors.inkMuted,
          size: AppDimensions.iconSm,
        ),
        onPressed: () => setState(() => _obscureText = !_obscureText),
      );
    }
    return widget.suffixIcon;
  }
}
