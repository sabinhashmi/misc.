import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

/// Label + optional required asterisk above a form field.
class AppLabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  final bool required;

  const AppLabeledField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTextStyles.h3.copyWith(color: AppColors.ink)),
            if (required)
              Text(
                ' *',
                style: AppTextStyles.h3.copyWith(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}
