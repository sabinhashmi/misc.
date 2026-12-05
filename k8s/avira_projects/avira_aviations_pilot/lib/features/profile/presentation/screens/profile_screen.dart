import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/profile/data/providers/profile_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final isSigningOut = ref.watch(authNotifierProvider).isLoading;
    final profileAsync = ref.watch(pilotProfileProvider);
    final statsValue = ref.watch(pilotStatsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Column(
          children: [
            _ProfileHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeroBanner(profileAsync: profileAsync),
                    _StatsStrip(statsValue: statsValue),

                    const SizedBox(height: AppSpacing.lg),

                    const _SectionLabel('ACCOUNT'),
                    _SettingsCard(
                      children: [
                        _SettingsRow(
                          icon: LucideIcons.userCheck,
                          iconColor: AppColors.brand,
                          title: 'Edit Profile',
                          subtitle: 'Update your personal information',
                          onTap: () =>
                              context.push(NavigationConstants.editProfile),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.receipt,
                          iconColor: AppColors.brand,
                          title: 'Order History',
                          subtitle: 'View all your fuel requests',
                          onTap: () => context.go(NavigationConstants.orders),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.barChart2,
                          iconColor: AppColors.brand,
                          title: 'Analytics',
                          subtitle: 'Spend and fuel breakdown',
                          onTap: () =>
                              context.push(NavigationConstants.analytics),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.creditCard,
                          iconColor: AppColors.brand,
                          title: 'Payment Methods',
                          subtitle: 'Manage your payment options',
                          onTap: () => AppDialog.showAlert(
                            context: context,
                            title: 'Coming Soon',
                            content:
                                'Payment methods will be available in a future update.',
                          ),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.lock,
                          iconColor: AppColors.brand,
                          title: 'Change Password',
                          subtitle: 'Update your account password',
                          onTap: () =>
                              context.push(NavigationConstants.changePassword),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    const _SectionLabel('SUPPORT & LEGAL'),
                    _SettingsCard(
                      children: [
                        _SettingsRow(
                          icon: LucideIcons.info,
                          iconColor: AppColors.inkMuted,
                          title: 'About Us',
                          onTap: () => context.push(NavigationConstants.about),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.helpCircle,
                          iconColor: AppColors.inkMuted,
                          title: 'FAQ',
                          onTap: () => context.push(NavigationConstants.faq),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.mail,
                          iconColor: AppColors.inkMuted,
                          title: 'Contact Us',
                          onTap: () => context.push('/app/profile/contact'),
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: LucideIcons.shield,
                          iconColor: AppColors.inkMuted,
                          title: 'Privacy Policy',
                          onTap: () =>
                              context.push(NavigationConstants.privacy),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: AppButton.destructive(
                        text: 'Sign Out',
                        isLoading: isSigningOut,
                        onPressed: isSigningOut
                            ? null
                            : () => _showLogoutDialog(context),
                        isFullWidth: true,
                      ),
                    ),

                    // const SizedBox(height: AppSpacing.sm),
                    // Padding(
                    //   padding: const EdgeInsets.symmetric(
                    //     horizontal: AppSpacing.md,
                    //   ),
                    //   child: AppButton.outline(
                    //     text: 'Delete Account',
                    //     onPressed: () =>
                    //         context.push(NavigationConstants.deleteAccount),
                    //     isFullWidth: true,
                    //   ),
                    // ),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Text(
                        'Avira Aviation v1.0.0',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.inkSubtle,
                        ),
                      ),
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

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
        ),
        backgroundColor: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.errorTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.logOut,
                  color: AppColors.error,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Sign Out',
                style: AppTextStyles.h3.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Are you sure you want to sign out of your account?',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.inkMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton.destructive(
                text: 'Sign Out',
                isFullWidth: true,
                size: AppButtonSize.large,
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await ref.read(authNotifierProvider.notifier).signOut();
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton.outline(
                text: 'Cancel',
                isFullWidth: true,
                size: AppButtonSize.large,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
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
      child: const Row(
        children: [
          SizedBox(width: 48), // Balance for symmetry
          Expanded(
            child: Text(
              'Profile',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: 48),
        ],
      ),
    );
  }
}

// ─── Hero Banner ──────────────────────────────────────────────────────────────

class _HeroBanner extends StatelessWidget {
  final AsyncValue<PilotProfile?> profileAsync;
  const _HeroBanner({required this.profileAsync});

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
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: profileAsync.when(
        data: (profile) => _HeroContent(profile: profile),
        loading: () => const _HeroSkeleton(),
        error: (_, _) => const _HeroContent(profile: null),
      ),
    );
  }
}

class _HeroContent extends StatelessWidget {
  final PilotProfile? profile;
  const _HeroContent({required this.profile});

  String _formatMemberSince(DateTime? date) {
    if (date == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return 'Since ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName ?? 'Pilot';
    final avatarUrl = profile?.avatarUrl;
    final memberSince = _formatMemberSince(profile?.memberSince);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.borderStrong, width: 2),
                  ),
                  child: AviationAvatar(
                    imageUrl: avatarUrl,
                    fallbackText: name,
                    size: 72,
                    backgroundColor: AppColors.brand,
                    textColor: Colors.white,
                  ),
                ),
                Positioned(
                  right: 3,
                  bottom: 3,
                  child: Container(
                    width: AppIconSize.md,
                    height: AppIconSize.md,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTextStyles.h2.copyWith(color: AppColors.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        _PilotBadge(),
                        if (memberSince.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: const BoxDecoration(
                              color: AppColors.inkSubtle,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              memberSince,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.inkMuted,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            GestureDetector(
              onTap: () => context.push(NavigationConstants.editProfile),
              child: Container(
                width: AppSpacing.xl,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.surfaceDim,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  LucideIcons.pencil,
                  color: AppColors.inkSecondary,
                  size: 15,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PilotBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppDimensions.radiusXs),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            LucideIcons.plane,
            size: AppIconSize.xs,
            color: AppColors.accent,
          ),
          const SizedBox(width: 3),
          Text(
            'PILOT',
            style: AppTextStyles.label.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppSkeleton(width: 72, height: 72, borderRadius: 36),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeleton(
                    width: 160,
                    height: 20,
                    borderRadius: AppDimensions.radiusSm,
                  ),
                  SizedBox(height: 8),
                  AppSkeleton(
                    width: 90,
                    height: 22,
                    borderRadius: AppDimensions.radiusSm,
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        AppSkeleton(
          width: double.infinity,
          height: 52,
          borderRadius: AppDimensions.radiusMd,
        ),
      ],
    );
  }
}

class _StatsStrip extends StatelessWidget {
  final AsyncValue<PilotStats> statsValue;
  const _StatsStrip({required this.statsValue});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: statsValue.when(
        data: (stats) => _StatsContent(stats: stats),
        loading: () => const _StatsLoadingSkeleton(),
        error: (_, _) => const _StatsContent(
          stats: PilotStats(
            totalSpend: 0,
            orderCount: 0,
            uniqueAirports: 0,
            completedOrders: 0,
          ),
        ),
      ),
    );
  }
}

class _StatsContent extends StatelessWidget {
  final PilotStats stats;
  const _StatsContent({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          _StatItem(
            label: 'Total Spend',
            value: stats.totalSpendLabel,
            icon: LucideIcons.creditCard,
            iconColor: AppColors.accent,
          ),
          _StatDivider(),
          _StatItem(
            label: 'Orders',
            value: stats.orderCountLabel,
            icon: LucideIcons.receipt,
            iconColor: AppColors.brand,
          ),
          _StatDivider(),
          _StatItem(
            label: 'Airports',
            value: stats.uniqueAirportsLabel,
            icon: LucideIcons.planeLanding,
            iconColor: AppColors.accent,
          ),
        ],
      ),
    );
  }
}

class _StatsLoadingSkeleton extends StatelessWidget {
  const _StatsLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: List.generate(3, (i) {
          return const Expanded(
            child: Column(
              children: [
                AppSkeleton(width: 28, height: 28, borderRadius: 14),
                SizedBox(height: 6),
                AppSkeleton(
                  width: 44,
                  height: 18,
                  borderRadius: AppDimensions.radiusSm,
                ),
                SizedBox(height: 4),
                AppSkeleton(width: 56, height: 10, borderRadius: 4),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            style: AppTextStyles.h3.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxxs),
          Text(
            label.toUpperCase(),
            style: AppTextStyles.caption.copyWith(
              letterSpacing: 0.8,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 44, color: AppColors.border);
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(
        text,
        style: AppTextStyles.label.copyWith(
          color: AppColors.inkMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Icon(icon, color: iconColor, size: 17),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: AppColors.inkSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 64),
      child: Divider(height: 1, color: AppColors.border),
    );
  }
}
