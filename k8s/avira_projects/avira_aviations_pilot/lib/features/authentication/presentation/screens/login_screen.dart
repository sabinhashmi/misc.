import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() => _errorMessage = null);

    // Explicitly unfocus to hide the keyboard and commit any text field states
    FocusManager.instance.primaryFocus?.unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      try {
        await ref
            .read(authNotifierProvider.notifier)
            .signIn(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            );
      } catch (e) {
        // Errors handled via ref.listen
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    ref.listen(authNotifierProvider, (previous, next) {
      if (next.hasError && !next.isLoading) {
        setState(
          () => _errorMessage =
              next.error?.toString() ?? 'Sign in failed. Please try again.',
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: GestureDetector(
        // Fixes the "press twice" issue by unfocusing the keyboard gracefully when tapping outside
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.md),

                    // Back button
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: AppIconButton.back(),
                    ).animate().fadeIn(
                      duration: 250.ms,
                      curve: AppMotion.easeOut,
                    ),

                    const SizedBox(height: AppSpacing.xxl),

                    // Logo
                    Center(child: _LogoCircle()),

                    const SizedBox(height: AppSpacing.xl),

                    // Title
                    Text(
                          'Welcome Back to Avira Aviation',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h2,
                        )
                        .animate()
                        .fadeIn(
                          duration: 350.ms,
                          delay: 120.ms,
                          curve: AppMotion.easeOut,
                        )
                        .slideY(
                          begin: 0.12,
                          end: 0,
                          duration: 350.ms,
                          delay: 120.ms,
                          curve: AppMotion.easeOut,
                        ),

                    const SizedBox(height: AppSpacing.xxl),

                    // Email Field
                    AppInputField.email(
                      controller: _emailController,
                      enabled: !isLoading,
                      useFloatingLabel: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!RegExp(
                          r'^[^@]+@[^@]+\.[^@]+',
                        ).hasMatch(value.trim())) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ).animate().fadeIn(
                      duration: 350.ms,
                      delay: 160.ms,
                      curve: AppMotion.easeOut,
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Password Field
                    AppInputField.password(
                      controller: _passwordController,
                      enabled: !isLoading,
                      useFloatingLabel: true,
                      onEditingComplete: _handleLogin,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your password';
                        }
                        return null;
                      },
                    ).animate().fadeIn(
                      duration: 350.ms,
                      delay: 200.ms,
                      curve: AppMotion.easeOut,
                    ),

                    // Error message
                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _errorMessage!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.error,
                        ),
                      ).animate().fadeIn().shake(
                        hz: 3,
                        rotation: 0.02,
                        duration: 400.ms,
                      ),
                    ],

                    // Forgot password
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: isLoading
                            ? null
                            : () =>
                                  context.go(NavigationConstants.resetPassword),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 0,
                            vertical: AppSpacing.sm,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Forget Password?',
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w500,
                            color: AppColors.coral,
                          ),
                        ),
                      ),
                    ).animate().fadeIn(
                      duration: 350.ms,
                      delay: 240.ms,
                      curve: AppMotion.easeOut,
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // Login button
                    AppButton.primary(
                      text: 'Login',
                      isLoading: isLoading,
                      onPressed: _handleLogin,
                      size: AppButtonSize.large,
                      isFullWidth: true,
                    ).animate().fadeIn(
                      duration: 350.ms,
                      delay: 280.ms,
                      curve: AppMotion.easeOut,
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // Divider row
                    _OrDivider().animate().fadeIn(
                      duration: 350.ms,
                      delay: 320.ms,
                    ),

                    const SizedBox(height: AppSpacing.md),

                    // Social buttons row
                    _SocialButtonsRow().animate().fadeIn(
                      duration: 350.ms,
                      delay: 360.ms,
                    ),

                    const SizedBox(height: AppSpacing.xxxl),

                    // Footer
                    Center(
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: "Don't Have An Account? ",
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: GestureDetector(
                                onTap: isLoading
                                    ? null
                                    : () => context.go(
                                        NavigationConstants.signup,
                                      ),
                                child: Text(
                                  'Register',
                                  style: AppTextStyles.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.coral,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(duration: 350.ms, delay: 400.ms),

                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Private helper widgets ────────────────────────────────────────────────────

class _LogoCircle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
          width: 90,
          height: 90,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/avira_logo.jpg',
              fit: BoxFit.cover,
              errorBuilder: (ctx, err, stack) =>
                  const Icon(Icons.flight, size: 44, color: AppColors.white),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, curve: AppMotion.easeOut)
        .scale(
          begin: const Offset(0.85, 0.85),
          end: const Offset(1.0, 1.0),
          duration: 400.ms,
          curve: AppMotion.spring,
        );
  }
}

class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            'or continue with',
            style: AppTextStyles.caption.copyWith(color: AppColors.inkMuted),
          ),
        ),
        Expanded(child: Container(height: 1, color: AppColors.border)),
      ],
    );
  }
}

class _SocialButtonsRow extends StatelessWidget {
  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Coming soon',
          style: AppTextStyles.body.copyWith(color: AppColors.white),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton.outline(
            text: 'Google',
            onPressed: () => _showComingSoon(context),
            icon: const Icon(
              Icons.g_mobiledata,
              color: AppColors.info,
              size: 28,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppButton.outline(
            text: 'Apple',
            onPressed: () => _showComingSoon(context),
            icon: const Icon(Icons.apple, color: AppColors.ink, size: 22),
          ),
        ),
      ],
    );
  }
}
