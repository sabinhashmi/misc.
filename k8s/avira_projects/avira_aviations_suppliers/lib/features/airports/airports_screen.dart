import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/models/models.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

final _fmt = NumberFormat('#,##0');

// ---------------------------------------------------------------------------
// AirportsScreen
// ---------------------------------------------------------------------------

class AirportsScreen extends ConsumerWidget {
  const AirportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final airportsAsync = ref.watch(airportsProvider);
    final selected = ref.watch(selectedAirportProvider);
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1200;
    final isHQUser = ref.watch(isHQUserProvider);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DSPageHeader(
            title: 'Airports',
            subtitle: 'Your fuel network locations',
            actions: [
              if (isHQUser)
                DSButton(
                  label: 'Add Airport',
                  variant: ButtonVariant.primary,
                  size: ButtonSize.sm,
                  icon: const Icon(LucideIcons.plus, size: 14),
                  onPressed: () => _showAddAirportDialog(context, ref),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: isDesktop
                ? Row(
                    children: [
                      SizedBox(
                        width: 360,
                        child: _AirportList(
                          airportsAsync: airportsAsync,
                          selected: selected,
                          onSelect: (a) =>
                              ref.read(selectedAirportProvider.notifier).state =
                                  a,
                          isHQUser: isHQUser,
                          onAddAirport: () =>
                              _showAddAirportDialog(context, ref),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      const VerticalDivider(width: 1, color: AppColors.border),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        child: selected == null
                            ? const _EmptyDetail()
                            : _AirportDetail(
                                airport: selected,
                                isHQUser: isHQUser,
                              ),
                      ),
                    ],
                  )
                : selected == null
                ? _AirportList(
                    airportsAsync: airportsAsync,
                    selected: selected,
                    onSelect: (a) =>
                        ref.read(selectedAirportProvider.notifier).state = a,
                    isHQUser: isHQUser,
                    onAddAirport: () => _showAddAirportDialog(context, ref),
                  )
                : _AirportDetail(
                    airport: selected,
                    isHQUser: isHQUser,
                    onBack: () =>
                        ref.read(selectedAirportProvider.notifier).state = null,
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddAirportDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) => _AddAirportDialog(ref: ref),
    );
  }
}

// ---------------------------------------------------------------------------
// Airport List
// ---------------------------------------------------------------------------

class _AirportList extends StatelessWidget {
  const _AirportList({
    required this.airportsAsync,
    required this.selected,
    required this.onSelect,
    required this.isHQUser,
    required this.onAddAirport,
  });
  final AsyncValue<List<AirportModel>> airportsAsync;
  final AirportModel? selected;
  final void Function(AirportModel) onSelect;
  final bool isHQUser;
  final VoidCallback onAddAirport;

  @override
  Widget build(BuildContext context) {
    return DSCard(
      padding: EdgeInsets.zero,
      variant: CardVariant.bordered,
      child: airportsAsync.when(
        loading: () => ListView.separated(
          itemCount: 6,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: AppColors.borderSubtle),
          itemBuilder: (_, _) => const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: DSSkeletonCard(),
          ),
        ),
        error: (e, _) => DSEmptyState(
          icon: LucideIcons.alertCircle,
          title: 'Failed to load airports',
          description: e.toString(),
        ),
        data: (airports) => airports.isEmpty
            ? DSEmptyState(
                icon: LucideIcons.mapPin,
                title: 'No airports yet',
                description: 'Add the airports where you provide fuel services',
                action: isHQUser
                    ? DSButton(
                        label: 'Add Airport',
                        variant: ButtonVariant.primary,
                        size: ButtonSize.sm,
                        icon: const Icon(LucideIcons.plus, size: 14),
                        onPressed: onAddAirport,
                      )
                    : null,
              )
            : ListView.separated(
                itemCount: airports.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.borderSubtle),
                itemBuilder: (context, i) => _AirportListItem(
                  airport: airports[i],
                  isSelected: selected?.iataCode == airports[i].iataCode,
                  onTap: () => onSelect(airports[i]),
                  index: i,
                ),
              ),
      ),
    );
  }
}

class _AirportListItem extends StatefulWidget {
  const _AirportListItem({
    required this.airport,
    required this.isSelected,
    required this.onTap,
    required this.index,
  });
  final AirportModel airport;
  final bool isSelected;
  final VoidCallback onTap;
  final int index;

  @override
  State<_AirportListItem> createState() => _AirportListItemState();
}

class _AirportListItemState extends State<_AirportListItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.airport;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? AppColors.accentSubtle
                : _hovered
                ? AppColors.surfaceElevated
                : Colors.transparent,
            border: Border(
              left: BorderSide(
                width: 3,
                color: widget.isSelected
                    ? AppColors.accent
                    : Colors.transparent,
              ),
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxs,
                      horizontal: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                    child: Text(
                      a.iataCode,
                      style: AppTypography.label.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      a.name,
                      style: AppTypography.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: a.isActive
                          ? AppColors.statusCompleted
                          : AppColors.inkSubtle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text('${a.city}, ${a.country}', style: AppTypography.caption),
              if (a.fuelTypesAvailable.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.xxs,
                        runSpacing: AppSpacing.xxs,
                        children: a.fuelTypesAvailable
                            .map(
                              (f) => Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xxs,
                                  horizontal: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentSubtle,
                                  border: Border.all(
                                    color: AppColors.accent.withValues(
                                      alpha: 0.2,
                                    ),
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Text(
                                  f.label,
                                  style: AppTypography.codeSmall.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    if (a.fuelPrices.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'from £${a.fuelPrices.values.reduce((v, w) => v < w ? v : w).toStringAsFixed(2)}/L',
                        style: AppTypography.codeSmall.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ).animate(delay: (widget.index * 40).ms).fadeIn(duration: 250.ms);
  }
}

// ---------------------------------------------------------------------------
// Airport Detail
// ---------------------------------------------------------------------------

class _EmptyDetail extends StatelessWidget {
  const _EmptyDetail();

  @override
  Widget build(BuildContext context) {
    return const DSEmptyState(
      icon: LucideIcons.mapPin,
      title: 'Select an airport',
      description: 'Choose a location from the list to view details',
    );
  }
}

class _AirportDetail extends ConsumerWidget {
  const _AirportDetail({
    required this.airport,
    required this.isHQUser,
    this.onBack,
  });
  final AirportModel airport;
  final bool isHQUser;
  final VoidCallback? onBack;

  Future<void> _confirmRemove(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.modal),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.statusCancelledBg,
                        borderRadius: BorderRadius.circular(AppRadius.tag),
                      ),
                      child: const Icon(
                        LucideIcons.alertTriangle,
                        size: 16,
                        color: AppColors.statusCancelled,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Remove Airport', style: AppTypography.heading),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Remove ${airport.name} (${airport.iataCode}) from your fuel network? '
                  'This will not affect existing orders.',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    DSButton(
                      label: 'Cancel',
                      variant: ButtonVariant.ghost,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    DSButton(
                      label: 'Remove',
                      variant: ButtonVariant.danger,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirm != true) return;
    if (!context.mounted) return;

    try {
      await removeSupplierAirport(airport.supplierAirportId!);
      ref.invalidate(airportsProvider);
      ref.read(selectedAirportProvider.notifier).state = null;
      if (onBack != null) onBack!();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${airport.iataCode} removed from your network'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().contains('foreign key')
                  ? 'Cannot remove — there are active orders at this airport'
                  : 'Error: $e',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showFuelEditDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) => _EditFuelDialog(
        airport: airport,
        onSave: (fuelPrices) async {
          await updateSupplierAirportFuel(
            supplierAirportId: airport.supplierAirportId!,
            fuelPrices: fuelPrices,
          );
          ref.invalidate(airportsProvider);
          final updated = await ref.read(airportsProvider.future);
          final refreshed = updated
              .where((a) => a.iataCode == airport.iataCode)
              .firstOrNull;
          if (refreshed != null) {
            ref.read(selectedAirportProvider.notifier).state = refreshed;
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);

    // Live stats for this airport
    final now = DateTime.now();
    final todayCount =
        ordersAsync.whenOrNull(
          data: (orders) => orders
              .where(
                (o) =>
                    o.airportIata == airport.iataCode &&
                    o.createdAt.year == now.year &&
                    o.createdAt.month == now.month &&
                    o.createdAt.day == now.day,
              )
              .length,
        ) ??
        0;
    final weekRevenue =
        ordersAsync.whenOrNull(
          data: (orders) => orders
              .where(
                (o) =>
                    o.airportIata == airport.iataCode &&
                    o.status == OrderStatus.completed &&
                    now.difference(o.createdAt).inDays < 7,
              )
              .fold(0.0, (s, o) => s + o.totalGbp),
        ) ??
        0.0;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onBack != null)
                IconButton(
                  icon: const Icon(
                    LucideIcons.arrowLeft,
                    color: AppColors.inkMuted,
                  ),
                  onPressed: onBack,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      airport.iataCode,
                      style: AppTypography.display.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
                    Text(airport.name, style: AppTypography.heading),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        Text(
                          '${airport.city}, ${airport.country}',
                          style: AppTypography.bodyMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xxs,
                            horizontal: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            airport.timezone,
                            style: AppTypography.codeSmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Remove button — HQ Admin only
              if (isHQUser && airport.supplierAirportId != null)
                Tooltip(
                  message: 'Remove from your network',
                  child: IconButton(
                    icon: const Icon(
                      LucideIcons.trash2,
                      size: 16,
                      color: AppColors.statusCancelled,
                    ),
                    onPressed: () => _confirmRemove(context, ref),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Coordinates
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.map,
                  size: 16,
                  color: AppColors.inkSubtle,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '${airport.lat.toStringAsFixed(4)}°N, ${airport.lng.toStringAsFixed(4)}°E',
                  style: AppTypography.codeSmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Stats row — only show cards backed by real schema data
          Row(
            children: [
              Expanded(
                child: DSCard(
                  variant: CardVariant.bordered,
                  child: _StatItem(
                    icon: LucideIcons.clipboardList,
                    label: 'Total Orders Fulfilled',
                    value: _fmt.format(airport.totalOrders),
                    color: AppColors.accent,
                  ),
                ),
              ),
              if (airport.totalVolumeLitres > 0) ...[
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DSCard(
                    variant: CardVariant.bordered,
                    child: _StatItem(
                      icon: LucideIcons.droplets,
                      label: 'Volume Dispensed',
                      value: '${_fmt.format(airport.totalVolumeLitres)}L',
                      color: AppColors.statusInProgress,
                    ),
                  ),
                ),
              ],
              if (airport.totalRevenueGbp > 0) ...[
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DSCard(
                    variant: CardVariant.bordered,
                    child: _StatItem(
                      icon: LucideIcons.banknote,
                      label: 'Total Revenue',
                      value: '£${_fmt.format(airport.totalRevenueGbp)}',
                      color: AppColors.purple,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Live stats row (from real-time order stream)
          Row(
            children: [
              Expanded(
                child: DSCard(
                  variant: CardVariant.bordered,
                  child: _StatItem(
                    icon: LucideIcons.calendarClock,
                    label: 'Orders Today',
                    value: todayCount.toString(),
                    color: AppColors.statusPending,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: DSCard(
                  variant: CardVariant.bordered,
                  child: _StatItem(
                    icon: LucideIcons.trendingUp,
                    label: 'Revenue This Week',
                    value: '£${_fmt.format(weekRevenue)}',
                    color: AppColors.statusCompleted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          // Fuel inventory
          Row(
            children: [
              Text('Fuel Configuration', style: AppTypography.subheading),
              const SizedBox(width: AppSpacing.sm),
              if (isHQUser && airport.supplierAirportId != null)
                DSButton(
                  label: 'Edit',
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                  icon: const Icon(LucideIcons.pencil, size: 12),
                  onPressed: () => _showFuelEditDialog(context, ref),
                )
              else if (!isHQUser)
                Tooltip(
                  message: 'Fuel configuration is managed by HQ Admin',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.lock,
                          size: 10,
                          color: AppColors.inkSubtle,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Read-only',
                          style: AppTypography.codeSmall.copyWith(
                            color: AppColors.inkSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (airport.fuelTypesAvailable.isEmpty)
            DSEmptyState(
              icon: LucideIcons.fuel,
              title: 'No fuel types configured',
              description: isHQUser
                  ? 'Tap Edit to add fuel types and set pricing'
                  : 'Contact your HQ Admin to configure fuel types',
            )
          else
            ...airport.fuelPrices.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _FuelCard(
                  fuelType: entry.key,
                  pricePerLitre: entry.value,
                  canEdit: isHQUser,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppTypography.subheading),
            Text(label, style: AppTypography.caption),
          ],
        ),
      ],
    );
  }
}

class _FuelCard extends StatelessWidget {
  const _FuelCard({
    required this.fuelType,
    required this.pricePerLitre,
    this.canEdit = false,
  });
  final FuelType fuelType;
  final double pricePerLitre;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return DSCard(
      variant: CardVariant.elevated,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                  ),
                  child: Text(
                    fuelType.label,
                    style: AppTypography.label.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              if (!canEdit)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(
                    LucideIcons.lock,
                    size: 11,
                    color: AppColors.inkSubtle,
                  ),
                ),
              Text(
                '£${pricePerLitre.toStringAsFixed(2)}/L',
                style: AppTypography.body.copyWith(
                  color: canEdit ? AppColors.accent : AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add Airport Dialog — two-step: pick from global list, then configure fuel
// ---------------------------------------------------------------------------

class _AddAirportDialog extends ConsumerStatefulWidget {
  const _AddAirportDialog({required this.ref});
  final WidgetRef ref;

  @override
  ConsumerState<_AddAirportDialog> createState() => _AddAirportDialogState();
}

class _AddAirportDialogState extends ConsumerState<_AddAirportDialog> {
  AirportModel? _selected;
  final _searchCtrl = TextEditingController();
  final Map<FuelType, TextEditingController> _priceCtrlMap = {
    FuelType.jetA: TextEditingController(),
    FuelType.avgas100LL: TextEditingController(),
    FuelType.saf: TextEditingController(),
  };
  final Set<FuelType> _selectedFuels = {FuelType.jetA};
  String _searchQuery = '';
  bool _saving = false;
  Map<FuelType, String?> _priceErrors = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    for (final ctrl in _priceCtrlMap.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Set<String> _myIataCodes() {
    final myAirports =
        widget.ref.read(airportsProvider).whenOrNull(data: (v) => v) ?? [];
    return myAirports.map((a) => a.iataCode).toSet();
  }

  Future<void> _save() async {
    final errors = <FuelType, String?>{};
    final fuelPrices = <FuelType, double>{};
    for (final fuel in _selectedFuels) {
      final price = double.tryParse(_priceCtrlMap[fuel]!.text.trim());
      if (price == null || price <= 0) {
        errors[fuel] = 'Enter a valid price';
      } else {
        fuelPrices[fuel] = price;
      }
    }
    if (errors.isNotEmpty) {
      setState(() => _priceErrors = errors);
      return;
    }
    if (_selectedFuels.isEmpty) return;

    setState(() => _saving = true);
    try {
      final hqId = await ref.read(currentHqIdProvider.future);
      if (hqId == null) throw Exception('Could not determine your HQ');

      await addSupplierAirport(
        hqId: hqId,
        iataCode: _selected!.iataCode,
        fuelPrices: fuelPrices,
      );
      widget.ref.invalidate(airportsProvider);
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_selected!.iataCode} added to your network'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.base,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 600),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _selected == null ? _buildPicker() : _buildFuelConfig(),
          ),
        ),
      ),
    );
  }

  Widget _buildPicker() {
    final allAsync = ref.watch(allGlobalAirportsProvider);
    final myIataCodes = _myIataCodes();

    return Column(
      key: const ValueKey('picker'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Add Airport to Network', style: AppTypography.heading),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Select an airport where you provide fuel services',
          style: AppTypography.bodyMuted,
        ),
        const SizedBox(height: AppSpacing.lg),
        DSInput(
          hint: 'Search by name or IATA code…',
          controller: _searchCtrl,
          prefixIcon: const Icon(LucideIcons.search, size: 16),
          onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: allAsync.when(
            loading: () => ListView.builder(
              itemCount: 6,
              itemBuilder: (_, _) => const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: DSSkeletonCard(),
              ),
            ),
            error: (e, _) => DSEmptyState(
              icon: LucideIcons.alertCircle,
              title: 'Failed to load airports',
              description: e.toString(),
            ),
            data: (all) {
              final available = all.where((a) {
                if (myIataCodes.contains(a.iataCode)) return false;
                if (_searchQuery.isEmpty) return true;
                return a.name.toLowerCase().contains(_searchQuery) ||
                    a.iataCode.toLowerCase().contains(_searchQuery) ||
                    a.city.toLowerCase().contains(_searchQuery);
              }).toList();

              if (available.isEmpty) {
                return const DSEmptyState(
                  icon: LucideIcons.mapPin,
                  title: 'No airports found',
                  description:
                      'Try a different search, or all available airports are already in your network',
                );
              }

              return DSCard(
                padding: EdgeInsets.zero,
                variant: CardVariant.bordered,
                child: ListView.separated(
                  itemCount: available.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.borderSubtle),
                  itemBuilder: (ctx, i) {
                    final a = available[i];
                    return _PickerItem(
                      airport: a,
                      onTap: () => setState(() => _selected = a),
                    );
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerRight,
          child: DSButton(
            label: 'Cancel',
            variant: ButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Widget _buildFuelConfig() {
    return Column(
      key: const ValueKey('fuel'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with back button and airport badge
        Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => _selected = null),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppRadius.tag),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  LucideIcons.arrowLeft,
                  size: 16,
                  color: AppColors.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Configure Fuel', style: AppTypography.heading),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.tag),
                        ),
                        child: Text(
                          _selected!.iataCode,
                          style: AppTypography.label.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          _selected!.name,
                          style: AppTypography.caption,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),

        Text(
          'SELECT FUEL TYPES & SET PRICES',
          style: AppTypography.codeSmall.copyWith(
            color: AppColors.inkSubtle,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: FuelType.values.map((fuel) {
                final isSelected = _selectedFuels.contains(fuel);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _FuelTypePriceCard(
                    fuel: fuel,
                    selected: isSelected,
                    priceController: _priceCtrlMap[fuel]!,
                    priceError: _priceErrors[fuel],
                    onTap: () => setState(() {
                      if (isSelected) {
                        _selectedFuels.remove(fuel);
                      } else {
                        _selectedFuels.add(fuel);
                      }
                      _priceErrors.remove(fuel);
                    }),
                    onPriceChanged: (_) =>
                        setState(() => _priceErrors.remove(fuel)),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            DSButton(
              label: 'Cancel',
              variant: ButtonVariant.ghost,
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: AppSpacing.sm),
            DSButton(
              label: 'Add to Network',
              variant: ButtonVariant.primary,
              isLoading: _saving,
              icon: _saving ? null : const Icon(LucideIcons.plus, size: 14),
              onPressed: (_saving || _selectedFuels.isEmpty) ? null : _save,
            ),
          ],
        ),
      ],
    );
  }
}

class _PickerItem extends StatefulWidget {
  const _PickerItem({required this.airport, required this.onTap});
  final AirportModel airport;
  final VoidCallback onTap;

  @override
  State<_PickerItem> createState() => _PickerItemState();
}

class _PickerItemState extends State<_PickerItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          color: _hovered ? AppColors.accentSubtle : Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 6),
                decoration: BoxDecoration(
                  color: AppColors.accentSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.tag),
                ),
                child: Text(
                  widget.airport.iataCode,
                  style: AppTypography.label.copyWith(color: AppColors.accent),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.airport.name,
                      style: AppTypography.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${widget.airport.city}, ${widget.airport.country}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: AppColors.inkSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// _FuelTypePriceCard — combined fuel-type selector with inline price input
// ---------------------------------------------------------------------------

class _FuelTypePriceCard extends StatefulWidget {
  const _FuelTypePriceCard({
    required this.fuel,
    required this.selected,
    required this.priceController,
    required this.onTap,
    required this.onPriceChanged,
    this.priceError,
  });

  final FuelType fuel;
  final bool selected;
  final TextEditingController priceController;
  final String? priceError;
  final VoidCallback onTap;
  final void Function(String) onPriceChanged;

  @override
  State<_FuelTypePriceCard> createState() => _FuelTypePriceCardState();
}

class _FuelTypePriceCardState extends State<_FuelTypePriceCard> {
  bool _hovered = false;

  IconData get _icon => switch (widget.fuel) {
    FuelType.jetA => LucideIcons.flame,
    FuelType.avgas100LL => LucideIcons.gauge,
    FuelType.saf => LucideIcons.leaf,
  };

  String get _subtitle => switch (widget.fuel) {
    FuelType.jetA => 'Commercial jets · Turbine engines',
    FuelType.avgas100LL => 'Low-lead · Piston engines',
    FuelType.saf => 'Sustainable · Low carbon',
  };

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: widget.selected
              ? AppColors.accentSubtle
              : _hovered
              ? AppColors.surfaceElevated
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: widget.selected ? AppColors.accent : AppColors.border,
            width: widget.selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: widget.onTap,
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: widget.selected
                          ? AppColors.accent.withValues(alpha: 0.15)
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                    child: Icon(
                      _icon,
                      size: 16,
                      color: widget.selected
                          ? AppColors.accent
                          : AppColors.inkSubtle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: 140,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.fuel.label,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: widget.selected
                                ? AppColors.accent
                                : AppColors.ink,
                          ),
                        ),
                        Text(
                          _subtitle,
                          style: AppTypography.caption.copyWith(
                            color: widget.selected
                                ? AppColors.inkMuted
                                : AppColors.inkSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            AnimatedOpacity(
              duration: const Duration(milliseconds: 140),
              opacity: widget.selected ? 1.0 : 0.35,
              child: IgnorePointer(
                ignoring: !widget.selected,
                child: Container(
                  width: 110,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: widget.priceError != null
                        ? AppColors.statusCancelledBg
                        : widget.selected
                        ? AppColors.surface
                        : AppColors.base,
                    borderRadius: BorderRadius.circular(AppRadius.tag),
                    border: Border.all(
                      color: widget.priceError != null
                          ? AppColors.statusCancelled
                          : widget.selected
                          ? AppColors.accent.withValues(alpha: 0.5)
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '£',
                        style: AppTypography.body.copyWith(
                          color: widget.selected
                              ? AppColors.accent
                              : AppColors.inkSubtle,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: TextField(
                          controller: widget.priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: '0.00',
                            hintStyle: AppTypography.body.copyWith(
                              color: AppColors.inkSubtle,
                              fontSize: 13,
                              fontWeight: FontWeight.w300,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: widget.onPriceChanged,
                        ),
                      ),
                      Text(
                        '/L',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.inkSubtle,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: AppSpacing.sm),

            GestureDetector(
              onTap: widget.onTap,
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.selected
                      ? AppColors.accent
                      : Colors.transparent,
                  border: Border.all(
                    color: widget.selected
                        ? AppColors.accent
                        : AppColors.border,
                    width: 1.5,
                  ),
                ),
                child: widget.selected
                    ? const Icon(
                        LucideIcons.check,
                        size: 11,
                        color: AppColors.onDark,
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Edit Fuel Dialog — update fuel types and pricing for an existing airport
// ---------------------------------------------------------------------------

class _EditFuelDialog extends StatefulWidget {
  const _EditFuelDialog({required this.airport, required this.onSave});
  final AirportModel airport;
  final Future<void> Function(Map<FuelType, double> fuelPrices) onSave;

  @override
  State<_EditFuelDialog> createState() => _EditFuelDialogState();
}

class _EditFuelDialogState extends State<_EditFuelDialog> {
  late final Set<FuelType> _selectedFuels;
  late final Map<FuelType, TextEditingController> _priceCtrlMap;
  bool _saving = false;
  Map<FuelType, String?> _priceErrors = {};

  @override
  void initState() {
    super.initState();
    _selectedFuels = widget.airport.fuelPrices.keys.toSet();
    _priceCtrlMap = {
      for (final fuel in FuelType.values)
        fuel: TextEditingController(
          text: widget.airport.fuelPrices[fuel]?.toStringAsFixed(2) ?? '',
        ),
    };
  }

  @override
  void dispose() {
    for (final ctrl in _priceCtrlMap.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final errors = <FuelType, String?>{};
    final fuelPrices = <FuelType, double>{};
    for (final fuel in _selectedFuels) {
      final price = double.tryParse(_priceCtrlMap[fuel]!.text.trim());
      if (price == null || price <= 0) {
        errors[fuel] = 'Enter a valid price';
      } else {
        fuelPrices[fuel] = price;
      }
    }
    if (errors.isNotEmpty) {
      setState(() => _priceErrors = errors);
      return;
    }
    if (_selectedFuels.isEmpty) return;

    setState(() => _saving = true);
    try {
      await widget.onSave(fuelPrices);
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Fuel configuration updated'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.base,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.accentSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                    child: const Icon(
                      LucideIcons.fuel,
                      size: 16,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edit Fuel Configuration',
                          style: AppTypography.heading,
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentSubtle,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.tag,
                                ),
                              ),
                              child: Text(
                                widget.airport.iataCode,
                                style: AppTypography.label.copyWith(
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                widget.airport.name,
                                style: AppTypography.caption,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              Text(
                'SELECT FUEL TYPES & SET PRICES',
                style: AppTypography.codeSmall.copyWith(
                  color: AppColors.inkSubtle,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...FuelType.values.map(
                (fuel) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _FuelTypePriceCard(
                    fuel: fuel,
                    selected: _selectedFuels.contains(fuel),
                    priceController: _priceCtrlMap[fuel]!,
                    priceError: _priceErrors[fuel],
                    onTap: () => setState(() {
                      if (_selectedFuels.contains(fuel)) {
                        _selectedFuels.remove(fuel);
                      } else {
                        _selectedFuels.add(fuel);
                      }
                      _priceErrors.remove(fuel);
                    }),
                    onPriceChanged: (_) =>
                        setState(() => _priceErrors.remove(fuel)),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  DSButton(
                    label: 'Cancel',
                    variant: ButtonVariant.ghost,
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  DSButton(
                    label: 'Save Changes',
                    variant: ButtonVariant.primary,
                    isLoading: _saving,
                    icon: _saving
                        ? null
                        : const Icon(LucideIcons.check, size: 14),
                    onPressed: (_saving || _selectedFuels.isEmpty)
                        ? null
                        : _save,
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
