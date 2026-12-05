import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';

// ---------------------------------------------------------------------------
// HQ Signup Screen
// ---------------------------------------------------------------------------
// This screen creates a brand-new supplier HQ company + its admin (L0) account.
// Flow:
//   1. Call create_supplier_hq() RPC  →  get {hq_id, access_token}
//   2. Call auth.signUp()             →  creates supplier_hq user
//   3. Show success + access_token    →  admin shares token with their agents
// ---------------------------------------------------------------------------

class HQSignupScreen extends ConsumerStatefulWidget {
  const HQSignupScreen({super.key});

  @override
  ConsumerState<HQSignupScreen> createState() => _HQSignupScreenState();
}

class _HQSignupScreenState extends ConsumerState<HQSignupScreen> {
  // Company fields
  final _companyNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _registrationCtrl = TextEditingController();

  // Admin account fields (the admin email is also the company contact email)
  final _adminNameCtrl = TextEditingController();
  final _adminEmailCtrl = TextEditingController();
  final _adminPasswordCtrl = TextEditingController();
  final _adminConfirmCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _accessToken; // Set on success — shown to the user

  // Field-level errors
  String? _companyNameError;
  String? _adminNameError;
  String? _adminEmailError;
  String? _adminPasswordError;
  String? _adminConfirmError;

  @override
  void dispose() {
    _companyNameCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _websiteCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    _registrationCtrl.dispose();
    _adminNameCtrl.dispose();
    _adminEmailCtrl.dispose();
    _adminPasswordCtrl.dispose();
    _adminConfirmCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    final emailRx = RegExp(r'^[^@]+@[^@]+\.[^@]+$');

    final companyNameError = _companyNameCtrl.text.trim().isEmpty
        ? 'Company name is required'
        : null;
    final adminNameError = _adminNameCtrl.text.trim().isEmpty
        ? 'Your name is required'
        : null;
    final adminEmailError = _adminEmailCtrl.text.trim().isEmpty
        ? 'Email is required'
        : !emailRx.hasMatch(_adminEmailCtrl.text.trim())
        ? 'Enter a valid email'
        : null;
    final adminPasswordError = _adminPasswordCtrl.text.length < 8
        ? 'Password must be at least 8 characters'
        : null;
    final adminConfirmError = _adminConfirmCtrl.text != _adminPasswordCtrl.text
        ? 'Passwords do not match'
        : null;

    setState(() {
      _companyNameError = companyNameError;
      _adminNameError = adminNameError;
      _adminEmailError = adminEmailError;
      _adminPasswordError = adminPasswordError;
      _adminConfirmError = adminConfirmError;
    });

    return companyNameError == null &&
        adminNameError == null &&
        adminEmailError == null &&
        adminPasswordError == null &&
        adminConfirmError == null;
  }

  Future<void> _register() async {
    if (!_validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Step 1: Create the auth account. The handle_new_user trigger creates
      // the profiles row with role='supplier_hq' and hq_profile_id=NULL.
      final response = await Supabase.instance.client.auth.signUp(
        email: _adminEmailCtrl.text.trim(),
        password: _adminPasswordCtrl.text,
        data: {'full_name': _adminNameCtrl.text.trim(), 'role': 'supplier_hq'},
      );

      if (response.user == null) {
        throw Exception('Account creation failed. Please try again.');
      }

      // Email confirmation is required — user must verify before HQ setup.
      if (response.session == null) {
        throw Exception(
          'Check your email to verify your address, then sign in to complete your HQ setup.',
        );
      }

      // Step 2: Create the HQ record now that the session is active.
      // The RPC sets owner_profile_id = auth.uid() and links profiles.hq_profile_id.
      final rpcResult = await Supabase.instance.client.rpc(
        'create_supplier_hq',
        params: {
          'p_company_name': _companyNameCtrl.text.trim(),
          'p_contact_email': _adminEmailCtrl.text.trim(),
          if (_contactPhoneCtrl.text.trim().isNotEmpty)
            'p_contact_phone': _contactPhoneCtrl.text.trim(),
          if (_websiteCtrl.text.trim().isNotEmpty)
            'p_website': _websiteCtrl.text.trim(),
          if (_cityCtrl.text.trim().isNotEmpty) 'p_city': _cityCtrl.text.trim(),
          if (_countryCtrl.text.trim().isNotEmpty)
            'p_country': _countryCtrl.text.trim(),
          if (_registrationCtrl.text.trim().isNotEmpty)
            'p_registration_number': _registrationCtrl.text.trim(),
        },
      );

      final token = rpcResult['access_token'] as String;

      if (mounted) {
        setState(() => _accessToken = token);
      }
    } on AuthException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(
        () => _errorMessage = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;

    if (_accessToken != null) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        body: SingleChildScrollView(
          child: Center(
            child: _SuccessView(
              companyName: _companyNameCtrl.text.trim(),
              accessToken: _accessToken!,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.base,
      body: Row(
        children: [
          if (isDesktop) const Expanded(flex: 5, child: _HQPanel()),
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
                    constraints: const BoxConstraints(maxWidth: 440),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Brand + heading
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
                  'Register your company',
                  style: AppTypography.display.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Create a new supplier HQ on Avira. Your admin account and an agent access token will be generated.',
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

        // ── Company Information ─────────────────────────────────────────
        const _SectionHeader(
          label: 'COMPANY INFORMATION',
          icon: LucideIcons.building2,
        ).animate(delay: 60.ms).fadeIn(duration: 300.ms),

        const SizedBox(height: AppSpacing.md),

        DSInput(
          label: 'Company Name *',
          hint: 'e.g. Acme Aviation Fuels Ltd',
          controller: _companyNameCtrl,
          textInputAction: TextInputAction.next,
          prefixIcon: const Icon(LucideIcons.building2),
          error: _companyNameError,
          onChanged: (_) => setState(() => _companyNameError = null),
        ).animate(delay: 80.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.md),

        Row(
          children: [
            Expanded(
              child: DSInput(
                label: 'Phone',
                hint: '+44 20 1234 5678',
                controller: _contactPhoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(LucideIcons.phone),
              ).animate(delay: 120.ms).fadeIn(duration: 300.ms),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: DSInput(
                label: 'Website',
                hint: 'https://...',
                controller: _websiteCtrl,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(LucideIcons.globe),
              ).animate(delay: 130.ms).fadeIn(duration: 300.ms),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        Row(
          children: [
            Expanded(
              child: DSInput(
                label: 'Headquarters City',
                hint: 'London',
                controller: _cityCtrl,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(LucideIcons.mapPin),
              ).animate(delay: 140.ms).fadeIn(duration: 300.ms),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: DSInput(
                label: 'Country',
                hint: 'United Kingdom',
                controller: _countryCtrl,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(LucideIcons.flag),
              ).animate(delay: 150.ms).fadeIn(duration: 300.ms),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        DSInput(
          label: 'Registration Number',
          hint: 'e.g. GB12345678 (optional)',
          controller: _registrationCtrl,
          textInputAction: TextInputAction.next,
          prefixIcon: const Icon(LucideIcons.fileText),
        ).animate(delay: 160.ms).fadeIn(duration: 300.ms),

        const SizedBox(height: AppSpacing.xxl),

        // ── Admin Account ───────────────────────────────────────────────
        const _SectionHeader(
          label: 'ADMIN ACCOUNT',
          icon: LucideIcons.shieldCheck,
        ).animate(delay: 170.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'This email is used for your login and for payment notifications.',
          style: AppTypography.caption.copyWith(color: AppColors.inkSubtle),
        ).animate(delay: 175.ms).fadeIn(duration: 300.ms),

        const SizedBox(height: AppSpacing.md),

        DSInput(
          label: 'Your Full Name *',
          hint: 'Jane Smith',
          controller: _adminNameCtrl,
          textInputAction: TextInputAction.next,
          prefixIcon: const Icon(LucideIcons.user),
          error: _adminNameError,
          onChanged: (_) => setState(() => _adminNameError = null),
        ).animate(delay: 190.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.md),

        DSInput(
          label: 'Email Address *',
          hint: 'you@yourcompany.com',
          controller: _adminEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          prefixIcon: const Icon(LucideIcons.mail),
          error: _adminEmailError,
          onChanged: (_) => setState(() => _adminEmailError = null),
        ).animate(delay: 210.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.md),

        DSInput(
          label: 'Password *',
          hint: 'At least 8 characters',
          controller: _adminPasswordCtrl,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          prefixIcon: const Icon(LucideIcons.lock),
          error: _adminPasswordError,
          suffixIcon: GestureDetector(
            onTap: () => setState(() => _obscurePassword = !_obscurePassword),
            child: Icon(
              _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
            ),
          ),
          onChanged: (_) => setState(() => _adminPasswordError = null),
        ).animate(delay: 230.ms).fadeIn(duration: 300.ms),
        const SizedBox(height: AppSpacing.md),

        DSInput(
          label: 'Confirm Password *',
          hint: '••••••••',
          controller: _adminConfirmCtrl,
          obscureText: _obscureConfirm,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _register(),
          prefixIcon: const Icon(LucideIcons.lock),
          error: _adminConfirmError,
          suffixIcon: GestureDetector(
            onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
            child: Icon(_obscureConfirm ? LucideIcons.eye : LucideIcons.eyeOff),
          ),
          onChanged: (_) => setState(() => _adminConfirmError = null),
        ).animate(delay: 250.ms).fadeIn(duration: 300.ms),

        const SizedBox(height: AppSpacing.xxl),

        DSButton(
          label: 'Register HQ',
          variant: ButtonVariant.primary,
          size: ButtonSize.lg,
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _register,
        ).animate(delay: 270.ms).fadeIn(duration: 300.ms),

        const SizedBox(height: AppSpacing.xl),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Already registered?', style: AppTypography.bodyMuted),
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
// Success view — shows the access token prominently
// ---------------------------------------------------------------------------

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.companyName, required this.accessToken});

  final String companyName;
  final String accessToken;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Check icon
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
                LucideIcons.checkCircle2,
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
              companyName,
              style: AppTypography.heading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your HQ account is ready. Check your email to verify your address.',
              style: AppTypography.bodyMuted,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: AppSpacing.xxl),
            const Divider(color: AppColors.border),
            const SizedBox(height: AppSpacing.xl),

            // Access token card
            DSCard(
              variant: CardVariant.colored,
              accentColor: AppColors.accent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.keyRound,
                        size: 16,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'Agent Access Token',
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Share this token with your staff. Agents will need it when creating their accounts.',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Token display + copy button
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            accessToken,
                            style: AppTypography.code.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: accessToken));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Access token copied to clipboard',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.accentSubtle,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              LucideIcons.copy,
                              size: 16,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.alertTriangle,
                        size: 12,
                        color: AppColors.statusPending,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Keep this safe. You can retrieve it from Settings after signing in.',
                          style: AppTypography.codeSmall.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            SizedBox(
              width: double.infinity,
              child: DSButton(
                label: 'Sign in to your HQ account',
                variant: ButtonVariant.primary,
                size: ButtonSize.lg,
                icon: const Icon(LucideIcons.arrowRight),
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
// Decorative left panel
// ---------------------------------------------------------------------------

class _HQPanel extends StatelessWidget {
  const _HQPanel();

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
          Positioned.fill(child: CustomPaint(painter: _DotPainter())),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.giant),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Text(
                      'Join the Avira\nfuel network.',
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
                  'Register your company and start receiving fuel\norders from pilots across 50+ airports.',
                  style: AppTypography.body.copyWith(
                    color: AppColors.onDark.withValues(alpha: 0.6),
                    height: 1.6,
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 350.ms),
                const SizedBox(height: AppSpacing.giant),
                ...[
                  (LucideIcons.building2, 'Create your company profile'),
                  (
                    LucideIcons.keyRound,
                    'Get a unique access token for your agents',
                  ),
                  (
                    LucideIcons.users,
                    'Invite your operations staff as agents (L1)',
                  ),
                  (
                    LucideIcons.fuel,
                    'Start receiving and fulfilling fuel orders',
                  ),
                ].asMap().entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child:
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Icon(
                                e.value.$1,
                                size: 14,
                                color: AppColors.onDark.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              e.value.$2,
                              style: AppTypography.body.copyWith(
                                color: AppColors.onDark.withValues(alpha: 0.7),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ).animate().fadeIn(
                          duration: 400.ms,
                          delay: (400 + e.key * 80).ms,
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

// ---------------------------------------------------------------------------
// Section header
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.inkSubtle),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.codeSmall.copyWith(
            color: AppColors.inkSubtle,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const Expanded(child: Divider(color: AppColors.border, height: 1)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Dot grid painter (decorative)
// ---------------------------------------------------------------------------

class _DotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 28.0;
    final paint = Paint()
      ..color = AppColors.onDark.withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;
    final cols = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;
    for (int c = 0; c < cols; c++) {
      for (int r = 0; r < rows; r++) {
        canvas.drawCircle(Offset(c * spacing, r * spacing), 0.75, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
