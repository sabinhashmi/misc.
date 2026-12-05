import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    // Explicitly unfocus to hide the keyboard and commit any text field states
    FocusManager.instance.primaryFocus?.unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    await ref
        .read(authNotifierProvider.notifier)
        .signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          fullName: _nameController.text.trim(),
          phone: '',
          companyName: '',
          role: 'pilot',
        );
  }

  void _showComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Coming soon',
          style: AppTextStyles.body.copyWith(color: AppColors.white),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    ref.listen(authNotifierProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.error.toString(),
              style: AppTextStyles.body.copyWith(color: AppColors.white),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (!next.hasError &&
          !next.isLoading &&
          next.hasValue &&
          previous?.isLoading == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Account created! Please sign in.',
              style: AppTextStyles.body.copyWith(color: AppColors.white),
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go(NavigationConstants.login);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: GestureDetector(
        // Fixes the "press twice" issue by unfocusing the keyboard gracefully when tapping outside
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: Column(
            children: [
              // ── Back button row ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppIconButton.back(
                    onPressed: isLoading
                        ? null
                        : () => context.go(NavigationConstants.login),
                  ),
                ),
              ).animate().fadeIn(duration: 300.ms, curve: AppMotion.easeOut),

              // ── Scrollable form body ─────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.md,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── Logo ───────────────────────────────────────────
                          Center(child: _LogoCircle())
                              .animate()
                              .fadeIn(
                                duration: 400.ms,
                                curve: AppMotion.easeOut,
                              )
                              .scale(
                                begin: const Offset(0.85, 0.85),
                                end: const Offset(1.0, 1.0),
                                duration: 400.ms,
                                curve: AppMotion.spring,
                              ),

                          const SizedBox(height: AppSpacing.lg),

                          // ── Title ──────────────────────────────────────────
                          Text(
                                'Create Your Avira Account',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.h2,
                              )
                              .animate(delay: 80.ms)
                              .fadeIn(
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.12,
                                end: 0,
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.xxl),

                          // ── Form fields ────────────────────────────────────
                          AppInputField(
                                controller: _nameController,
                                label: 'Full Name',
                                hint: 'Enter your full name',
                                keyboardType: TextInputType.name,
                                textInputAction: TextInputAction.next,
                                enabled: !isLoading,
                                useFloatingLabel: true,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Full name is required';
                                  }
                                  if (v.trim().length < 2) return 'Too short';
                                  return null;
                                },
                              )
                              .animate(delay: 120.ms)
                              .fadeIn(
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.lg),

                          AppInputField.email(
                                controller: _emailController,
                                enabled: !isLoading,
                                useFloatingLabel: true,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Email is required';
                                  }
                                  final emailRegex = RegExp(
                                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                  );
                                  if (!emailRegex.hasMatch(v)) {
                                    return 'Invalid email address';
                                  }
                                  return null;
                                },
                              )
                              .animate(delay: 170.ms)
                              .fadeIn(
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.lg),

                          AppInputField.password(
                                controller: _passwordController,
                                enabled: !isLoading,
                                useFloatingLabel: true,
                                textInputAction: TextInputAction.next,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Password is required';
                                  }
                                  if (v.length < 8) {
                                    return 'Must be at least 8 characters';
                                  }
                                  return null;
                                },
                              )
                              .animate(delay: 220.ms)
                              .fadeIn(
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.lg),

                          AppInputField.password(
                                controller: _confirmPasswordController,
                                label: 'Confirm New Password',
                                hint: '••• ••• ••• •••',
                                textInputAction: TextInputAction.done,
                                enabled: !isLoading,
                                useFloatingLabel: true,
                                onEditingComplete: _handleSignup,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Please confirm your password';
                                  }
                                  if (v != _passwordController.text) {
                                    return 'Passwords do not match';
                                  }
                                  return null;
                                },
                              )
                              .animate(delay: 270.ms)
                              .fadeIn(
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.xxl),

                          // ── Sign Up button ─────────────────────────────────
                          AppButton.primary(
                                text: 'Sign Up',
                                isLoading: isLoading,
                                onPressed: _handleSignup,
                                size: AppButtonSize.large,
                                isFullWidth: true,
                              )
                              .animate(delay: 320.ms)
                              .fadeIn(
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 350.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.xl),

                          // ── Divider ────────────────────────────────────────
                          _OrDivider()
                              .animate(delay: 360.ms)
                              .fadeIn(
                                duration: 300.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.lg),

                          // ── Social buttons ─────────────────────────────────
                          _SocialRow(onTap: _showComingSoon)
                              .animate(delay: 400.ms)
                              .fadeIn(
                                duration: 300.ms,
                                curve: AppMotion.easeOut,
                              )
                              .slideY(
                                begin: 0.08,
                                end: 0,
                                duration: 300.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.xxl),

                          // ── Footer ─────────────────────────────────────────
                          _LoginFooter(isLoading: isLoading)
                              .animate(delay: 440.ms)
                              .fadeIn(
                                duration: 300.ms,
                                curve: AppMotion.easeOut,
                              ),

                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private helper widgets
// ─────────────────────────────────────────────────────────────────────────────

class _LogoCircle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      height: 90,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary,
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/avira_logo.jpg',
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) =>
              const Icon(Icons.flight, size: 42, color: Colors.white),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Divider(color: AppColors.border, thickness: 1, endIndent: 12),
        ),
        Text(
          'or continue with',
          style: AppTextStyles.caption.copyWith(color: AppColors.inkMuted),
        ),
        const Expanded(
          child: Divider(color: AppColors.border, thickness: 1, indent: 12),
        ),
      ],
    );
  }
}

class _SocialRow extends StatelessWidget {
  final VoidCallback onTap;
  const _SocialRow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton.outline(
            text: 'Google',
            onPressed: onTap,
            icon: const Icon(
              Icons.g_mobiledata_rounded,
              color: AppColors.info,
              size: 28,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppButton.outline(
            text: 'Apple',
            onPressed: onTap,
            icon: const Icon(
              Icons.apple_rounded,
              color: AppColors.ink,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginFooter extends StatelessWidget {
  final bool isLoading;
  const _LoginFooter({required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Already Have An Account? ',
          style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
        ),
        GestureDetector(
          onTap: isLoading ? null : () => context.go(NavigationConstants.login),
          child: Text(
            'Login',
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.coral,
            ),
          ),
        ),
      ],
    );
  }
}
