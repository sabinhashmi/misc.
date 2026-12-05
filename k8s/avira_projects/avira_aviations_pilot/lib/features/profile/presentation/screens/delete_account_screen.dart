import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _confirmationController = TextEditingController();
  bool _isConfirmationValid = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _confirmationController.addListener(_validateConfirmation);
  }

  @override
  void dispose() {
    _confirmationController.dispose();
    super.dispose();
  }

  void _validateConfirmation() {
    setState(() {
      _isConfirmationValid = _confirmationController.text == 'DELETE';
    });
  }

  Future<void> _deleteAccount() async {
    if (!_isConfirmationValid) return;
    setState(() => _isDeleting = true);
    // Real account deletion requires the Supabase service role key, which
    // never lives in the client. The payment server is the only component
    // permitted to call auth.admin.deleteUser. This screen invokes a
    // backend endpoint (to be wired alongside Apple App Store sign-off)
    // — until then we surface a transparent "not yet enabled" message
    // rather than fake success, which would mislead the pilot into
    // thinking the account is gone when it is still live.
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Account deletion is not yet enabled. Contact support to remove your account.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Column(
          children: [
            _DeleteAccountHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Warning Banner
                    _buildWarningBanner(),

                    // What Gets Deleted
                    _buildWhatGetsDeleted(),

                    // Confirmation Input
                    _buildConfirmationSection(),

                    // Action Buttons
                    _buildActionButtons(),

                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.coralTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.alertTriangle,
                color: AppColors.coral,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Warning',
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This action is permanent and cannot be undone. All your data including orders, profile info, and payment history will be permanently deleted.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatGetsDeleted() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'What gets deleted',
              style: AppTextStyles.subheading.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          _buildDeleteRow(LucideIcons.user, 'Your profile and account info'),
          _buildDeleteRow(LucideIcons.receipt, 'All your fuel order history'),
          _buildDeleteRow(LucideIcons.bell, 'All notifications'),
        ],
      ),
    );
  }

  Widget _buildDeleteRow(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        children: [
          Icon(icon, color: AppColors.inkMuted, size: 16),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Type DELETE to confirm',
            style: AppTextStyles.body.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          AppInputField(
            controller: _confirmationController,
            hint: 'Type DELETE here',
            useFloatingLabel: false,
          ),
          const SizedBox(height: 8),
          if (_isConfirmationValid)
            Row(
              children: [
                const Icon(
                  LucideIcons.checkCircle,
                  size: 16,
                  color: AppColors.success,
                ),
                const SizedBox(width: 6),
                Text(
                  'Confirmed',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        children: [
          AppButton.destructive(
            text: 'Delete Account',
            isLoading: _isDeleting,
            onPressed: _isConfirmationValid ? _deleteAccount : null,
            isFullWidth: true,
            size: AppButtonSize.large,
          ),
          const SizedBox(height: 12),
          AppButton.text(
            text: 'Cancel',
            onPressed: () => context.pop(),
            isFullWidth: true,
            size: AppButtonSize.large,
          ),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _DeleteAccountHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(
        top: topPadding + AppSpacing.md,
        left: AppSpacing.md,
        right: AppSpacing.md,
        bottom: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandGradientStart, AppColors.brandGradientEnd],
        ),
        image: DecorationImage(
          image: AssetImage('assets/images/app_bar_background-566ec7.png'),
          fit: BoxFit.cover,
          opacity: 0.15,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppDimensions.radiusXl),
          bottomRight: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      child: Row(
        children: [
          AppGlassButton(
            icon: LucideIcons.arrowLeft,
            onTap: () => context.pop(),
            semanticsLabel: 'Back',
          ),
          const Expanded(
            child: Text(
              'Delete Account',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
