import 'dart:developer' as developer;
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'package:avira_aviations/features/profile/data/providers/profile_provider.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseController = TextEditingController();
  final _aircraftController = TextEditingController();
  final _baseAirportController = TextEditingController();
  final _experienceController = TextEditingController();

  bool _isSaving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initFromUser();
    });
  }

  Future<void> _initFromUser() async {
    if (_initialized) return;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    // Immediate init from auth metadata (name/phone are reliable here).
    final meta = user.userMetadata ?? {};
    _nameController.text = meta['full_name'] as String? ?? '';
    _phoneController.text = meta['phone'] as String? ?? '';
    _initialized = true;

    // Load aviation fields from pilot_profiles (DB is source of truth).
    try {
      final profile = await ref.read(pilotProfileProvider.future);
      if (profile != null && mounted) {
        setState(() {
          if ((profile.licenseNumber ?? '').isNotEmpty) {
            _licenseController.text = profile.licenseNumber!;
          }
          if ((profile.aircraftType ?? '').isNotEmpty) {
            _aircraftController.text = profile.aircraftType!;
          }
          if ((profile.homeAirportIata ?? '').isNotEmpty) {
            _baseAirportController.text = profile.homeAirportIata!;
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _licenseController.dispose();
    _aircraftController.dispose();
    _baseAirportController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      final name = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final license = _licenseController.text.trim();
      final aircraft = _aircraftController.text.trim();
      final baseAirport = _baseAirportController.text.trim();

      // Keep auth metadata in sync for name/phone.
      await client.auth.updateUser(
        UserAttributes(data: {'full_name': name, 'phone': phone}),
      );
      // Write personal fields to profiles table.
      await client
          .from('profiles')
          .update({'full_name': name, 'phone': phone.isEmpty ? null : phone})
          .eq('id', user.id);
      // Write aviation credentials to pilot_profiles table.
      await client
          .from('pilot_profiles')
          .update({
            'license_number': license.isEmpty ? null : license,
            'aircraft_type': aircraft.isEmpty ? null : aircraft,
            'home_airport_iata': baseAirport.isEmpty
                ? null
                : baseAirport.toUpperCase(),
          })
          .eq('id', user.id);

      if (mounted) {
        // Refresh profile so the profile screen shows updated values.
        ref.invalidate(pilotProfileProvider);
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e, st) {
      developer.log('Failed to save profile', error: e, stackTrace: st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save profile. Please try again.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final fullName = _nameController.text.isNotEmpty
        ? _nameController.text
        : (user?.userMetadata?['full_name'] as String? ?? '');

    return Column(
      children: [
        AviAppBar(
          title: 'Edit Profile',
          actions: [
            TextButton(
              onPressed: _isSaving ? null : _saveProfile,
              child: Text(
                _isSaving ? 'Saving…' : 'Save',
                style: AppTextStyles.button.copyWith(
                  color: _isSaving
                      ? Colors.white.withValues(alpha: 0.4)
                      : Colors.white,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AvatarHeader(fullName: fullName, context: context),
                  const SizedBox(height: AppSpacing.lg),

                  // ── Personal Information ──────────────────────────
                  _FormSection(
                    title: 'Personal Information',
                    subtitle: 'Your basic account details',
                    icon: LucideIcons.user,
                    children: [
                      AppInputField(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        prefixIcon: const Icon(LucideIcons.badgeCheck),
                        validator: (v) =>
                            v?.isEmpty ?? true ? 'Full name is required' : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppInputField(
                        controller: _phoneController,
                        label: 'Phone Number',
                        hint: '+44 7700 900000',
                        prefixIcon: const Icon(LucideIcons.phone),
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // ── Aviation Details ──────────────────────────────
                  _FormSection(
                    title: 'Aviation Details',
                    subtitle: 'Your professional credentials',
                    icon: LucideIcons.plane,
                    children: [
                      AppInputField(
                        controller: _licenseController,
                        label: 'License Number',
                        hint: 'e.g. PPL/A-GB-12345',
                        prefixIcon: const Icon(LucideIcons.badgeCheck),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppInputField(
                        controller: _aircraftController,
                        label: 'Aircraft Type Rating',
                        hint: 'e.g. Boeing 737, Airbus A320',
                        prefixIcon: const Icon(LucideIcons.plane),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppInputField(
                        controller: _baseAirportController,
                        label: 'Base Airport',
                        hint: 'e.g. LHR, LGW',
                        prefixIcon: const Icon(LucideIcons.building2),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // AppInputField(
                      //   controller: _experienceController,
                      //   label: 'Flight Experience',
                      //   hint: 'e.g. 3,500 hours',
                      //   prefixIcon: const Icon(
                      //     LucideIcons.award,
                      //   ),
                      // ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // ── Danger Zone ───────────────────────────────────
                  _DangerZone(onDelete: _showDeleteAccountDialog),

                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Text(
          'Delete Account',
          style: AppTextStyles.h3.copyWith(color: AppColors.error),
        ),
        content: Text(
          'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently lost.',
          style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text('Cancel'),
          ),
          AppButton.destructive(
            text: 'Delete',
            onPressed: () {
              context.pop();
              context.go(NavigationConstants.deleteAccount);
            },
          ),
        ],
      ),
    );
  }
}

// ─── Avatar Header ────────────────────────────────────────────────────────────

class _AvatarHeader extends StatelessWidget {
  final String fullName;
  final BuildContext context;
  const _AvatarHeader({required this.fullName, required this.context});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderStrong, width: 2),
                ),
                child: AviationAvatar(
                  imageUrl: null,
                  fallbackText: fullName.isNotEmpty ? fullName : 'Pilot',
                  size: 80,
                  backgroundColor: AppColors.brand,
                  textColor: Colors.white,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Photo upload coming soon'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                    child: const Icon(
                      LucideIcons.camera,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            fullName.isNotEmpty ? fullName : 'Pilot',
            style: AppTextStyles.h3.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Tap the camera icon to change photo',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.inkMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Form Section ─────────────────────────────────────────────────────────────

class _FormSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;

  const _FormSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(icon, size: 15, color: AppColors.brand),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.h3.copyWith(fontSize: 14)),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Fields card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Danger Zone ─────────────────────────────────────────────────────────────

class _DangerZone extends StatelessWidget {
  final VoidCallback onDelete;
  const _DangerZone({required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.errorTint,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  LucideIcons.alertTriangle,
                  color: AppColors.error,
                  size: 15,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Danger Zone',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Permanently delete your account and all associated data. This action cannot be undone.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.error.withValues(alpha: 0.65),
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.destructive(
              text: 'Delete Account',
              onPressed: onDelete,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}
