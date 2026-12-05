// ignore_for_file: lines_longer_than_80_chars

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/models/models.dart'
    hide ActivityEvent, ActivityEventType;
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';
import 'package:avira_aviations_suppliers/core/utils/time_utils.dart';

// =============================================================================
// Helpers
// =============================================================================

String _breakpoint(double width) {
  if (width >= 1200) return 'desktop';
  if (width >= 768) return 'tablet';
  return 'mobile';
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

final _gbp = NumberFormat('#,##0', 'en_GB');
final _dateF = DateFormat('EEEE, d MMMM');

ActivityEvent _toFeedEvent(StatusHistoryEntry entry) {
  final (IconData icon, Color color) = switch (entry.status) {
    OrderStatus.completed => (
      LucideIcons.checkCircle2,
      AppColors.statusCompleted,
    ),
    OrderStatus.cancelled ||
    OrderStatus.rejected => (LucideIcons.xCircle, AppColors.statusCancelled),
    OrderStatus.inProgress ||
    OrderStatus.accepted => (LucideIcons.loader, AppColors.statusInProgress),
    OrderStatus.paymentHeld ||
    OrderStatus.paymentPending => (LucideIcons.banknote, AppColors.purple),
    OrderStatus.infoRequested => (
      LucideIcons.alertTriangle,
      AppColors.statusWarning,
    ),
    _ => (LucideIcons.refreshCw, AppColors.statusPending),
  };

  return ActivityEvent(
    icon: icon,
    iconColor: color,
    title: 'Status changed to ${entry.status.label}',
    subtitle: entry.note,
    timestamp: timeAgo(entry.timestamp),
  );
}

// =============================================================================
// DashboardScreen
// =============================================================================

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.base,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bp = _breakpoint(constraints.maxWidth);
          return _DashboardBody(breakpoint: bp);
        },
      ),
    );
  }
}

// =============================================================================
// Dashboard body
// =============================================================================

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.breakpoint});
  final String breakpoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kpisAsync = ref.watch(dashboardKpisProvider);
    final ordersAsync = ref.watch(ordersProvider);
    final activityAsync = ref.watch(activityFeedProvider);
    final dismissedBanners = ref.watch(alertBannerDismissedProvider);
    final kpis =
        kpisAsync.whenOrNull(data: (v) => v) ??
        const DashboardKpis(
          awaitingPaymentOrders: 0,
          needsActionOrders: 0,
          inProgressOrders: 0,
          completedToday: 0,
          revenueToday: 0.0,
          pendingTrend: 0.0,
          inProgressTrend: 0.0,
          completedTrend: 0.0,
          revenueTrend: 0.0,
        );

    return CustomScrollView(
      slivers: [
        // Alert banners — each keyed by ID so they dismiss independently
        if (!dismissedBanners.contains('needs-action') &&
            kpis.needsActionOrders > 0)
          SliverToBoxAdapter(
            child: DSAlertBanner(
              message:
                  'You have ${kpis.needsActionOrders} order${kpis.needsActionOrders == 1 ? '' : 's'} that need${kpis.needsActionOrders == 1 ? 's' : ''} action.',
              variant: AlertVariant.warning,
              actionLabel: 'Review Now',
              onAction: () => context.go('/orders'),
              onDismiss: () =>
                  ref.read(alertBannerDismissedProvider.notifier).state = {
                    ...dismissedBanners,
                    'needs-action',
                  },
            ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2, end: 0),
          ),
        if (!dismissedBanners.contains('awaiting-payment') &&
            kpis.awaitingPaymentOrders > 0)
          SliverToBoxAdapter(
            child:
                DSAlertBanner(
                      message:
                          'You have ${kpis.awaitingPaymentOrders} order${kpis.awaitingPaymentOrders == 1 ? '' : 's'} awaiting payment.',
                      variant: AlertVariant.info,
                      actionLabel: 'View Orders',
                      onAction: () => context.go('/orders'),
                      onDismiss: () =>
                          ref
                              .read(alertBannerDismissedProvider.notifier)
                              .state = {
                            ...dismissedBanners,
                            'awaiting-payment',
                          },
                    )
                    .animate()
                    .slideY(
                      begin: -1,
                      end: 0,
                      duration: 280.ms,
                      curve: Curves.easeOutCubic,
                    )
                    .fadeIn(duration: 200.ms),
          ),

        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Page header with greeting
              _buildHeader(context)
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms),

              const SizedBox(height: AppSpacing.xxl),

              // Needs Action section (supplier_notified orders)
              // Includes its own bottom spacing when visible
              _NeedsActionSection(ordersAsync: ordersAsync)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 60.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 60.ms),

              // Getting started — shown when no orders yet
              _GettingStartedSection(ordersAsync: ordersAsync)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 80.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 80.ms),

              // KPI strip
              _KpiStrip(kpisAsync: kpisAsync, breakpoint: breakpoint)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 100.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 100.ms),

              const SizedBox(height: AppSpacing.xxl),

              // Trend sparkline row
              _TrendRow(ordersAsync: ordersAsync)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 160.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 160.ms),

              const SizedBox(height: AppSpacing.xxl),

              // Second row — orders + ops summary
              _buildSecondRow(context, ref, ordersAsync, kpisAsync)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 240.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 240.ms),

              const SizedBox(height: AppSpacing.xxl),

              // Activity feed
              _ActivitySection(activityAsync: activityAsync)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 320.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 320.ms),

              const SizedBox(height: AppSpacing.xxl),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name =
        user?.userMetadata?['full_name'] as String? ??
        user?.email?.split('@').first ??
        'there';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accent.withValues(alpha: 0.06), AppColors.base],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.accent, AppColors.accentMuted],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  LucideIcons.planeTakeoff,
                  size: 22,
                  color: AppColors.onAccent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_greeting()}, $name',
                    style: AppTypography.display.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dateF.format(DateTime.now()),
                    style: AppTypography.bodyMuted,
                  ),
                ],
              ),
            ],
          ),
          DSButton(
            label: 'View Analytics',
            icon: const Icon(LucideIcons.barChart2),
            variant: ButtonVariant.secondary,
            size: ButtonSize.sm,
            onPressed: () => context.go('/analytics'),
          ),
        ],
      ),
    );
  }

  Widget _buildSecondRow(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<OrderModel>> ordersAsync,
    AsyncValue<DashboardKpis> kpisAsync,
  ) {
    if (breakpoint == 'desktop') {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 8,
            child: _RecentOrdersSection(ordersAsync: ordersAsync),
          ),
          const SizedBox(width: AppSpacing.xxl),
          Expanded(
            flex: 4,
            child: _OpsSummarySection(
              ordersAsync: ordersAsync,
              kpisAsync: kpisAsync,
            ),
          ),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RecentOrdersSection(ordersAsync: ordersAsync),
          const SizedBox(height: AppSpacing.xxl),
          _OpsSummarySection(ordersAsync: ordersAsync, kpisAsync: kpisAsync),
        ],
      );
    }
  }
}

// =============================================================================
// Getting Started Section — onboarding guide for new suppliers
// =============================================================================

class _GettingStartedSection extends ConsumerWidget {
  const _GettingStartedSection({required this.ordersAsync});
  final AsyncValue<List<OrderModel>> ordersAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasOrders = ordersAsync.whenOrNull(data: (o) => o.isNotEmpty) ?? true;
    if (hasOrders) return const SizedBox.shrink();

    final airportsAsync = ref.watch(airportsProvider);
    final agentsAsync = ref.watch(hqAgentsProvider);
    final step1Done =
        airportsAsync.whenOrNull(data: (a) => a.isNotEmpty) ?? false;
    final step2Done =
        airportsAsync.whenOrNull(
          data: (a) => a.any((airport) => airport.fuelPrices.isNotEmpty),
        ) ??
        false;
    final step3Done =
        agentsAsync.whenOrNull(data: (a) => a.isNotEmpty) ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.accent.withValues(alpha: 0.07),
              AppColors.accent.withValues(alpha: 0.02),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.20)),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(
                      alpha: AppOpacity.overlayLight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                  ),
                  child: const Icon(
                    LucideIcons.rocket,
                    size: 18,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('Welcome to Avira', style: AppTypography.subheading),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Get set up in 3 steps to start receiving fuel orders.',
              style: AppTypography.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.lg),
            _SetupStep(
              number: '1',
              icon: LucideIcons.mapPin,
              title: 'Add your airports',
              description: 'Tell us where you supply fuel.',
              actionLabel: 'Go to Airports →',
              onAction: () => context.go('/airports'),
              done: step1Done,
            ),
            const SizedBox(height: AppSpacing.sm),
            _SetupStep(
              number: '2',
              icon: LucideIcons.fuel,
              title: 'Set fuel types & pricing',
              description: 'Configure prices per litre for each airport.',
              actionLabel: 'Configure →',
              onAction: () => context.go('/airports'),
              done: step2Done,
            ),
            const SizedBox(height: AppSpacing.sm),
            _SetupStep(
              number: '3',
              icon: LucideIcons.clipboardList,
              title: 'Accept your first order',
              description:
                  'Pilots will start requesting fuel once you\'re live.',
              actionLabel: 'View Orders →',
              onAction: () => context.go('/orders'),
              done: step3Done,
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    required this.done,
  });

  final String number;
  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: done
                  ? AppColors.statusCompletedBg
                  : AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppRadius.tag),
              border: Border.all(
                color: done
                    ? AppColors.statusCompleted.withValues(alpha: 0.30)
                    : AppColors.border,
              ),
            ),
            child: Center(
              child: done
                  ? const Icon(
                      LucideIcons.check,
                      size: 15,
                      color: AppColors.statusCompleted,
                    )
                  : Icon(icon, size: 15, color: AppColors.inkMuted),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(description, style: AppTypography.bodyMuted),
              ],
            ),
          ),
          if (!done) ...[
            const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel,
                style: AppTypography.caption.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// Needs Action Section
// =============================================================================

class _NeedsActionSection extends StatelessWidget {
  const _NeedsActionSection({required this.ordersAsync});
  final AsyncValue<List<OrderModel>> ordersAsync;

  @override
  Widget build(BuildContext context) {
    final needsAction =
        ordersAsync.whenOrNull(
          data: (orders) => orders
              .where((o) => o.status == OrderStatus.supplierNotified)
              .toList(),
        ) ??
        [];

    if (needsAction.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.statusWarningBg,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: AppColors.statusWarning.withValues(
              alpha: AppOpacity.overlayStrong,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  LucideIcons.alertTriangle,
                  size: 16,
                  color: AppColors.statusWarning,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${needsAction.length} Order${needsAction.length == 1 ? '' : 's'} Need${needsAction.length == 1 ? 's' : ''} Your Response',
                  style: AppTypography.body.copyWith(
                    color: AppColors.statusWarning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => context.go('/orders'),
                  child: Text(
                    'View All →',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.statusWarning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...needsAction.take(3).map((o) => _NeedsActionOrderRow(order: o)),
          ],
        ),
      ),
    );
  }
}

class _NeedsActionOrderRow extends ConsumerWidget {
  const _NeedsActionOrderRow({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        ref.read(selectedOrderProvider.notifier).state = order;
        context.go('/orders');
      },
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.statusWarning,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              order.id.length > 8
                  ? 'AVR-${order.id.substring(0, 8).toUpperCase()}'
                  : order.id,
              style: AppTypography.codeSmall.copyWith(color: AppColors.ink),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                order.pilotName,
                style: AppTypography.bodyMuted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '£${_gbp.format(order.totalGbp)}',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Respond →',
              style: AppTypography.caption.copyWith(
                color: AppColors.statusWarning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// KPI Strip
// =============================================================================

class _KpiStrip extends StatelessWidget {
  const _KpiStrip({required this.kpisAsync, required this.breakpoint});
  final AsyncValue<DashboardKpis> kpisAsync;
  final String breakpoint;

  @override
  Widget build(BuildContext context) {
    return kpisAsync.when(
      loading: () => _KpiSkeletonGrid(breakpoint: breakpoint),
      error: (_, _) => DSEmptyState(
        icon: LucideIcons.alertCircle,
        title: 'Could not load metrics',
        description: 'Check your connection and try again.',
        action: Consumer(
          builder: (_, ref, _) => DSButton(
            label: 'Retry',
            icon: const Icon(LucideIcons.refreshCw),
            variant: ButtonVariant.secondary,
            size: ButtonSize.sm,
            onPressed: () => ref.invalidate(dashboardKpisProvider),
          ),
        ),
      ),
      data: (kpis) => _KpiGrid(kpis: kpis, breakpoint: breakpoint),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.kpis, required this.breakpoint});
  final DashboardKpis kpis;
  final String breakpoint;

  Widget _countUpCard({
    required double targetValue,
    required String label,
    required IconData icon,
    required Color accentColor,
    bool isCurrency = false,
  }) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('$label-$targetValue'),
      tween: Tween(begin: 0.0, end: targetValue),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final display = isCurrency
            ? '£${_gbp.format(value)}'
            : value.round().toString();
        return DSStatCard(
          label: label,
          value: display,
          icon: icon,
          accentColor: accentColor,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = [
      _countUpCard(
        targetValue: kpis.awaitingPaymentOrders.toDouble(),
        label: 'Awaiting Payment',
        icon: LucideIcons.clock,
        accentColor: AppColors.statusPending,
      ),
      _countUpCard(
        targetValue: kpis.needsActionOrders.toDouble(),
        label: 'Needs Action',
        icon: LucideIcons.alertTriangle,
        accentColor: AppColors.statusWarning,
      ),
      _countUpCard(
        targetValue: kpis.inProgressOrders.toDouble(),
        label: 'In Progress',
        icon: LucideIcons.loader,
        accentColor: AppColors.statusInProgress,
      ),
      _countUpCard(
        targetValue: kpis.completedToday.toDouble(),
        label: 'Completed Today',
        icon: LucideIcons.checkCircle2,
        accentColor: AppColors.statusCompleted,
      ),
      _countUpCard(
        targetValue: kpis.revenueToday,
        label: 'Revenue Today',
        icon: LucideIcons.banknote,
        accentColor: AppColors.accent,
        isCurrency: true,
      ),
    ];

    if (breakpoint == 'desktop') {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.md),
            Expanded(child: cards[i]),
          ],
        ],
      );
    } else {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }
  }
}

class _KpiSkeletonGrid extends StatelessWidget {
  const _KpiSkeletonGrid({required this.breakpoint});
  final String breakpoint;

  @override
  Widget build(BuildContext context) {
    if (breakpoint == 'desktop') {
      return Row(
        children: [
          for (int i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.md),
            const Expanded(child: DSSkeletonCard()),
          ],
        ],
      );
    }
    return const Column(
      children: [
        Row(
          children: [
            Expanded(child: DSSkeletonCard()),
            SizedBox(width: AppSpacing.md),
            Expanded(child: DSSkeletonCard()),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: DSSkeletonCard()),
            SizedBox(width: AppSpacing.md),
            Expanded(child: DSSkeletonCard()),
          ],
        ),
      ],
    );
  }
}

// =============================================================================
// Trend sparkline row (7-day mini charts)
// =============================================================================

class _TrendRow extends ConsumerWidget {
  const _TrendRow({required this.ordersAsync});
  final AsyncValue<List<OrderModel>> ordersAsync;

  List<double> _dayRevenue(List<OrderModel> orders, int startDaysAgo) {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: startDaysAgo - i));
      return orders
          .where(
            (o) =>
                o.status == OrderStatus.completed &&
                o.createdAt.year == day.year &&
                o.createdAt.month == day.month &&
                o.createdAt.day == day.day,
          )
          .fold(0.0, (s, o) => s + o.totalGbp);
    });
  }

  List<double> _dayOrders(List<OrderModel> orders, int startDaysAgo) {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: startDaysAgo - i));
      return orders
          .where(
            (o) =>
                o.createdAt.year == day.year &&
                o.createdAt.month == day.month &&
                o.createdAt.day == day.day,
          )
          .length
          .toDouble();
    });
  }

  /// Returns e.g. "+12.3%" or "-5.1%". Returns null when prev is zero.
  String? _pctChange(double current, double prev) {
    if (prev == 0) return current > 0 ? '+∞%' : null;
    final pct = ((current - prev) / prev) * 100;
    return '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ordersAsync.when(
      loading: () => const Row(
        children: [
          Expanded(child: DSSkeletonCard()),
          SizedBox(width: AppSpacing.md),
          Expanded(child: DSSkeletonCard()),
        ],
      ),
      error: (_, _) => _TrendGhostRow(),
      data: (orders) {
        final revPoints = _dayRevenue(orders, 6);
        final prevRevPoints = _dayRevenue(orders, 13);
        final orderPoints = _dayOrders(orders, 6);
        final prevOrderPoints = _dayOrders(orders, 13);

        final revTotal = revPoints.fold(0.0, (s, v) => s + v);
        final prevRevTotal = prevRevPoints.fold(0.0, (s, v) => s + v);
        final orderTotal = orderPoints.fold(0.0, (s, v) => s + v);
        final prevOrderTotal = prevOrderPoints.fold(0.0, (s, v) => s + v);

        if (orders.isEmpty) return _TrendGhostRow();

        return Row(
          children: [
            Expanded(
              child: _MiniSparkCard(
                title: 'Revenue (7 days)',
                value: '£${_gbp.format(revTotal)}',
                points: revPoints,
                color: AppColors.accent,
                changeLabel: _pctChange(revTotal, prevRevTotal),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _MiniSparkCard(
                title: 'Orders (7 days)',
                value: orderTotal.toInt().toString(),
                points: orderPoints,
                color: AppColors.statusInProgress,
                changeLabel: _pctChange(orderTotal, prevOrderTotal),
              ),
            ),
          ],
        );
      },
    );
  }
}

// =============================================================================
// Ghost helpers — shared skeleton elements for empty states
// =============================================================================

class _GhostBar extends StatelessWidget {
  const _GhostBar({required this.width, required this.height});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: AppColors.borderSubtle),
    ),
  );
}

class _GhostPill extends StatelessWidget {
  const _GhostPill({required this.width, required this.height});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: AppColors.borderSubtle),
    ),
  );
}

// =============================================================================
// Ghost sparkline — dashed preview curve for empty trend cards
// =============================================================================

class _GhostSparklinePainter extends CustomPainter {
  const _GhostSparklinePainter({required this.color});
  final Color color;

  static const _pts = [
    0.15,
    0.18,
    0.22,
    0.19,
    0.30,
    0.27,
    0.38,
    0.43,
    0.48,
    0.55,
    0.63,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final n = _pts.length;
    final stepX = size.width / (n - 1);
    final offsets = List.generate(
      n,
      (i) => Offset(i * stepX, size.height * (1 - _pts[i])),
    );

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    final fillPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(offsets.first.dx, offsets.first.dy);

    for (int i = 1; i < n; i++) {
      final cp1 = Offset(
        (offsets[i - 1].dx + offsets[i].dx) / 2,
        offsets[i - 1].dy,
      );
      final cp2 = Offset(
        (offsets[i - 1].dx + offsets[i].dx) / 2,
        offsets[i].dy,
      );
      linePath.cubicTo(
        cp1.dx,
        cp1.dy,
        cp2.dx,
        cp2.dy,
        offsets[i].dx,
        offsets[i].dy,
      );
      fillPath.cubicTo(
        cp1.dx,
        cp1.dy,
        cp2.dx,
        cp2.dy,
        offsets[i].dx,
        offsets[i].dy,
      );
    }
    fillPath
      ..lineTo(offsets.last.dx, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.10), color.withValues(alpha: 0.0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    _drawDashed(
      canvas,
      linePath,
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawDashed(Canvas canvas, Path path, Paint paint) {
    const dash = 5.0;
    const gap = 3.5;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      var drawing = true;
      while (d < metric.length) {
        final seg = drawing ? dash : gap;
        final end = (d + seg).clamp(0.0, metric.length);
        if (drawing) canvas.drawPath(metric.extractPath(d, end), paint);
        d = end;
        drawing = !drawing;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GhostSparklinePainter old) =>
      old.color != color;
}

// =============================================================================
// Trend ghost row — two ghost spark cards when no orders exist yet
// =============================================================================

class _TrendGhostRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: _GhostSparkCard(
            title: 'Revenue (7 days)',
            color: AppColors.accent,
          ),
        ),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: _GhostSparkCard(
            title: 'Orders (7 days)',
            color: AppColors.statusInProgress,
          ),
        ),
      ],
    );
  }
}

class _GhostSparkCard extends StatelessWidget {
  const _GhostSparkCard({required this.title, required this.color});
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '–',
                  style: AppTypography.heading.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.inkSubtle,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.clock,
                      size: AppIconSize.xs,
                      color: color.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Awaiting first orders',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.inkSubtle,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 100,
            height: 44,
            child: CustomPaint(painter: _GhostSparklinePainter(color: color)),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Ghost order list — placeholder rows for empty Recent Orders section
// =============================================================================

class _GhostOrderList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          Opacity(opacity: 1.0 - i * 0.28, child: const _GhostOrderRow()),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.clock, size: 12, color: AppColors.inkSubtle),
            const SizedBox(width: AppSpacing.xxs),
            Text(
              'Waiting for first order',
              style: AppTypography.caption.copyWith(color: AppColors.inkSubtle),
            ),
          ],
        ),
      ],
    );
  }
}

class _GhostOrderRow extends StatelessWidget {
  const _GhostOrderRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: const Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _GhostBar(width: 76, height: 10),
                SizedBox(height: 5),
                _GhostBar(width: 108, height: 9),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          _GhostPill(width: 34, height: 18),
          SizedBox(width: AppSpacing.sm),
          _GhostBar(width: 44, height: 10),
          SizedBox(width: AppSpacing.sm),
          _GhostPill(width: 62, height: 18),
          SizedBox(width: AppSpacing.sm),
          _GhostBar(width: 36, height: 9),
        ],
      ),
    );
  }
}

// =============================================================================
// Ghost activity feed — placeholder timeline for empty Activity Feed
// =============================================================================

class _GhostActivityFeed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < 4; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.only(left: 19),
              child: Container(
                width: 1,
                height: 16,
                color: AppColors.borderSubtle,
              ),
            ),
          Opacity(opacity: 1.0 - i * 0.22, child: const _GhostActivityItem()),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.radio, size: 11, color: AppColors.inkSubtle),
            const SizedBox(width: AppSpacing.xxs),
            Text(
              'Activity streams here in real-time',
              style: AppTypography.caption.copyWith(color: AppColors.inkSubtle),
            ),
          ],
        ),
      ],
    );
  }
}

class _GhostActivityItem extends StatelessWidget {
  const _GhostActivityItem();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.borderSubtle),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GhostBar(width: 160, height: 10),
              SizedBox(height: 5),
              _GhostBar(width: 100, height: 9),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const _GhostBar(width: 36, height: 9),
      ],
    );
  }
}

// =============================================================================
// Mini sparkline card
// =============================================================================

class _MiniSparkCard extends StatelessWidget {
  const _MiniSparkCard({
    required this.title,
    required this.value,
    required this.points,
    required this.color,
    this.changeLabel,
  });

  final String title;
  final String value;
  final List<double> points;
  final Color color;
  final String? changeLabel;

  bool get _isPositive => changeLabel != null && changeLabel!.startsWith('+');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.caption),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  value,
                  style: AppTypography.heading.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                if (changeLabel != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isPositive
                            ? LucideIcons.trendingUp
                            : LucideIcons.trendingDown,
                        size: 11,
                        color: _isPositive
                            ? AppColors.statusCompleted
                            : AppColors.statusCancelled,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        changeLabel!,
                        style: AppTypography.caption.copyWith(
                          color: _isPositive
                              ? AppColors.statusCompleted
                              : AppColors.statusCancelled,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'vs prev 7d',
                        style: AppTypography.caption.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 100,
            height: 44,
            child: CustomPaint(
              painter: _SparklinePainter(points: points, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.points, required this.color});
  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || points.every((p) => p == 0)) return;

    final maxVal = points.fold(0.0, (m, p) => math.max(m, p));
    if (maxVal == 0) return;

    final n = points.length;
    final stepX = size.width / (n - 1 == 0 ? 1 : n - 1);

    final List<Offset> pts = [];
    for (int i = 0; i < n; i++) {
      final x = i * stepX;
      final y = size.height * (1 - (points[i] / maxVal).clamp(0.0, 1.0));
      pts.add(Offset(x, y));
    }

    final path = Path();
    path.moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      final cp1 = Offset((pts[i - 1].dx + pts[i].dx) / 2, pts[i - 1].dy);
      final cp2 = Offset((pts[i - 1].dx + pts[i].dx) / 2, pts[i].dy);
      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pts[i].dx, pts[i].dy);
    }

    // Fill
    final fillPath = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0.0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // Line
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Last point dot
    if (pts.isNotEmpty) {
      canvas.drawCircle(pts.last, 3.0, Paint()..color = color);
      canvas.drawCircle(
        pts.last,
        3.0,
        Paint()
          ..color = AppColors.surface
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) => old.points != points;
}

// =============================================================================
// Text link with hover underline
// =============================================================================

class _TextLink extends StatefulWidget {
  const _TextLink({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  State<_TextLink> createState() => _TextLinkState();
}

class _TextLinkState extends State<_TextLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.label,
          style: AppTypography.bodySmall.copyWith(
            color: _hovered ? AppColors.accentMuted : AppColors.accent,
            fontWeight: FontWeight.w500,
            decoration: _hovered
                ? TextDecoration.underline
                : TextDecoration.none,
            decorationColor: AppColors.accent,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Recent Orders Section
// =============================================================================

class _RecentOrdersSection extends StatelessWidget {
  const _RecentOrdersSection({required this.ordersAsync});
  final AsyncValue<List<OrderModel>> ordersAsync;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Orders', style: AppTypography.subheading),
            _TextLink(label: 'View all →', onTap: () => context.go('/orders')),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ordersAsync.when(
          loading: () => Column(
            children: List.generate(
              5,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.xs),
                child: DSSkeletonRow(),
              ),
            ),
          ),
          error: (_, _) => DSEmptyState(
            icon: LucideIcons.alertCircle,
            title: 'Could not load orders',
            description: 'Check your connection and try again.',
            action: Consumer(
              builder: (_, ref, _) => DSButton(
                label: 'Retry',
                icon: const Icon(LucideIcons.refreshCw),
                variant: ButtonVariant.secondary,
                size: ButtonSize.sm,
                onPressed: () => ref.invalidate(ordersProvider),
              ),
            ),
          ),
          data: (orders) {
            final recent = orders.take(5).toList();
            if (recent.isEmpty) return _GhostOrderList();
            return Column(
              children: [
                for (int i = 0; i < recent.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.xs),
                  _OrderRow(order: recent[i], index: i),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _OrderRow extends StatefulWidget {
  const _OrderRow({required this.order, required this.index});
  final OrderModel order;
  final int index;

  @override
  State<_OrderRow> createState() => _OrderRowState();
}

class _OrderRowState extends State<_OrderRow> {
  bool _hovered = false;

  BadgeVariant get _badgeVariant {
    return switch (widget.order.status.badgeVariant) {
      'pending' => BadgeVariant.pending,
      'inProgress' => BadgeVariant.inProgress,
      'completed' => BadgeVariant.completed,
      'cancelled' => BadgeVariant.cancelled,
      'warning' => BadgeVariant.warning,
      _ => BadgeVariant.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => context.go('/orders'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.surfaceElevated : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: _hovered
                  ? AppColors.accent.withValues(alpha: AppOpacity.overlayMedium)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              // Order ref + pilot
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.order.id.length > 8
                          ? 'AVR-${widget.order.id.substring(0, 8).toUpperCase()}'
                          : widget.order.id,
                      style: AppTypography.code,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      widget.order.pilotName,
                      style: AppTypography.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppSpacing.sm),

              // Airport pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  widget.order.airportIata,
                  style: AppTypography.codeSmall.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              const SizedBox(width: AppSpacing.sm),

              // Amount
              Text(
                '£${_gbp.format(widget.order.totalGbp)}',
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),

              const SizedBox(width: AppSpacing.sm),

              // Status badge
              DSBadge(label: widget.order.status.label, variant: _badgeVariant),

              const SizedBox(width: AppSpacing.sm),

              // Time
              Text(
                timeAgo(widget.order.createdAt),
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
      ),
    ).animate(delay: (widget.index * 40).ms).fadeIn(duration: 280.ms);
  }
}

// =============================================================================
// Operations Summary
// =============================================================================

class _OpsSummarySection extends ConsumerWidget {
  const _OpsSummarySection({
    required this.ordersAsync,
    required this.kpisAsync,
  });

  final AsyncValue<List<OrderModel>> ordersAsync;
  final AsyncValue<DashboardKpis> kpisAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final airportsAsync = ref.watch(airportsProvider);
    final activeAirports =
        airportsAsync.whenOrNull(
          data: (airports) => airports.where((a) => a.isActive).length,
        ) ??
        0;

    final pendingOrders =
        ordersAsync.whenOrNull(
          data: (orders) => orders
              .where(
                (o) =>
                    o.status == OrderStatus.pending ||
                    o.status == OrderStatus.supplierNotified,
              )
              .take(3)
              .toList(),
        ) ??
        [];

    // Average response time today — time from pending to accepted for today's orders
    final avgResponseMinutes = ordersAsync.whenOrNull(
      data: (orders) {
        final today = DateTime.now();
        final todayAccepted = orders.where((o) {
          if (o.createdAt.year != today.year ||
              o.createdAt.month != today.month ||
              o.createdAt.day != today.day) {
            return false;
          }
          return o.status == OrderStatus.accepted ||
              o.status == OrderStatus.inProgress ||
              o.status == OrderStatus.completed;
        }).toList();

        if (todayAccepted.isEmpty) return null;
        final durations = todayAccepted.map((o) {
          final acceptEntry = o.statusHistory.firstWhere(
            (e) => e.status == OrderStatus.accepted,
            orElse: () => StatusHistoryEntry(
              status: OrderStatus.accepted,
              timestamp: o.createdAt,
            ),
          );
          return acceptEntry.timestamp.difference(o.createdAt).inMinutes.abs();
        }).toList();
        return durations.fold(0, (s, d) => s + d) ~/ durations.length;
      },
    );

    return DSCard(
      variant: CardVariant.elevated,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Operations Summary', style: AppTypography.subheading),
          const SizedBox(height: AppSpacing.xl),
          _ActiveAirportsTile(count: activeAirports),
          if (avgResponseMinutes != null) ...[
            const SizedBox(height: AppSpacing.md),
            _AvgResponseTile(minutes: avgResponseMinutes),
          ],
          const SizedBox(height: AppSpacing.xl),
          const Divider(color: AppColors.borderSubtle, height: 1),
          const SizedBox(height: AppSpacing.xl),
          Text('PENDING ACTIONS', style: AppTypography.label),
          const SizedBox(height: AppSpacing.sm),
          if (pendingOrders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.checkCircle2,
                    size: 14,
                    color: AppColors.statusCompleted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'All caught up — no pending orders.',
                    style: AppTypography.bodyMuted,
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (final order in pendingOrders)
                  _PendingActionRow(order: order),
              ],
            ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(color: AppColors.borderSubtle, height: 1),
          const SizedBox(height: AppSpacing.xl),
          Text('QUICK ACTIONS', style: AppTypography.label),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              DSButton(
                label: 'View Orders',
                icon: const Icon(LucideIcons.clipboardList),
                variant: ButtonVariant.secondary,
                size: ButtonSize.sm,
                onPressed: () => context.go('/orders'),
              ),
              DSButton(
                label: 'Analytics',
                icon: const Icon(LucideIcons.barChart2),
                variant: ButtonVariant.ghost,
                size: ButtonSize.sm,
                onPressed: () => context.go('/analytics'),
              ),
              DSButton(
                label: 'Airports',
                icon: const Icon(LucideIcons.mapPin),
                variant: ButtonVariant.ghost,
                size: ButtonSize.sm,
                onPressed: () => context.go('/airports'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveAirportsTile extends StatelessWidget {
  const _ActiveAirportsTile({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: const Icon(
            LucideIcons.mapPin,
            color: AppColors.accent,
            size: 22,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count.toString(),
              style: AppTypography.display.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text('Active Airports', style: AppTypography.bodyMuted),
          ],
        ),
      ],
    );
  }
}

class _AvgResponseTile extends StatelessWidget {
  const _AvgResponseTile({required this.minutes});
  final int minutes;

  String get _label {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.statusInProgress.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: const Icon(
            LucideIcons.timer,
            color: AppColors.statusInProgress,
            size: 22,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _label,
              style: AppTypography.display.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text('Avg Response Time Today', style: AppTypography.bodyMuted),
          ],
        ),
      ],
    );
  }
}

class _PendingActionRow extends ConsumerWidget {
  const _PendingActionRow({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        ref.read(selectedOrderProvider.notifier).state = order;
        context.go('/orders');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.statusPending,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.id.length > 8
                        ? 'AVR-${order.id.substring(0, 8).toUpperCase()}'
                        : order.id,
                    style: AppTypography.codeSmall,
                  ),
                  Text(
                    order.pilotName,
                    style: AppTypography.bodyMuted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              'Review →',
              style: AppTypography.caption.copyWith(
                color: AppColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Activity Feed Section
// =============================================================================

class _ActivitySection extends StatefulWidget {
  const _ActivitySection({required this.activityAsync});
  final AsyncValue<List<StatusHistoryEntry>> activityAsync;

  @override
  State<_ActivitySection> createState() => _ActivitySectionState();
}

class _ActivitySectionState extends State<_ActivitySection> {
  DateTime? _lastUpdated;

  @override
  void didUpdateWidget(covariant _ActivitySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasData = oldWidget.activityAsync.hasValue;
    final isData = widget.activityAsync.hasValue;
    if (isData &&
        (!wasData || oldWidget.activityAsync != widget.activityAsync)) {
      setState(() => _lastUpdated = DateTime.now());
    }
  }

  String _updatedLabel() {
    if (_lastUpdated == null) return 'Live';
    final d = DateTime.now().difference(_lastUpdated!);
    if (d.inSeconds < 5) return 'Live';
    if (d.inSeconds < 60) return 'Updated ${d.inSeconds}s ago';
    if (d.inMinutes < 60) return 'Updated ${d.inMinutes}m ago';
    return 'Live';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Activity Feed', style: AppTypography.subheading),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xxs + 1,
              ),
              decoration: BoxDecoration(
                color: AppColors.statusCompletedBg,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: AppColors.statusCompleted.withValues(
                    alpha: AppOpacity.overlayMedium,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LiveDot(),
                  const SizedBox(width: AppSpacing.xxs + 1),
                  Text(
                    _updatedLabel(),
                    style: AppTypography.codeSmall.copyWith(
                      color: AppColors.statusCompleted,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        DSCard(
          variant: CardVariant.defaultCard,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: widget.activityAsync.when(
            loading: () => Column(
              children: List.generate(
                5,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.xs),
                  child: DSSkeletonRow(),
                ),
              ),
            ),
            error: (_, _) => DSEmptyState(
              icon: LucideIcons.alertCircle,
              title: 'Could not load activity',
              description: 'Check your connection and try again.',
              action: Consumer(
                builder: (_, ref, _) => DSButton(
                  label: 'Retry',
                  icon: const Icon(LucideIcons.refreshCw),
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                  onPressed: () => ref.invalidate(activityFeedProvider),
                ),
              ),
            ),
            data: (entries) {
              if (entries.isEmpty) return _GhostActivityFeed();
              final events = entries.take(10).map(_toFeedEvent).toList();
              return DSActivityFeed(events: events);
            },
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// Live dot — pulsing green indicator for activity feed header
// =============================================================================

class _LiveDot extends StatefulWidget {
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (_, _) => Opacity(
        opacity: _opacity.value,
        child: Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.statusCompleted,
          ),
        ),
      ),
    );
  }
}
