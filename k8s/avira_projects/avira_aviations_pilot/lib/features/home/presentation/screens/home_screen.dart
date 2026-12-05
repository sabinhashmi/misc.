import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/core/services/payment_service.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/features/authentication/presentation/providers/auth_provider.dart';
import 'package:avira_aviations/features/notifications/data/providers/notification_provider.dart';
import 'package:avira_aviations/features/profile/data/providers/profile_provider.dart';

import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:avira_aviations/features/home/presentation/widgets/recent_order_card.dart';
import 'package:avira_aviations/features/home/presentation/widgets/request_fuel_card.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _onRefresh(WidgetRef ref) async {
    await Future.delayed(const Duration(milliseconds: 500));
    ref.invalidate(ordersStreamProvider);
    ref.invalidate(notificationsProvider);
    ref.invalidate(pilotProfileProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final fullName = (user?.userMetadata?['full_name'] as String?) ?? 'Pilot';
    final firstName = fullName.isNotEmpty ? fullName.split(' ').first : 'Pilot';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _onRefresh(ref),
          child: CustomScrollView(
            slivers: [
              // ── Hero Header ──────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _HeroHeader(firstName: firstName, fullName: fullName),
              ),

              // ── Resume in-flight payment (cold-start safety net) ─────────
              // If the pilot left mid-payment (TrustAp browser, killed app)
              // surface a banner so they can re-enter the awaiting flow
              // without rebuilding the whole order.
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                sliver: SliverToBoxAdapter(child: _ResumePaymentBanner()),
              ),

              // ── Request Fuel Card ────────────────────────────────────────
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                sliver: SliverToBoxAdapter(child: RequestFuelCard()),
              ),

              // ── Recent Orders ────────────────────────────────────────────
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                  0,
                ),
                sliver: SliverToBoxAdapter(child: _RecentOrdersSection()),
              ),

              // ── Notifications Preview ────────────────────────────────────
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                sliver: SliverToBoxAdapter(child: _NotificationsPreview()),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Hero Header ──────────────────────────────────────────────────────────────

class _HeroHeader extends ConsumerWidget {
  final String firstName;
  final String fullName;
  const _HeroHeader({required this.firstName, required this.fullName});

  static String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final profileAsync = ref.watch(pilotProfileProvider);

    final aircraftRegistration = profileAsync.maybeWhen(
      data: (profile) => profile?.aircraftRegistration,
      orElse: () => null,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xxxl,
        AppSpacing.md,
        AppSpacing.xl,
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
          bottomLeft: Radius.circular(AppRadius.modal),
          bottomRight: Radius.circular(AppRadius.modal),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar
              Semantics(
                label: 'Open profile',
                button: true,
                child: GestureDetector(
                  onTap: () => context.push(NavigationConstants.profile),
                  child: _UserAvatar(fullName: fullName),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),

              // Greeting text
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _timeGreeting(),
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxxs),
                    Text(
                      firstName,
                      style: AppTextStyles.h3.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                      ),
                    ),
                    if (aircraftRegistration != null &&
                        aircraftRegistration.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxxs),
                      Text(
                        aircraftRegistration,
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Action buttons
              Row(
                children: [
                  AppGlassButton(
                    icon: LucideIcons.bell,
                    onTap: () =>
                        context.push(NavigationConstants.notifications),
                    badgeCount: unreadCount,
                    semanticsLabel: 'Notifications',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── User Avatar ──────────────────────────────────────────────────────────────

/// Circular avatar that shows the user's network image (from profile.avatar_url
/// stored in auth metadata) or falls back to initials on a branded background.
class _UserAvatar extends ConsumerWidget {
  final String fullName;
  const _UserAvatar({required this.fullName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;

    final initials = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: ClipOval(
            child: avatarUrl != null && avatarUrl.isNotEmpty
                ? Image.network(
                    avatarUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (ctx, child, progress) => progress == null
                        ? child
                        : Container(color: AppColors.border),
                    errorBuilder: (ctx, err, st) =>
                        _InitialsAvatar(initials: initials),
                  )
                : _InitialsAvatar(initials: initials),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, curve: Curves.easeOut)
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          duration: 400.ms,
          curve: Curves.easeOutBack,
        );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initials;
  const _InitialsAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.brandTint,
      child: Center(
        child: Text(
          initials.isEmpty ? '?' : initials,
          style: AppTextStyles.label.copyWith(
            color: AppColors.brand,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ─── Recent Orders ─────────────────────────────────────────────────────────────

class _RecentOrdersSection extends ConsumerWidget {
  const _RecentOrdersSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersStreamProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Track Your Fuel',
              style: AppTextStyles.h3.copyWith(
                color: AppColors.ink,
                fontSize: 18,
              ),
            ),
            GestureDetector(
              onTap: () => context.go(NavigationConstants.orders),
              child: Text(
                'View all',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ordersAsync.when(
          data: (orders) {
            if (orders.isEmpty) {
              return const AppEmptyState(
                icon: LucideIcons.receipt,
                title: 'No recent orders',
                description:
                    'Request fuel from the Airports tab to get started',
              );
            }
            return Column(
              children: orders
                  .take(5)
                  .toList()
                  .asMap()
                  .entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: RecentOrderCard(order: entry.value)
                          .animate()
                          .fadeIn(
                            duration: AppMotion.medium,
                            delay: AppMotion.staggerDelay(entry.key),
                          )
                          .slideY(
                            begin: 0.1,
                            end: 0,
                            duration: AppMotion.medium,
                            delay: AppMotion.staggerDelay(entry.key),
                            curve: AppMotion.easeOut,
                          ),
                    ),
                  )
                  .toList(),
            );
          },
          loading: () => Column(
            children: List.generate(
              3,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: OrderCardSkeleton(),
              ),
            ),
          ),
          error: (_, _) => AppCard(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.alertCircle,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Unable to load orders',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton.outline(
                    text: 'Retry',
                    onPressed: () => ref.invalidate(ordersStreamProvider),
                    size: AppButtonSize.small,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Notifications Preview ────────────────────────────────────────────────────

class _NotificationsPreview extends ConsumerWidget {
  const _NotificationsPreview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    if (unreadCount == 0) return const SizedBox.shrink();

    final notificationsAsync = ref.watch(notificationsProvider);
    final firstTitle = notificationsAsync.maybeWhen(
      data: (list) =>
          list.isNotEmpty ? list.first.title : '$unreadCount new update(s)',
      orElse: () => '$unreadCount new update(s)',
    );

    return AppCard(
          onTap: () => context.push(NavigationConstants.notifications),
          padding: EdgeInsets.zero,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.warningLight,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.2),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(
                    width: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.warning,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(AppDimensions.radiusMd),
                        bottomLeft: Radius.circular(AppDimensions.radiusMd),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(
                          LucideIcons.bell,
                          color: AppColors.warning,
                          size: 24,
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: -4,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.warning,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$unreadCount',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          firstTitle,
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (unreadCount > 1)
                          Text(
                            '+${unreadCount - 1} more',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Icon(
                    LucideIcons.chevronRight,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.1,
          end: 0,
          duration: 300.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

// ─── Resume Payment Banner ────────────────────────────────────────────────────

class _ResumePaymentBanner extends ConsumerStatefulWidget {
  const _ResumePaymentBanner();

  @override
  ConsumerState<_ResumePaymentBanner> createState() =>
      _ResumePaymentBannerState();
}

class _ResumePaymentBannerState
    extends ConsumerState<_ResumePaymentBanner> {
  bool _resuming = false;

  Future<void> _resume(RecentOrder order) async {
    setState(() => _resuming = true);
    try {
      final paymentUrl = await PaymentService.createTransaction(order.id);
      if (!mounted) return;
      context.go(
        NavigationConstants.requestFuelAwaiting,
        extra: {
          'orderId': order.id,
          'referenceCode': order.referenceCode,
          'paymentUrl': paymentUrl,
          'supplierName': order.supplierName,
          'airportName': order.airportName,
          'airportCode': order.airportIata,
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not resume payment: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resuming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersStreamProvider);
    final pending = ordersAsync.maybeWhen(
      data: (orders) => orders
          .where((o) =>
              o.status == 'payment_pending' &&
              (o.trustapTransactionId?.isNotEmpty ?? false))
          .toList(),
      orElse: () => const <RecentOrder>[],
    );
    if (pending.isEmpty) return const SizedBox.shrink();

    final order = pending.first;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertTriangle,
              color: AppColors.warning, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Payment in progress',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )),
                Text('Order ${order.referenceCode} is awaiting payment.',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.inkMuted)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppButton.primary(
            text: _resuming ? '…' : 'Resume',
            onPressed: _resuming ? null : () => _resume(order),
            isLoading: _resuming,
          ),
        ],
      ),
    );
  }
}
