import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A styled text input field following the Avira dark design system.
///
/// Usage:
/// ```dart
/// DSInput(
///   label: 'Email',
///   hint: 'supplier@example.com',
///   prefixIcon: const Icon(Icons.email_outlined),
///   controller: _emailCtrl,
/// )
/// ```
class DSInput extends StatefulWidget {
  const DSInput({
    super.key,
    this.label,
    this.hint,
    this.error,
    this.controller,
    this.onChanged,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.onSubmitted,
    this.autofocus = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.textInputAction,
    this.enabled = true,
  });

  final String? label;
  final String? hint;
  final String? error;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool readOnly;
  final int? maxLines;
  final TextInputAction? textInputAction;
  final bool enabled;

  @override
  State<DSInput> createState() => _DSInputState();
}

class _DSInputState extends State<DSInput> {
  final FocusNode _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() => _focused = _focus.hasFocus);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  BorderSide get _borderSide {
    if (widget.error != null) {
      return const BorderSide(color: AppColors.statusCancelled, width: 1.5);
    }
    if (_focused) {
      return const BorderSide(color: AppColors.accent, width: 1.5);
    }
    return const BorderSide(color: AppColors.border, width: 1);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ----- Label -----
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: AppTypography.caption.copyWith(
              color: _focused ? AppColors.accent : AppColors.inkSubtle,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
        ],

        // ----- Input field -----
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.fromBorderSide(_borderSide),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            obscureText: widget.obscureText,
            keyboardType: widget.keyboardType,
            autofocus: widget.autofocus,
            readOnly: widget.readOnly,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            textInputAction: widget.textInputAction,
            enabled: widget.enabled,
            style: AppTypography.body,
            cursorColor: AppColors.accent,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: AppTypography.bodyMuted,
              prefixIcon: widget.prefixIcon != null
                  ? Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.sm,
                        right: AppSpacing.xs,
                      ),
                      child: IconTheme(
                        data: const IconThemeData(
                          color: AppColors.inkMuted,
                          size: 18,
                        ),
                        child: widget.prefixIcon!,
                      ),
                    )
                  : null,
              suffixIcon: widget.suffixIcon != null
                  ? Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: IconTheme(
                        data: const IconThemeData(
                          color: AppColors.inkMuted,
                          size: 18,
                        ),
                        child: widget.suffixIcon!,
                      ),
                    )
                  : null,
              prefixIconConstraints: const BoxConstraints(),
              suffixIconConstraints: const BoxConstraints(),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              // Disable the default Material border — we draw our own via
              // the AnimatedContainer above.
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              filled: false,
            ),
          ),
        ),

        // ----- Error text -----
        if (widget.error != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            widget.error!,
            style: AppTypography.caption.copyWith(
              color: AppColors.statusCancelled,
            ),
          ),
        ],
      ],
    );
  }
}
