import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authNotifierProvider.notifier)
        .resetPassword(_emailController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    ref.listen(authNotifierProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (!next.hasError &&
          !next.isLoading &&
          next.hasValue &&
          previous?.isLoading == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reset link sent — check your email.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => context.canPop()
                      ? context.pop()
                      : context.go(NavigationConstants.login),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.chevron_left,
                      color: AppColors.ink,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.md),

                      Center(
                            child: Container(
                              width: 110,
                              height: 110,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/avira_logo.jpg',
                                  fit: BoxFit.cover,
                                  errorBuilder: (ctx, err, stack) => const Icon(
                                    Icons.flight,
                                    size: 50,
                                    color: AppColors.white,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .animate()
                          .fadeIn(duration: 400.ms, curve: Curves.easeOut)
                          .scale(
                            begin: const Offset(0.85, 0.85),
                            end: const Offset(1.0, 1.0),
                            duration: 400.ms,
                            curve: Curves.easeOutBack,
                          ),

                      const SizedBox(height: AppSpacing.xl),

                      Text(
                            'Reset Your Password',
                            style: AppTextStyles.h2.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          )
                          .animate(delay: 100.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                          .slideY(
                            begin: 0.1,
                            end: 0,
                            duration: 300.ms,
                            curve: Curves.easeOutCubic,
                          ),

                      const SizedBox(height: AppSpacing.sm),

                      Text(
                            'Please enter your email address and we will send an OTP code in the next step to reset your password.',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          )
                          .animate(delay: 180.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeOut),

                      const SizedBox(height: AppSpacing.xl),

                      Text(
                            'Email Address',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w500,
                            ),
                          )
                          .animate(delay: 250.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeOut),

                      const SizedBox(height: AppSpacing.xs),

                      AppInputField.email(
                            controller: _emailController,
                            label: null,
                            hint: 'Enter your email',
                            enabled: !isLoading,
                            textInputAction: TextInputAction.done,
                            onEditingComplete: _handleContinue,
                            useFloatingLabel: false,
                          )
                          .animate(delay: 300.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                          .slideY(
                            begin: 0.08,
                            end: 0,
                            duration: 300.ms,
                            curve: Curves.easeOutCubic,
                          ),

                      const SizedBox(height: AppSpacing.xl),

                      AppButton.primary(
                            text: 'Continue',
                            isLoading: isLoading,
                            onPressed: _handleContinue,
                            isFullWidth: true,
                            size: AppButtonSize.large,
                          )
                          .animate(delay: 380.ms)
                          .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                          .slideY(
                            begin: 0.08,
                            end: 0,
                            duration: 300.ms,
                            curve: Curves.easeOutCubic,
                          ),

                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
