import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/models/models.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';
import 'package:avira_aviations_suppliers/core/utils/time_utils.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

final _gbp = NumberFormat('#,##0', 'en_GB');
final _df = DateFormat('dd MMM yyyy, HH:mm');
final _csvDf = DateFormat('yyyy-MM-dd HH:mm');

String _escapeCsv(String value) {
  if (value.contains(',') || value.contains('"') || value.contains('\n')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

String _buildCsv(List<OrderModel> orders) {
  final header = [
    'Order ID',
    'Pilot',
    'Aircraft',
    'Airport',
    'Fuel Type',
    'Volume (L)',
    'Price/L (GBP)',
    'Total (GBP)',
    'Status',
    'Created At',
  ].map(_escapeCsv).join(',');

  final rows = orders.map(
    (o) => [
      o.id,
      o.pilotName,
      o.aircraftReg,
      o.airportIata,
      o.fuelType.label,
      o.quantityLitres.toStringAsFixed(0),
      o.pricePerLitre.toStringAsFixed(2),
      o.totalGbp.toStringAsFixed(2),
      o.status.label,
      _csvDf.format(o.createdAt),
    ].map(_escapeCsv).join(','),
  );

  return '$header\n${rows.join('\n')}';
}

BadgeVariant _badgeVariant(String v) => switch (v) {
  'pending' => BadgeVariant.pending,
  'inProgress' => BadgeVariant.inProgress,
  'completed' => BadgeVariant.completed,
  'cancelled' => BadgeVariant.cancelled,
  'warning' => BadgeVariant.warning,
  _ => BadgeVariant.neutral,
};

// ---------------------------------------------------------------------------
// OrdersScreen
// ---------------------------------------------------------------------------

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  bool _drawerOpen = false;
  int _page = 0;
  static const int _perPage = 10;

  @override
  void initState() {
    super.initState();
    // Auto-open drawer when an order is pre-selected (e.g. navigated from dashboard)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final preSelected = ref.read(selectedOrderProvider);
      if (preSelected != null) setState(() => _drawerOpen = true);
    });
  }

  void _openDetail(OrderModel order) {
    ref.read(selectedOrderProvider.notifier).state = order;
    setState(() => _drawerOpen = true);
  }

  void _closeDetail() {
    ref.read(selectedOrderProvider.notifier).state = null;
    setState(() => _drawerOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final filteredAsync = ref.watch(filteredOrdersProvider);
    final ordersAsync = ref.watch(ordersProvider);
    final filters = ref.watch(orderFiltersProvider);
    final isLoading = ordersAsync.isLoading;

    final allFiltered = filteredAsync.whenOrNull(data: (v) => v) ?? [];
    final pageCount = (allFiltered.length / _perPage).ceil();
    if (_page >= pageCount && pageCount > 0) {
      _page = pageCount - 1;
    } else if (pageCount == 0) {
      _page = 0;
    }
    final start = _page * _perPage;
    final pageItems = allFiltered.skip(start).take(_perPage).toList();

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              DSPageHeader(
                title: 'Orders',
                subtitle: 'Manage and track fuel delivery orders',
                actions: [
                  DSButton(
                    label: 'Export CSV',
                    variant: ButtonVariant.secondary,
                    size: ButtonSize.sm,
                    icon: const Icon(LucideIcons.download, size: 14),
                    onPressed: allFiltered.isEmpty
                        ? null
                        : () async {
                            final csv = _buildCsv(allFiltered);
                            await Clipboard.setData(ClipboardData(text: csv));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'CSV for ${allFiltered.length} orders copied to clipboard',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Filter bar
              DSFilterBar(
                searchHint: 'Search order ID, pilot or airport…',
                onSearch: (q) {
                  _page = 0;
                  ref.read(orderFiltersProvider.notifier).state = filters
                      .copyWith(searchQuery: q);
                },
                statusOptions: const [
                  'Pending',
                  'In Progress',
                  'Completed',
                  'Cancelled',
                  'Info Requested',
                ],
                selectedStatuses: filters.statuses.map((s) => s.label).toList(),
                onStatusToggle: (label) {
                  _page = 0;
                  final status = OrderStatus.values.firstWhere(
                    (s) => s.label == label,
                    orElse: () => OrderStatus.pending,
                  );
                  final current = List<OrderStatus>.from(filters.statuses);
                  if (current.contains(status)) {
                    current.remove(status);
                  } else {
                    current.add(status);
                  }
                  ref.read(orderFiltersProvider.notifier).state = filters
                      .copyWith(statuses: current);
                },
                onClear: () {
                  _page = 0;
                  ref.read(orderFiltersProvider.notifier).state =
                      const OrderFilters();
                },
                trailing: isLoading
                    ? null
                    : Text(
                        '${allFiltered.length} orders',
                        style: AppTypography.caption,
                      ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Table
              Expanded(
                child: _OrderTable(
                  orders: pageItems,
                  isLoading: isLoading,
                  onRowTap: _openDetail,
                  onEmpty: DSEmptyState(
                    icon: LucideIcons.inbox,
                    title: 'No orders found',
                    description: 'Try adjusting your filters',
                    action: DSButton(
                      label: 'Clear filters',
                      variant: ButtonVariant.ghost,
                      size: ButtonSize.sm,
                      onPressed: () {
                        ref.read(orderFiltersProvider.notifier).state =
                            const OrderFilters();
                      },
                    ),
                  ),
                ),
              ),

              // Pagination
              if (!isLoading && allFiltered.isNotEmpty)
                _Pagination(
                  current: _page,
                  total: pageCount,
                  showing: pageItems.length,
                  totalItems: allFiltered.length,
                  onPrev: _page > 0 ? () => setState(() => _page--) : null,
                  onNext: _page < pageCount - 1
                      ? () => setState(() => _page++)
                      : null,
                ),
            ],
          ),
        ),

        // Detail drawer
        _OrderDetailDrawer(isOpen: _drawerOpen, onClose: _closeDetail),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Table
// ---------------------------------------------------------------------------

class _OrderTable extends StatelessWidget {
  const _OrderTable({
    required this.orders,
    required this.isLoading,
    required this.onRowTap,
    required this.onEmpty,
  });

  final List<OrderModel> orders;
  final bool isLoading;
  final void Function(OrderModel) onRowTap;
  final Widget onEmpty;

  static const _cols = [
    '#',
    'Order ID',
    'Pilot',
    'Airport',
    'Fuel',
    'Volume',
    'Amount',
    'Status',
    'Date',
    '',
  ];

  @override
  Widget build(BuildContext context) {
    return DSCard(
      padding: EdgeInsets.zero,
      variant: CardVariant.bordered,
      child: Column(
        children: [
          // Header row
          const _TableHeader(cols: _cols),
          const Divider(height: 1, color: AppColors.border),

          // Body
          Expanded(
            child: isLoading
                ? _LoadingRows()
                : orders.isEmpty
                ? Center(child: onEmpty)
                : ListView.separated(
                    itemCount: orders.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AppColors.borderSubtle),
                    itemBuilder: (context, i) => _OrderRow(
                      order: orders[i],
                      onTap: () => onRowTap(orders[i]),
                      index: i,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.cols});
  final List<String> cols;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceElevated,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.md,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Checkbox(
              value: false,
              onChanged: null,
              fillColor: WidgetStateProperty.all(AppColors.border),
            ),
          ),
          ...cols
              .skip(1)
              .map((c) => Expanded(child: Text(c, style: AppTypography.label))),
        ],
      ),
    );
  }
}

class _LoadingRows extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 8,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: AppColors.borderSubtle),
      itemBuilder: (_, i) => const Padding(
        padding: EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.md,
        ),
        child: DSSkeletonRow(),
      ),
    );
  }
}

class _OrderRow extends StatefulWidget {
  const _OrderRow({
    required this.order,
    required this.onTap,
    required this.index,
  });
  final OrderModel order;
  final VoidCallback onTap;
  final int index;

  @override
  State<_OrderRow> createState() => _OrderRowState();
}

class _OrderRowState extends State<_OrderRow> {
  bool _hovered = false;

  Color get _statusColor => switch (widget.order.status.badgeVariant) {
    'inProgress' => AppColors.statusInProgress,
    'completed' => AppColors.statusCompleted,
    'cancelled' => AppColors.statusCancelled,
    'warning' => AppColors.statusWarning,
    _ => AppColors.statusPending,
  };

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final barColor = _hovered
        ? _statusColor
        : _statusColor.withValues(alpha: 0.4);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.surfaceElevated : Colors.transparent,
            border: Border(left: BorderSide(width: 3, color: barColor)),
          ),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.sm,
            horizontal: AppSpacing.md,
          ),
          child: Row(
            children: [
              // ID
              Expanded(
                child: Text(
                  o.id.length > 16 ? o.id.substring(0, 16) : o.id,
                  style: AppTypography.code,
                ),
              ),
              // Pilot
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(o.pilotName, style: AppTypography.body),
                    Text(o.aircraftReg, style: AppTypography.caption),
                  ],
                ),
              ),
              // Airport
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xxs,
                    horizontal: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                  ),
                  child: Text(
                    o.airportIata,
                    style: AppTypography.label.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
              // Fuel
              Expanded(
                child: Text(o.fuelType.label, style: AppTypography.caption),
              ),
              // Volume
              Expanded(
                child: Text(
                  '${NumberFormat('#,##0').format(o.quantityLitres)}L',
                  style: AppTypography.body,
                ),
              ),
              // Amount
              Expanded(
                child: Text(
                  '£${_gbp.format(o.totalGbp)}',
                  style: AppTypography.body,
                ),
              ),
              // Status
              Expanded(
                child: DSBadge(
                  label: o.status.label,
                  variant: _badgeVariant(o.status.badgeVariant),
                ),
              ),
              // Date
              Expanded(
                child: Text(timeAgo(o.createdAt), style: AppTypography.caption),
              ),
              // Actions
              SizedBox(
                width: 40,
                child: Semantics(
                  label: 'View order details',
                  button: true,
                  child: IconButton(
                    icon: const Icon(
                      LucideIcons.eye,
                      size: 16,
                      color: AppColors.inkMuted,
                    ),
                    onPressed: widget.onTap,
                    tooltip: 'View order details',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate(delay: (widget.index * 30).ms).fadeIn(duration: 250.ms);
  }
}

// ---------------------------------------------------------------------------
// Pagination
// ---------------------------------------------------------------------------

class _Pagination extends StatelessWidget {
  const _Pagination({
    required this.current,
    required this.total,
    required this.showing,
    required this.totalItems,
    required this.onPrev,
    required this.onNext,
  });
  final int current;
  final int total;
  final int showing;
  final int totalItems;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing $showing of $totalItems orders',
            style: AppTypography.caption,
          ),
          Row(
            children: [
              DSButton(
                label: 'Previous',
                variant: ButtonVariant.secondary,
                size: ButtonSize.sm,
                onPressed: onPrev,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('${current + 1} / $total', style: AppTypography.caption),
              const SizedBox(width: AppSpacing.xs),
              DSButton(
                label: 'Next',
                variant: ButtonVariant.secondary,
                size: ButtonSize.sm,
                onPressed: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Detail Drawer
// ---------------------------------------------------------------------------

class _OrderDetailDrawer extends ConsumerWidget {
  const _OrderDetailDrawer({required this.isOpen, required this.onClose});
  final bool isOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedOrderProvider);
    // Always show the live version from the stream so status updates
    // are reflected in the drawer without closing/reopening it.
    final order =
        ref
            .watch(ordersProvider)
            .whenOrNull(
              data: (orders) {
                if (selected == null) return null;
                try {
                  return orders.firstWhere((o) => o.id == selected.id);
                } catch (_) {
                  return selected;
                }
              },
            ) ??
        selected;

    return DSDrawer(
      isOpen: isOpen,
      onClose: onClose,
      title: order != null ? 'Order ${order.id.substring(0, 16)}' : 'Order',
      width: 520,
      actions: order != null ? [_ActionButtons(order: order)] : null,
      child: order == null
          ? const Center(child: DSSkeletonCard())
          : _OrderDetail(order: order),
    );
  }
}

class _OrderDetail extends ConsumerWidget {
  const _OrderDetail({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status + ID
          Row(
            children: [
              DSBadge(
                label: order.status.label,
                variant: _badgeVariant(order.status.badgeVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Info grid
          _InfoGrid(order: order),
          const SizedBox(height: AppSpacing.xl),

          // Status timeline — driven by authoritative order_status_history.
          Text('Status History', style: AppTypography.subheading),
          const SizedBox(height: AppSpacing.md),
          _buildTimeline(ref),
          const SizedBox(height: AppSpacing.xl),

          // Info request message (supplier asked pilot for info)
          if (order.infoRequestMessage != null &&
              order.infoRequestMessage!.isNotEmpty) ...[
            Text('Info Requested', style: AppTypography.subheading),
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.statusInfoRequestedBg,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(order.infoRequestMessage!, style: AppTypography.body),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Supplier response notes (rejection reason etc.)
          if (order.supplierResponseNotes != null &&
              order.supplierResponseNotes!.isNotEmpty) ...[
            Text('Supplier Notes', style: AppTypography.subheading),
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                order.supplierResponseNotes!,
                style: AppTypography.body,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeline(WidgetRef ref) {
    final historyAsync = ref.watch(orderStatusHistoryProvider(order.id));
    return historyAsync.when(
      loading: () => _scaffoldTimeline(),
      error: (_, _) => _historyFromOrder(),
      data: (rows) => rows.isEmpty ? _scaffoldTimeline() : _historyTimeline(rows),
    );
  }

  /// Empty-history scaffold: shows the canonical happy-path steps with
  /// the current status marked active. Used while history is loading or
  /// before the first transition row exists for very new orders.
  Widget _scaffoldTimeline() {
    final current = order.status;
    final allSteps = [
      OrderStatus.pending,
      OrderStatus.accepted,
      OrderStatus.inProgress,
      OrderStatus.completed,
    ];
    final currentIdx = allSteps.indexWhere((s) => s == current);
    return DSStatusTimeline(
      steps: allSteps.asMap().entries.map((e) {
        TimelineStepStatus status;
        if (e.key < currentIdx) {
          status = TimelineStepStatus.completed;
        } else if (e.key == currentIdx) {
          status = TimelineStepStatus.active;
        } else {
          status = TimelineStepStatus.pending;
        }
        return TimelineStep(label: e.value.label, status: status);
      }).toList(),
    );
  }

  /// Fallback when the history provider errors: derive coarse history
  /// from the order's own timestamp columns instead of leaving the user
  /// with an empty pane.
  Widget _historyFromOrder() => _historyTimeline(order.statusHistory);

  Widget _historyTimeline(List<StatusHistoryEntry> rows) {
    if (rows.isEmpty) return _scaffoldTimeline();
    return DSStatusTimeline(
      steps: rows.map((e) {
        final isLast = rows.last == e;
        return TimelineStep(
          label: e.status.label,
          timestamp: _df.format(e.timestamp.toLocal()),
          subtitle: e.note,
          status:
              isLast &&
                  order.status != OrderStatus.completed &&
                  order.status != OrderStatus.cancelled &&
                  order.status != OrderStatus.rejected
              ? TimelineStepStatus.active
              : TimelineStepStatus.completed,
        );
      }).toList(),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Airport', '${order.airportIata} — ${order.airportName}'),
      ('Fuel Type', order.fuelType.label),
      ('Volume', '${NumberFormat('#,##0').format(order.quantityLitres)} L'),
      ('Price / L', '£${order.pricePerLitre.toStringAsFixed(2)}'),
      ('Total', '£${_gbp.format(order.totalGbp)}'),
      ('Created', _df.format(order.createdAt)),
      if (order.updatedAt != null) ('Updated', _df.format(order.updatedAt!)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final colWidth = (constraints.maxWidth - AppSpacing.md) / 2;
        final useFullWidth = colWidth < 160;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: items.map((item) {
            return SizedBox(
              width: useFullWidth ? double.infinity : colWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.$1, style: AppTypography.label),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(item.$2, style: AppTypography.body),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ActionButtons extends ConsumerStatefulWidget {
  const _ActionButtons({required this.order});
  final OrderModel order;

  @override
  ConsumerState<_ActionButtons> createState() => _ActionButtonsState();
}

class _ActionButtonsState extends ConsumerState<_ActionButtons> {
  bool _loading = false;

  Future<void> _perform(
    Future<void> Function() action,
    String successMsg,
  ) async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMsg),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_humaniseActionError(e)),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.statusCancelled,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Maps RPC / network errors to actionable supplier-facing messages.
  /// The state-machine RPCs raise messages like
  /// "Cannot reject order in status 'completed'" — pass those through verbatim;
  /// fall back to category prefixes for everything else.
  String _humaniseActionError(Object e) {
    final raw = e.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('not authorised') ||
        lower.contains('not authorized') ||
        lower.contains('permission') ||
        lower.contains('jwt')) {
      return 'You are not authorised to perform this action. Try signing out and in again.';
    }
    if (lower.contains('cannot') &&
        (lower.contains('status') || lower.contains('order'))) {
      // Surface the RPC's status-mismatch message — already actionable.
      return raw.replaceFirst('Exception: ', '');
    }
    if (lower.contains('socketexception') ||
        lower.contains('clientexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network')) {
      return 'Network error. Check your connection and try again.';
    }
    return 'Action failed. Please try again.';
  }

  Future<void> _showRejectDialog(String orderId) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _TextInputDialog(
        title: 'Reject Order',
        message:
            'Please provide a reason for rejecting this order. The pilot will be notified.',
        hint: 'Enter rejection reason…',
        controller: controller,
        confirmLabel: 'Reject',
        confirmVariant: ButtonVariant.danger,
        required: true,
      ),
    );
    // Capture text BEFORE disposing — reading a disposed controller is UAF.
    final notes = controller.text.trim();
    controller.dispose();
    if (confirmed == true && notes.isNotEmpty) {
      await _perform(
        () => rejectOrder(orderId, notes: notes),
        'Order rejected',
      );
    }
  }

  Future<void> _showInfoRequestDialog(String orderId) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _TextInputDialog(
        title: 'Request Information',
        message: 'Describe the additional information you need from the pilot.',
        hint: 'What information do you need?',
        controller: controller,
        confirmLabel: 'Send Request',
        confirmVariant: ButtonVariant.primary,
        required: true,
      ),
    );
    final message = controller.text.trim();
    controller.dispose();
    if (confirmed == true && message.isNotEmpty) {
      await _perform(
        () => requestInfoOrder(orderId, message: message),
        'Info request sent',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderId = widget.order.id;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: switch (widget.order.status) {
        // Suppliers can only act once payment is held and the pilot's order has
        // been routed via supplier_notified. Pending / paymentPending orders
        // belong to the payment server's lifecycle — surface no actions.
        OrderStatus.supplierNotified => [
          DSButton(
            label: 'Accept',
            variant: ButtonVariant.primary,
            size: ButtonSize.sm,
            isLoading: _loading,
            onPressed: _loading
                ? null
                : () => _perform(() => acceptOrder(orderId), 'Order accepted'),
          ),
          const SizedBox(width: AppSpacing.xs),
          DSButton(
            label: 'Info Request',
            variant: ButtonVariant.secondary,
            size: ButtonSize.sm,
            isLoading: _loading,
            onPressed: _loading ? null : () => _showInfoRequestDialog(orderId),
          ),
          const SizedBox(width: AppSpacing.xs),
          DSButton(
            label: 'Reject',
            variant: ButtonVariant.danger,
            size: ButtonSize.sm,
            isLoading: _loading,
            onPressed: _loading ? null : () => _showRejectDialog(orderId),
          ),
        ],
        // Pilot already responded with extra info — supplier may now reject
        // (with a reason) without auto-accepting. Acceptance still requires
        // a fresh supplier_notified state in the schema.
        OrderStatus.infoRequested => [
          DSButton(
            label: 'Reject',
            variant: ButtonVariant.danger,
            size: ButtonSize.sm,
            isLoading: _loading,
            onPressed: _loading ? null : () => _showRejectDialog(orderId),
          ),
        ],
        OrderStatus.accepted => [
          DSButton(
            label: 'Mark In Progress',
            variant: ButtonVariant.primary,
            size: ButtonSize.sm,
            isLoading: _loading,
            onPressed: _loading
                ? null
                : () => _perform(
                    () => markOrderInProgress(orderId),
                    'Marked as in progress',
                  ),
          ),
        ],
        OrderStatus.inProgress => [
          DSButton(
            label: 'Mark Completed',
            variant: ButtonVariant.primary,
            size: ButtonSize.sm,
            isLoading: _loading,
            onPressed: _loading
                ? null
                : () => _perform(
                    () => markOrderCompleted(orderId),
                    'Order marked as completed',
                  ),
          ),
        ],
        _ => [],
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Text Input Dialog (rejection reason / info request)
// ---------------------------------------------------------------------------

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.message,
    required this.hint,
    required this.controller,
    required this.confirmLabel,
    required this.confirmVariant,
    this.required = false,
  });

  final String title;
  final String message;
  final String hint;
  final TextEditingController controller;
  final String confirmLabel;
  final ButtonVariant confirmVariant;
  final bool required;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  bool _isEmpty = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final empty = widget.controller.text.trim().isEmpty;
    if (empty != _isEmpty) setState(() => _isEmpty = empty);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: AppTypography.subheading),
              const SizedBox(height: AppSpacing.xs),
              Text(widget.message, style: AppTypography.bodyMuted),
              const SizedBox(height: AppSpacing.xl),
              DSInput(
                controller: widget.controller,
                hint: widget.hint,
                maxLines: 4,
                autofocus: true,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  DSButton(
                    label: 'Cancel',
                    variant: ButtonVariant.ghost,
                    size: ButtonSize.sm,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  DSButton(
                    label: widget.confirmLabel,
                    variant: widget.confirmVariant,
                    size: ButtonSize.sm,
                    onPressed: (widget.required && _isEmpty)
                        ? null
                        : () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
