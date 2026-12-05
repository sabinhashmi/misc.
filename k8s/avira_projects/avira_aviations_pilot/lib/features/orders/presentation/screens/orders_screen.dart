import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:avira_aviations/features/home/data/models/recent_order.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/shared/constants/navigation_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// ─── Tab Definition ───────────────────────────────────────────────────────────

/// The four canonical order tabs.
enum _OrdersTab {
  all,
  active,
  cancelled,
  completed;

  String get label {
    switch (this) {
      case _OrdersTab.all:
        return 'All';
      case _OrdersTab.active:
        return 'Active';
      case _OrdersTab.cancelled:
        return 'Cancelled';
      case _OrdersTab.completed:
        return 'Completed';
    }
  }

  /// Active = any order that hasn't yet reached a terminal state.
  /// Includes all payment/notified/in-flight phases.
  static const _activeStatuses = [
    'pending',
    'payment_pending',
    'payment_held',
    'supplier_notified',
    'accepted',
    'info_requested',
    'in_progress',
  ];

  static const _cancelledStatuses = ['rejected', 'cancelled'];

  /// Returns null for "All" (show everything).
  List<String>? get statuses {
    switch (this) {
      case _OrdersTab.all:
        return null;
      case _OrdersTab.active:
        return _activeStatuses;
      case _OrdersTab.cancelled:
        return _cancelledStatuses;
      case _OrdersTab.completed:
        return ['completed'];
    }
  }

  bool matchesOrder(RecentOrder order) {
    final s = statuses;
    return s == null || s.contains(order.status);
  }
}

// ─── Screen ────────────────────────────────────────────────────────────────────

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    // Default to All tab (index 0) to prevent count flash.
    _tabController = TabController(
      length: _OrdersTab.values.length,
      vsync: this,
      initialIndex: 0,
    );
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersStreamProvider);

    // Compute per-tab counts from the loaded orders for tab badges.
    final Map<_OrdersTab, int> counts = {};
    ordersAsync.whenData((all) {
      for (final tab in _OrdersTab.values) {
        counts[tab] = tab == _OrdersTab.all
            ? all.length
            : all.where(tab.matchesOrder).length;
      }
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Column(
        children: [
          const AviAppBar(title: 'Orders', showNotificationButton: true),

          // ── Tab Bar ──────────────────────────────────────────────
          Container(
            color: AppColors.surface,
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.coral,
              indicatorWeight: 2.5,
              labelColor: AppColors.coral,
              unselectedLabelColor: AppColors.inkMuted,
              labelStyle: AppTextStyles.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: AppTextStyles.body,
              tabs: _OrdersTab.values.map((tab) {
                final count = counts[tab] ?? 0;
                return Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(tab.label, overflow: TextOverflow.ellipsis),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: AppSpacing.xxs),
                        AppCountBadge(
                          count: count,
                          backgroundColor:
                              _tabController.index ==
                                  _OrdersTab.values.indexOf(tab)
                              ? AppColors.coral
                              : AppColors.inkSubtle,
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

          // ── Tab Views ────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _OrdersTab.values.map((tab) {
                return _OrdersTabContent(tab: tab);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tab Content ──────────────────────────────────────────────────────────────

class _OrdersTabContent extends ConsumerWidget {
  final _OrdersTab tab;
  const _OrdersTabContent({required this.tab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersStreamProvider);

    return ordersAsync.when(
      data: (allOrders) {
        final orders = allOrders.where(tab.matchesOrder).toList();

        if (orders.isEmpty) return _OrdersEmptyState(tab: tab);

        return RefreshIndicator(
          onRefresh: () async {
            // Since it's real-time, just a small delay for UX
            await Future.delayed(const Duration(milliseconds: 500));
            ref.invalidate(ordersStreamProvider);
          },
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xxl,
            ),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) =>
                _OrderSummaryCard(order: orders[index])
                    .animate(delay: AppMotion.staggerDelay(index))
                    .fadeIn(duration: AppMotion.medium)
                    .slideY(
                      begin: 0.05,
                      end: 0,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
          ),
        );
      },
      loading: () => const _OrdersLoadingState(),
      error: (_, _) => const _OrdersErrorState(),
    );
  }
}

// ─── Order Summary Card ───────────────────────────────────────────────────────

class _OrderSummaryCard extends StatelessWidget {
  final RecentOrder order;
  const _OrderSummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return AppCard.elevated(
      padding: EdgeInsets.zero,
      onTap: () => context.push(
        NavigationConstants.orderDetail,
        extra: {'orderId': order.id},
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left status accent strip
            Container(width: 4, color: order.statusColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Header row: IATA badge + ref/supplier/status ──────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Airport code badge
                        Hero(
                          tag: 'order-badge-${order.id}',
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusSm,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                order.airportIata,
                                style: AppTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),

                        // Reference + status badge + supplier
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      order.referenceCode,
                                      style: AppTextStyles.mono.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  AppBadge.fromOrderStatus(
                                    order.status,
                                    pulse: order.status == 'in_progress',
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                order.supplierName,
                                style: AppTextStyles.bodySm.copyWith(
                                  color: AppColors.inkMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: AppSpacing.sm),

                    // ── Footer row: fuel info + date + amount ─────────────
                    Row(
                      children: [
                        _InfoChip(
                          icon: LucideIcons.fuel,
                          label: '${order.quantity}L · ${order.fuelType}',
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _InfoChip(
                          icon: LucideIcons.calendar,
                          label: order.requestDate,
                        ),
                        const Spacer(),
                        Text(
                          order.amountLabel,
                          style: AppTextStyles.bodyMd.copyWith(
                            color: AppColors.coral,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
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

// ─── Info Chip ────────────────────────────────────────────────────────────────

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppIconSize.md, color: AppColors.inkSubtle),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          label,
          style: AppTextStyles.bodySm.copyWith(
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _OrdersEmptyState extends StatelessWidget {
  final _OrdersTab tab;
  const _OrdersEmptyState({required this.tab});

  IconData get _icon {
    switch (tab) {
      case _OrdersTab.all:
        return LucideIcons.receipt;
      case _OrdersTab.active:
        return LucideIcons.fuel;
      case _OrdersTab.cancelled:
        return LucideIcons.xCircle;
      case _OrdersTab.completed:
        return LucideIcons.checkCircle;
    }
  }

  String get _title {
    switch (tab) {
      case _OrdersTab.all:
        return 'No orders yet';
      case _OrdersTab.active:
        return 'No active orders';
      case _OrdersTab.cancelled:
        return 'No cancelled orders';
      case _OrdersTab.completed:
        return 'No completed orders yet';
    }
  }

  String get _subtitle {
    switch (tab) {
      case _OrdersTab.all:
        return 'Request fuel from the Airports tab to get started';
      case _OrdersTab.active:
        return 'In-flight orders will appear here';
      case _OrdersTab.cancelled:
        return 'Rejected or cancelled orders will appear here';
      case _OrdersTab.completed:
        return 'Orders you have fully paid and received will appear here';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(icon: _icon, title: _title, description: _subtitle);
  }
}

// ─── Loading State (shimmer skeleton) ─────────────────────────────────────────

class _OrdersLoadingState extends StatelessWidget {
  const _OrdersLoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, _) => const OrderCardSkeleton(),
    );
  }
}

// ─── Error State ──────────────────────────────────────────────────────────────

class _OrdersErrorState extends ConsumerWidget {
  const _OrdersErrorState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.alertCircle,
                size: 32,
                color: AppColors.error,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Unable to load orders',
                style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton.outline(
                text: 'Try again',
                onPressed: () => ref.invalidate(ordersStreamProvider),
                size: AppButtonSize.small,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
