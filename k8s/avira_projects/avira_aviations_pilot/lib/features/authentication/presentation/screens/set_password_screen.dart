import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'package:avira_aviations/features/authentication/data/providers/auth_repository_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class SetPasswordScreen extends ConsumerStatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  bool get _hasMinLength => _newPasswordController.text.length >= 12;
  bool get _hasUpperCase =>
      _newPasswordController.text.contains(RegExp(r'[A-Z]'));
  bool get _hasNumberOrSpecial => _newPasswordController.text.contains(
    RegExp(r'[0-9!@#$%^&*()\-,.?":{}|<>_+=~`]'),
  );
  bool get _passwordsMatch =>
      _confirmPasswordController.text.isNotEmpty &&
      _newPasswordController.text == _confirmPasswordController.text;

  bool get _canSubmit =>
      _hasMinLength && _hasUpperCase && _hasNumberOrSpecial && _passwordsMatch;

  @override
  void initState() {
    super.initState();
    _newPasswordController.addListener(_rebuild);
    _confirmPasswordController.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    if (!_canSubmit || _isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Hard gate — only proceed if Supabase emitted a passwordRecovery event
    // AND a live recovery session exists. Without both, the screen would
    // accept a password write from any authenticated session, turning the
    // recovery deep link into an unprotected password-change endpoint.
    final isRecovery = ref.read(isPasswordRecoveryProvider);
    final session = Supabase.instance.client.auth.currentSession;
    if (!isRecovery || session == null) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Recovery link expired or missing. Request a new password reset.';
      });
      return;
    }

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _newPasswordController.text),
      );
      // Clear recovery state and revoke the recovery session globally so the
      // same link cannot be replayed and other sessions are forced to re-auth.
      ref.read(isPasswordRecoveryProvider.notifier).update(false);
      await ref.read(authRepositoryProvider).signOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password updated — please sign in.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go(NavigationConstants.login);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmHasError =
        _confirmPasswordController.text.isNotEmpty && !_passwordsMatch;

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
                  onTap: () {
                    ref.read(isPasswordRecoveryProvider.notifier).update(false);
                    context.go(NavigationConstants.login);
                  },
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

                    const SizedBox(height: AppSpacing.xl),

                    Text(
                          'New Password',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                        .animate(delay: 180.ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeOut),

                    const SizedBox(height: AppSpacing.xs),

                    AppInputField.password(
                          controller: _newPasswordController,
                          label: null,
                          hint: '*** *** *** ***',
                          enabled: !_isLoading,
                          textInputAction: TextInputAction.next,
                          useFloatingLabel: false,
                        )
                        .animate(delay: 220.ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          duration: 300.ms,
                          curve: Curves.easeOutCubic,
                        ),

                    const SizedBox(height: AppSpacing.md),

                    Text(
                          'Confirm New Password',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                        .animate(delay: 280.ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeOut),

                    const SizedBox(height: AppSpacing.xs),

                    AppInputField.password(
                          controller: _confirmPasswordController,
                          label: null,
                          hint: '*** *** *** ***',
                          enabled: !_isLoading,
                          errorText: confirmHasError ? ' ' : null,
                          textInputAction: TextInputAction.done,
                          onEditingComplete: _handleContinue,
                          useFloatingLabel: false,
                        )
                        .animate(delay: 320.ms)
                        .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          duration: 300.ms,
                          curve: Curves.easeOutCubic,
                        ),

                    const SizedBox(height: AppSpacing.md),

                    _ValidationRule(
                      met: _hasMinLength,
                      text: 'Password must be at least 12 characters long.',
                    ).animate(delay: 360.ms).fadeIn(duration: 300.ms),

                    const SizedBox(height: AppSpacing.xs),

                    _ValidationRule(
                      met: _hasUpperCase,
                      text: 'Password must contain at least one upper case.',
                    ).animate(delay: 390.ms).fadeIn(duration: 300.ms),

                    const SizedBox(height: AppSpacing.xs),

                    _ValidationRule(
                      met: _hasNumberOrSpecial,
                      text:
                          'Password must contain at least one number or special character.',
                    ).animate(delay: 420.ms).fadeIn(duration: 300.ms),

                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _errorMessage!,
                        style: AppTextStyles.bodySm.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpacing.xl),

                    AppButton.primary(
                          text: 'Continue',
                          isLoading: _isLoading,
                          onPressed: _canSubmit ? _handleContinue : null,
                          isFullWidth: true,
                          size: AppButtonSize.large,
                        )
                        .animate(delay: 460.ms)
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
          ],
        ),
      ),
    );
  }
}

class _ValidationRule extends StatelessWidget {
  final bool met;
  final String text;

  const _ValidationRule({required this.met, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          met ? Icons.check_circle_outline : Icons.cancel_outlined,
          size: 18,
          color: met ? AppColors.success : AppColors.error,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodySm.copyWith(color: AppColors.inkMuted),
          ),
        ),
      ],
    );
  }
}
