import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

// ---------------------------------------------------------------------------
// Agent Sign-up Screen (L1)
// ---------------------------------------------------------------------------
// Agents (operations staff) sign up here. They must:
//   1. Select which HQ they belong to (from the dropdown)
//   2. Enter the access token issued by their HQ Admin
// ---------------------------------------------------------------------------

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();

  String? _selectedHqId;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _obscureToken = true;
  bool _isLoading = false;
  bool _success = false;
  String? _errorMessage;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _hqError;
  String? _tokenError;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    final emailRx = RegExp(r'^[^@]+@[^@]+\.[^@]+$');

    final nameError = _fullNameCtrl.text.trim().isEmpty
        ? 'Full name is required'
        : null;
    final emailError = _emailCtrl.text.trim().isEmpty
        ? 'Email is required'
        : !emailRx.hasMatch(_emailCtrl.text.trim())
        ? 'Enter a valid email address'
        : null;
    final passwordError = _passwordCtrl.text.length < 8
        ? 'Password must be at least 8 characters'
        : null;
    final confirmError = _confirmPasswordCtrl.text != _passwordCtrl.text
        ? 'Passwords do not match'
        : null;
    final hqError = _selectedHqId == null ? 'Select your company' : null;
    final tokenError = _tokenCtrl.text.trim().isEmpty
        ? 'Access token is required'
        : null;

    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _hqError = hqError;
      _tokenError = tokenError;
    });

    return nameError == null &&
        emailError == null &&
        passwordError == null &&
        confirmError == null &&
        hqError == null &&
        tokenError == null;
  }

  Future<void> _signUp() async {
    if (!_validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Validate the access token against the selected HQ.
      final isValid =
          await Supabase.instance.client.rpc(
                'validate_hq_access_token',
                params: {
                  'p_hq_id': _selectedHqId,
                  'p_token': _tokenCtrl.text.trim(),
                },
              )
              as bool;

      if (!isValid) {
        setState(() {
          _tokenError = 'Invalid access token for the selected company';
          _isLoading = false;
        });
        return;
      }

      // Token valid — create the agent account.
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        data: {
          'full_name': _fullNameCtrl.text.trim(),
          'role': 'supplier_agent',
          'hq_id': _selectedHqId,
        },
      );

      if (response.user != null) {
        if (mounted) setState(() => _success = true);
      } else {
        setState(
          () => _errorMessage = 'Sign up failed. Please check your details.',
        );
      }
    } on AuthException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (_) {
      setState(
        () => _errorMessage = 'An unexpected error occurred. Try again.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;

    if (_success) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        body: Center(child: _SuccessState()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.base,
      body: Row(
        children: [
          if (isDesktop) const Expanded(flex: 5, child: _SignupPanel()),
          Expanded(
            flex: isDesktop ? 4 : 1,
            child: Container(
              color: AppColors.surface,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xxxl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: _buildForm(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final hqsAsync = ref.watch(availableHqsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.accent, AppColors.accentMuted],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        LucideIcons.planeTakeoff,
                        size: 20,
                        color: AppColors.onAccent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Avira',
                      style: AppTypography.heading.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Join your company',
                  style: AppTypography.display.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Create your agent account. You\'ll need the access token from your HQ Admin.',
                  style: AppTypography.bodyMuted,
                ),
              ],
            )
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: 0.1, end: 0, duration: 400.ms),

        const SizedBox(height: AppSpacing.xxl),

        // Error banner
        if (_errorMessage != null) ...[
          DSAlertBanner(
            message: _errorMessage!,
            variant: AlertVariant.error,
            onDismiss: () => setState(() => _errorMessage = null),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Full name
        DSInput(
              label: 'Full name',
              hint: 'Jane Smith',
              controller: _fullNameCtrl,
              textInputAction: TextInputAction.next,
              prefixIcon: const Icon(LucideIcons.user),
              error: _nameError,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            )
            .animate(delay: 80.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),
        const SizedBox(height: AppSpacing.md),

        // Email
        DSInput(
              label: 'Email address',
              hint: 'you@company.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: const Icon(LucideIcons.mail),
              error: _emailError,
              onChanged: (_) {
                if (_emailError != null) setState(() => _emailError = null);
              },
            )
            .animate(delay: 110.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),
        const SizedBox(height: AppSpacing.md),

        // Password
        DSInput(
              label: 'Password',
              hint: 'At least 8 characters',
              controller: _passwordCtrl,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              prefixIcon: const Icon(LucideIcons.lock),
              error: _passwordError,
              suffixIcon: GestureDetector(
                onTap: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                child: Icon(
                  _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                ),
              ),
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            )
            .animate(delay: 140.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),
        const SizedBox(height: AppSpacing.md),

        // Confirm password
        DSInput(
              label: 'Confirm password',
              hint: '••••••••',
              controller: _confirmPasswordCtrl,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.next,
              prefixIcon: const Icon(LucideIcons.lock),
              error: _confirmError,
              suffixIcon: GestureDetector(
                onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
                child: Icon(
                  _obscureConfirm ? LucideIcons.eye : LucideIcons.eyeOff,
                ),
              ),
              onChanged: (_) {
                if (_confirmError != null) setState(() => _confirmError = null);
              },
            )
            .animate(delay: 170.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),

        const SizedBox(height: AppSpacing.xl),

        // Divider
        Row(
          children: [
            const Expanded(child: Divider(color: AppColors.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text('Company', style: AppTypography.caption),
            ),
            const Expanded(child: Divider(color: AppColors.border)),
          ],
        ),

        const SizedBox(height: AppSpacing.xl),

        // HQ dropdown
        hqsAsync
            .when(
              loading: () => Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.tag),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (e, _) => DSAlertBanner(
                message: 'Could not load companies: $e',
                variant: AlertVariant.error,
                onDismiss: () {},
              ),
              data: (hqs) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR COMPANY',
                    style: AppTypography.codeSmall.copyWith(
                      color: AppColors.inkSubtle,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                      border: Border.all(
                        color: _hqError != null
                            ? AppColors.statusCancelled
                            : AppColors.border,
                        width: _hqError != null ? 1.5 : 1,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedHqId,
                        isExpanded: true,
                        hint: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.building2,
                                size: 16,
                                color: AppColors.inkSubtle,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                'Select your company',
                                style: AppTypography.body.copyWith(
                                  color: AppColors.inkSubtle,
                                ),
                              ),
                            ],
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                        dropdownColor: AppColors.surface,
                        icon: const Icon(
                          LucideIcons.chevronDown,
                          size: 16,
                          color: AppColors.inkMuted,
                        ),
                        items: hqs.map((hq) {
                          return DropdownMenuItem<String>(
                            value: hq['id'] as String,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                              ),
                              child: Text(
                                hq['company_name'] as String,
                                style: AppTypography.body,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() {
                          _selectedHqId = v;
                          _hqError = null;
                        }),
                      ),
                    ),
                  ),
                  if (_hqError != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      _hqError!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.statusCancelled,
                      ),
                    ),
                  ],
                ],
              ),
            )
            .animate(delay: 200.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),

        const SizedBox(height: AppSpacing.md),

        // Access token
        DSInput(
              label: 'Access Token',
              hint: 'XXXX-XXXX-XXXX-XXXX',
              controller: _tokenCtrl,
              obscureText: _obscureToken,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _signUp(),
              prefixIcon: const Icon(LucideIcons.keyRound),
              error: _tokenError,
              suffixIcon: GestureDetector(
                onTap: () => setState(() => _obscureToken = !_obscureToken),
                child: Icon(
                  _obscureToken ? LucideIcons.eye : LucideIcons.eyeOff,
                ),
              ),
              onChanged: (_) {
                if (_tokenError != null) setState(() => _tokenError = null);
              },
            )
            .animate(delay: 230.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),

        const SizedBox(height: AppSpacing.xs),
        Text(
          'Provided by your HQ Admin. Contact them if you don\'t have it.',
          style: AppTypography.caption.copyWith(color: AppColors.inkSubtle),
        ).animate(delay: 240.ms).fadeIn(duration: 350.ms),

        const SizedBox(height: AppSpacing.xl),

        // Submit
        DSButton(
              label: 'Create Agent Account',
              variant: ButtonVariant.primary,
              size: ButtonSize.lg,
              isLoading: _isLoading,
              onPressed: _isLoading ? null : _signUp,
            )
            .animate(delay: 260.ms)
            .fadeIn(duration: 350.ms)
            .slideY(begin: 0.08, end: 0, duration: 350.ms),

        const SizedBox(height: AppSpacing.xl),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Already have an account?', style: AppTypography.bodyMuted),
            const SizedBox(width: AppSpacing.xxs),
            GestureDetector(
              onTap: () => context.go('/login'),
              child: Text(
                'Sign in',
                style: AppTypography.body.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Success state
// ---------------------------------------------------------------------------

class _SuccessState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.statusCompletedBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.statusCompleted.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                LucideIcons.mailCheck,
                size: 32,
                color: AppColors.statusCompleted,
              ),
            ).animate().scale(
              begin: const Offset(0.7, 0.7),
              duration: 400.ms,
              curve: Curves.elasticOut,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Check your email',
              style: AppTypography.heading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              "We've sent a verification link to your email address.\nClick the link to activate your Avira account.",
              style: AppTypography.bodyMuted,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxl),
            const Divider(color: AppColors.border),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: DSButton(
                label: 'Back to Sign In',
                variant: ButtonVariant.secondary,
                size: ButtonSize.lg,
                icon: const Icon(LucideIcons.arrowLeft),
                onPressed: () => context.go('/login'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Signup decorative left panel
// ---------------------------------------------------------------------------

class _SignupPanel extends StatelessWidget {
  const _SignupPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.sidebarDark,
            AppColors.authPanel2,
            AppColors.authPanel4,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          stops: [0.0, 0.45, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _CheckerPainter())),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.giant),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 1),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onDark.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.onDark.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.statusCompleted,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Free to get started',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.onDark.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 500.ms, delay: 200.ms),
                const SizedBox(height: AppSpacing.xl),
                Text(
                      'Join your\noperations team\ntoday.',
                      style: AppTypography.display.copyWith(
                        color: AppColors.onDark,
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        letterSpacing: -0.8,
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 600.ms, delay: 300.ms)
                    .slideY(
                      begin: 0.1,
                      end: 0,
                      duration: 600.ms,
                      delay: 300.ms,
                    ),
                const SizedBox(height: AppSpacing.xxl),
                ...[
                  ('1', 'Select your company', 'Choose the HQ you work for'),
                  (
                    '2',
                    'Enter your access token',
                    'Given to you by your HQ Admin',
                  ),
                  (
                    '3',
                    'Start managing orders',
                    'Accept and fulfill fuel requests',
                  ),
                ].asMap().entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child:
                        _Step(
                          number: e.value.$1,
                          title: e.value.$2,
                          subtitle: e.value.$3,
                          isFirst: e.key == 0,
                        ).animate().fadeIn(
                          duration: 400.ms,
                          delay: (400 + e.key * 100).ms,
                        ),
                  ),
                ),
                const Spacer(flex: 2),
                Text(
                  '© 2025 Avira Aviation Ltd.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.onDark.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.isFirst,
  });

  final String number;
  final String title;
  final String subtitle;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isFirst
                ? AppColors.accent
                : AppColors.onDark.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.onDark.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Center(
            child: Text(
              number,
              style: AppTypography.codeSmall.copyWith(
                color: AppColors.onDark,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.body.copyWith(
                color: AppColors.onDark,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              subtitle,
              style: AppTypography.caption.copyWith(
                color: AppColors.onDark.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 32.0;
    final paint = Paint()
      ..color = AppColors.onDark.withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;
    final cols = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;
    for (int col = 0; col < cols; col++) {
      for (int row = 0; row < rows; row++) {
        canvas.drawCircle(Offset(col * spacing, row * spacing), 0.7, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
