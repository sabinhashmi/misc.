import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';

// ---------------------------------------------------------------------------
// Login Screen
// ---------------------------------------------------------------------------

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  /// When true, only supplier_hq accounts (L0) are allowed.
  bool _isHQMode = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String? _validateEmail(String value) {
    if (value.trim().isEmpty) return 'Email is required';
    final emailRx = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!emailRx.hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  Future<void> _signIn() async {
    final emailError = _validateEmail(_emailCtrl.text);
    final passwordError = _validatePassword(_passwordCtrl.text);

    if (emailError != null || passwordError != null) {
      setState(() => _errorMessage = emailError ?? passwordError);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      if (response.user == null) {
        setState(() => _errorMessage = 'Sign in failed. Please try again.');
        return;
      }

      // Refuse unconfirmed accounts. Mirrors the pilot app guard — without
      // it, anyone could sign up with a stranger's email and start operating
      // on the platform before the rightful owner clicks the verification link.
      if (response.user!.emailConfirmedAt == null) {
        await Supabase.instance.client.auth.signOut();
        setState(
          () => _errorMessage =
              'Please verify your email before signing in. Check your inbox for the confirmation link.',
        );
        return;
      }

      // Role + active-status validation
      final profile = await Supabase.instance.client
          .from('profiles')
          .select('role, is_active')
          .eq('id', response.user!.id)
          .maybeSingle();
      final role = profile?['role'] as String?;
      final isActive = profile?['is_active'] as bool? ?? true;

      if (role != 'supplier_hq' && role != 'supplier_agent') {
        await Supabase.instance.client.auth.signOut();
        setState(
          () => _errorMessage = 'Access denied. Not a supplier account.',
        );
        return;
      }

      if (_isHQMode && role != 'supplier_hq') {
        await Supabase.instance.client.auth.signOut();
        setState(
          () => _errorMessage = 'HQ Admin login requires an HQ owner account.',
        );
        return;
      }

      // L0 (HQ Admin) accounts must use the HQ Admin portal — not the agent login.
      if (!_isHQMode && role == 'supplier_hq') {
        await Supabase.instance.client.auth.signOut();
        setState(
          () => _errorMessage =
              'HQ Admin accounts must sign in via the HQ Admin portal. Tap the shield icon above.',
        );
        return;
      }

      if (!isActive) {
        await Supabase.instance.client.auth.signOut();
        setState(
          () => _errorMessage =
              'Your account has been suspended. Contact your HQ Administrator.',
        );
        return;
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

  Future<void> _showForgotPassword() async {
    final controller = TextEditingController(text: _emailCtrl.text.trim());
    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "Enter your account email. We'll send a reset link if it matches an Avira supplier account.",
              style: AppTypography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            DSInput(
              label: 'Email',
              hint: 'you@company.com',
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: const Icon(LucideIcons.mail),
            ),
          ],
        ),
        actions: [
          DSButton(
            label: 'Cancel',
            variant: ButtonVariant.secondary,
            size: ButtonSize.sm,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          DSButton(
            label: 'Send link',
            variant: ButtonVariant.primary,
            size: ButtonSize.sm,
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null || email.isEmpty) return;
    if (_validateEmail(email) != null) {
      setState(() => _errorMessage = 'Enter a valid email to receive a reset link.');
      return;
    }

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (!mounted) return;
      // Generic confirmation regardless of whether the email exists — avoids
      // leaking which addresses are registered (account-enumeration defence).
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'If that email is registered, a reset link has been sent.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not send reset link. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 1100;

    return Scaffold(
      backgroundColor: AppColors.base,
      body: Row(
        children: [
          // ── Left decorative panel (desktop only) ──────────────────────────
          if (isDesktop) const Expanded(flex: 5, child: _DecorativePanel()),

          // ── Right: login form ─────────────────────────────────────────────
          Expanded(
            flex: isDesktop ? 4 : 1,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                boxShadow: isDesktop
                    ? [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.18),
                          blurRadius: 48,
                          offset: const Offset(-8, 0),
                        ),
                      ]
                    : null,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xxxl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand mark + HQ toggle button
                        Stack(
                          alignment: Alignment.topRight,
                          children: [
                            _BrandMark(isHQMode: _isHQMode)
                                .animate()
                                .fadeIn(duration: 400.ms)
                                .slideY(begin: 0.1, end: 0, duration: 400.ms),
                            Tooltip(
                              message: _isHQMode
                                  ? 'Switch to Agent login'
                                  : 'HQ Admin login',
                              child: GestureDetector(
                                onTap: () => setState(() {
                                  _isHQMode = !_isHQMode;
                                  _errorMessage = null;
                                }),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeInOut,
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _isHQMode
                                        ? AppColors.accent
                                        : AppColors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _isHQMode
                                          ? AppColors.accent
                                          : AppColors.border,
                                    ),
                                    boxShadow: _isHQMode
                                        ? [
                                            BoxShadow(
                                              color: AppColors.accent
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    transitionBuilder: (child, anim) =>
                                        ScaleTransition(
                                          scale: anim,
                                          child: child,
                                        ),
                                    child: Icon(
                                      key: ValueKey(_isHQMode),
                                      _isHQMode
                                          ? LucideIcons.shieldCheck
                                          : LucideIcons.shield,
                                      size: 15,
                                      color: _isHQMode
                                          ? AppColors.onAccent
                                          : AppColors.inkMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),

                        // HQ mode banner
                        if (_isHQMode) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSubtle,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppColors.accent.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.shieldCheck,
                                  size: 13,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  'HQ Admin Login — Restricted Access',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        // Error banner
                        if (_errorMessage != null) ...[
                          DSAlertBanner(
                            message: _errorMessage!,
                            variant: AlertVariant.error,
                            onDismiss: () =>
                                setState(() => _errorMessage = null),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        // Email
                        DSInput(
                              label: 'Email address',
                              hint: _isHQMode
                                  ? 'hq@company.com'
                                  : 'supplier@example.com',
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              prefixIcon: const Icon(LucideIcons.mail),
                            )
                            .animate(delay: 100.ms)
                            .fadeIn(duration: 350.ms)
                            .slideY(begin: 0.08, end: 0, duration: 350.ms),
                        const SizedBox(height: AppSpacing.md),

                        // Password
                        DSInput(
                              label: 'Password',
                              hint: '••••••••',
                              controller: _passwordCtrl,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _signIn(),
                              prefixIcon: const Icon(LucideIcons.lock),
                              suffixIcon: GestureDetector(
                                onTap: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                child: Icon(
                                  _obscurePassword
                                      ? LucideIcons.eye
                                      : LucideIcons.eyeOff,
                                ),
                              ),
                            )
                            .animate(delay: 150.ms)
                            .fadeIn(duration: 350.ms)
                            .slideY(begin: 0.08, end: 0, duration: 350.ms),
                        const SizedBox(height: AppSpacing.xs),

                        // Forgot password
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _isLoading ? null : _showForgotPassword,
                            child: Text(
                              'Forgot password?',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // Sign in button
                        DSButton(
                              label: _isHQMode
                                  ? 'Sign in as HQ Admin'
                                  : 'Sign in to Avira',
                              variant: ButtonVariant.primary,
                              size: ButtonSize.lg,
                              isLoading: _isLoading,
                              onPressed: _isLoading ? null : _signIn,
                            )
                            .animate(delay: 200.ms)
                            .fadeIn(duration: 350.ms)
                            .slideY(begin: 0.08, end: 0, duration: 350.ms),

                        // HQ mode: link to register a new HQ company
                        if (_isHQMode) ...[
                          const SizedBox(height: AppSpacing.xl),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                child: Text('or', style: AppTypography.caption),
                              ),
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'New supplier?',
                                style: AppTypography.bodyMuted,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              GestureDetector(
                                onTap: () => context.go('/signup/hq'),
                                child: Text(
                                  'Register your HQ',
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Agent mode: link to agent signup
                        if (!_isHQMode) ...[
                          const SizedBox(height: AppSpacing.xl),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                child: Text('or', style: AppTypography.caption),
                              ),
                              const Expanded(
                                child: Divider(color: AppColors.border),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'New to Avira?',
                                style: AppTypography.bodyMuted,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              GestureDetector(
                                onTap: () => context.go('/signup'),
                                child: Text(
                                  'Create account',
                                  style: AppTypography.body.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Brand mark (right panel header)
// ---------------------------------------------------------------------------

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.isHQMode = false});
  final bool isHQMode;

  @override
  Widget build(BuildContext context) {
    return Column(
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
          isHQMode ? 'HQ Admin Portal' : 'Welcome back',
          style: AppTypography.display.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          isHQMode
              ? 'Sign in with your HQ owner credentials to access admin controls.'
              : 'Sign in to your supplier portal to manage orders and operations.',
          style: AppTypography.bodyMuted,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Decorative left panel — warm earthy loam
// ---------------------------------------------------------------------------

class _DecorativePanel extends StatelessWidget {
  const _DecorativePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.authPanel0,
            AppColors.authPanel1,
            AppColors.authPanel3,
            AppColors.accent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.3, 0.7, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Dot grid overlay
          Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),

          // Noise/grain texture effect via subtle circles
          Positioned.fill(child: CustomPaint(painter: _GlowOrbPainter())),

          // Content
          Padding(
            padding: const EdgeInsets.all(AppSpacing.giant),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 1),

                // Tagline
                Text(
                      'Fuel operations,\npowered by nature.',
                      style: AppTypography.display.copyWith(
                        color: AppColors.onDark,
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        letterSpacing: -0.5,
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 600.ms, delay: 200.ms)
                    .slideY(
                      begin: 0.1,
                      end: 0,
                      duration: 600.ms,
                      delay: 200.ms,
                    ),

                const SizedBox(height: AppSpacing.md),

                Text(
                  'Manage fuel requests, track orders, and grow\nyour network across 50+ airports worldwide.',
                  style: AppTypography.body.copyWith(
                    color: AppColors.onDark.withValues(alpha: 0.65),
                    height: 1.6,
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 350.ms),

                const SizedBox(height: AppSpacing.giant),

                // Stat cards row
                Row(
                  children: [
                    const _StatChip(
                          value: '50+',
                          label: 'Airports',
                          icon: LucideIcons.mapPin,
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 450.ms)
                        .slideX(
                          begin: -0.15,
                          end: 0,
                          duration: 500.ms,
                          delay: 450.ms,
                        ),
                    const SizedBox(width: AppSpacing.sm),
                    const _StatChip(
                          value: '£2.4M',
                          label: 'Monthly Volume',
                          icon: LucideIcons.trendingUp,
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 550.ms)
                        .slideX(
                          begin: -0.15,
                          end: 0,
                          duration: 500.ms,
                          delay: 550.ms,
                        ),
                    const SizedBox(width: AppSpacing.sm),
                    const _StatChip(
                          value: '99.7%',
                          label: 'Uptime',
                          icon: LucideIcons.shield,
                        )
                        .animate()
                        .fadeIn(duration: 500.ms, delay: 650.ms)
                        .slideX(
                          begin: -0.15,
                          end: 0,
                          duration: 500.ms,
                          delay: 650.ms,
                        ),
                  ],
                ),

                const SizedBox(height: AppSpacing.giant),

                // Feature list
                ...[
                  (
                    LucideIcons.zap,
                    'Real-time order management & status tracking',
                  ),
                  (
                    LucideIcons.shield,
                    'TrustAp escrow — funds secured until delivery',
                  ),
                  (
                    LucideIcons.barChart2,
                    'Revenue analytics & operational insights',
                  ),
                ].asMap().entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _FeatureLine(icon: e.value.$1, label: e.value.$2)
                        .animate()
                        .fadeIn(duration: 400.ms, delay: (700 + e.key * 80).ms),
                  ),
                ),

                const Spacer(flex: 2),

                // Footer
                Text(
                  '© 2025 Avira Aviation Ltd. All rights reserved.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.onDark.withValues(alpha: 0.35),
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

// ---------------------------------------------------------------------------
// Stat chip (floating card on dark panel)
// ---------------------------------------------------------------------------

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.onDark.withValues(alpha: 0.12),
            AppColors.onDark.withValues(alpha: 0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.onDark.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.sidebarDark.withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.onDark.withValues(alpha: 0.75)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.subheading.copyWith(
              color: AppColors.onDark,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            label,
            style: AppTypography.codeSmall.copyWith(
              color: AppColors.onDark.withValues(alpha: 0.55),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Feature line
// ---------------------------------------------------------------------------

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: AppColors.onDark.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 13,
            color: AppColors.onDark.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          label,
          style: AppTypography.body.copyWith(
            color: AppColors.onDark.withValues(alpha: 0.7),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Dot grid painter
// ---------------------------------------------------------------------------

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 28.0;
    const dotRadius = 0.8;
    final paint = Paint()
      ..color = AppColors.onDark.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final cols = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;

    for (int col = 0; col < cols; col++) {
      for (int row = 0; row < rows; row++) {
        canvas.drawCircle(
          Offset(col * spacing, row * spacing),
          dotRadius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Glow orb painter (atmospheric background blobs)
// ---------------------------------------------------------------------------

class _GlowOrbPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Top-right orb — accent navy glow
    paint.shader =
        RadialGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0.35),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.85, size.height * 0.15),
            radius: size.width * 0.38,
          ),
        );
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.15),
      size.width * 0.38,
      paint,
    );

    // Bottom-left orb — deep navy depth
    paint.shader =
        RadialGradient(
          colors: [
            AppColors.statusInProgress.withValues(alpha: 0.30),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.1, size.height * 0.82),
            radius: size.width * 0.32,
          ),
        );
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.82),
      size.width * 0.32,
      paint,
    );

    // Centre accent — subtle warm glow
    paint.shader =
        RadialGradient(
          colors: [
            AppColors.statusPending.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.5, size.height * 0.5),
            radius: size.width * 0.45,
          ),
        );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.5),
      size.width * 0.45,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
