import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

class OnboardingNavigationButtons extends StatelessWidget {
  final VoidCallback? onPreviousPressed;
  final VoidCallback? onNextPressed;
  final String nextButtonText;
  final bool showNextButton;

  const OnboardingNavigationButtons({
    super.key,
    this.onPreviousPressed,
    this.onNextPressed,
    this.nextButtonText = 'Next',
    this.showNextButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Previous Button
        if (onPreviousPressed != null)
          AppButton.outline(
            text: 'Previous',
            onPressed: onPreviousPressed,
            size: AppButtonSize.large,
          )
        else
          const SizedBox.shrink(), // Placeholder to maintain spacing
        // Next/Get Started Button
        if (showNextButton)
          AppButton.primary(
            text: nextButtonText,
            onPressed: onNextPressed,
            size: AppButtonSize.large,
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }
}
