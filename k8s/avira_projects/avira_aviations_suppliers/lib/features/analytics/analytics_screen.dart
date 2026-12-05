import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:go_router/go_router.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/models/models.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

final _gbp = NumberFormat('#,##0', 'en_GB');

String _shortDay(DateTime dt) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[dt.weekday - 1];
}

class _AnalyticsData {
  final double totalRevenue;
  final int totalOrders;
  final double avgOrderValue;
  final double completionRate;
  final List<_DayPoint> last7Days;
  final List<_FuelBreakdown> fuelBreakdown;
  final List<_AirportStat> airportStats;

  const _AnalyticsData({
    required this.totalRevenue,
    required this.totalOrders,
    required this.avgOrderValue,
    required this.completionRate,
    required this.last7Days,
    required this.fuelBreakdown,
    required this.airportStats,
  });

  static _AnalyticsData fromOrders(
    List<OrderModel> allOrders,
    DateTime? startDate,
  ) {
    final orders = startDate == null
        ? allOrders
        : allOrders.where((o) => o.createdAt.isAfter(startDate)).toList();
    final now = DateTime.now();

    // Last 7 days points
    final days = List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      final dayOrders = orders.where((o) {
        final d = o.createdAt;
        return d.year == day.year && d.month == day.month && d.day == day.day;
      }).toList();
      return _DayPoint(
        label: _shortDay(day),
        orderCount: dayOrders.length,
        revenue: dayOrders.fold(0.0, (s, o) => s + o.totalGbp),
      );
    });

    // Fuel breakdown
    final fuelMap = <String, double>{};
    for (final o in orders) {
      fuelMap[o.fuelType.label] = (fuelMap[o.fuelType.label] ?? 0) + 1;
    }
    final fuelBreakdown =
        fuelMap.entries
            .map(
              (e) => _FuelBreakdown(
                label: e.key,
                count: e.value.toInt(),
                ratio: orders.isEmpty ? 0 : e.value / orders.length,
              ),
            )
            .toList()
          ..sort((a, b) => b.count.compareTo(a.count));

    // Airport stats
    final airportMap = <String, _AirportStat>{};
    for (final o in orders) {
      final s =
          airportMap[o.airportIata] ??
          _AirportStat(iata: o.airportIata, name: o.airportName);
      airportMap[o.airportIata] = _AirportStat(
        iata: s.iata,
        name: s.name,
        orderCount: s.orderCount + 1,
        revenue: s.revenue + o.totalGbp,
        completedCount:
            s.completedCount + (o.status == OrderStatus.completed ? 1 : 0),
      );
    }
    final airportStats = airportMap.values.toList()
      ..sort((a, b) => b.orderCount.compareTo(a.orderCount));

    final completed = orders.where((o) => o.status == OrderStatus.completed);
    final totalRev = completed.fold(0.0, (s, o) => s + o.totalGbp);
    final completionRate = orders.isEmpty
        ? 0.0
        : completed.length / orders.length;

    return _AnalyticsData(
      totalRevenue: totalRev,
      totalOrders: orders.length,
      avgOrderValue: orders.isEmpty ? 0 : totalRev / orders.length,
      completionRate: completionRate,
      last7Days: days,
      fuelBreakdown: fuelBreakdown,
      airportStats: airportStats.take(6).toList(),
    );
  }
}

class _DayPoint {
  final String label;
  final int orderCount;
  final double revenue;
  const _DayPoint({
    required this.label,
    required this.orderCount,
    required this.revenue,
  });
}

class _FuelBreakdown {
  final String label;
  final int count;
  final double ratio;
  const _FuelBreakdown({
    required this.label,
    required this.count,
    required this.ratio,
  });
}

class _AirportStat {
  final String iata;
  final String name;
  final int orderCount;
  final double revenue;
  final int completedCount;
  const _AirportStat({
    required this.iata,
    required this.name,
    this.orderCount = 0,
    this.revenue = 0,
    this.completedCount = 0,
  });
}

// ---------------------------------------------------------------------------
// AnalyticsScreen
// ---------------------------------------------------------------------------

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);
    final dateRange = ref.watch(analyticsDateRangeProvider);

    return Scaffold(
      backgroundColor: AppColors.base,
      body: ordersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(AppColors.accent),
            strokeWidth: 2,
          ),
        ),
        error: (e, _) => Center(
          child: DSEmptyState(
            icon: LucideIcons.alertCircle,
            title: 'Failed to load analytics',
            description: e.toString(),
          ),
        ),
        data: (orders) {
          final data = _AnalyticsData.fromOrders(orders, dateRange.startDate);
          return _AnalyticsBody(data: data, dateRange: dateRange, ref: ref);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Analytics body
// ---------------------------------------------------------------------------

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({
    required this.data,
    required this.dateRange,
    required this.ref,
  });
  final _AnalyticsData data;
  final DateRange dateRange;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    if (data.totalOrders == 0) {
      final isFiltered = dateRange != DateRange.allTime;
      return Center(
        child: DSEmptyState(
          icon: LucideIcons.barChart2,
          title: isFiltered
              ? 'No data for ${dateRange.label.toLowerCase()}'
              : 'No analytics yet',
          description: isFiltered
              ? 'No orders were placed during this period. Try a wider date range.'
              : 'Analytics will appear once you receive your first order.',
          action: isFiltered
              ? DSButton(
                  label: 'View all time',
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                  icon: const Icon(LucideIcons.calendar, size: 14),
                  onPressed: () =>
                      ref.read(analyticsDateRangeProvider.notifier).state =
                          DateRange.allTime,
                )
              : DSButton(
                  label: 'Add Airport',
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                  icon: const Icon(LucideIcons.mapPin, size: 14),
                  onPressed: () => context.go('/airports'),
                ),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1200;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Header
              _buildHeader()
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms),

              const SizedBox(height: AppSpacing.lg),

              // Date range selector
              DSTabs(
                tabs: DateRange.values.map((r) => r.label).toList(),
                selectedIndex: DateRange.values.indexOf(dateRange),
                onChanged: (i) =>
                    ref.read(analyticsDateRangeProvider.notifier).state =
                        DateRange.values[i],
              ),

              const SizedBox(height: AppSpacing.xxl),

              // Summary KPIs
              _SummaryStrip(data: data, isDesktop: isDesktop)
                  .animate()
                  .fadeIn(duration: 300.ms, delay: 80.ms)
                  .slideY(begin: 0.05, end: 0, duration: 300.ms, delay: 80.ms),

              const SizedBox(height: AppSpacing.xxl),

              // Charts row
              if (isDesktop)
                Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _RevenueChart(data: data)),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(flex: 2, child: _OrderVolumeChart(data: data)),
                      ],
                    )
                    .animate()
                    .fadeIn(duration: 300.ms, delay: 160.ms)
                    .slideY(
                      begin: 0.05,
                      end: 0,
                      duration: 300.ms,
                      delay: 160.ms,
                    )
              else
                Column(
                  children: [
                    _RevenueChart(data: data),
                    const SizedBox(height: AppSpacing.xl),
                    _OrderVolumeChart(data: data),
                  ],
                ).animate().fadeIn(duration: 300.ms, delay: 160.ms),

              const SizedBox(height: AppSpacing.xxl),

              // Bottom row
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: _FuelBreakdownCard(data: data)),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(flex: 3, child: _AirportTable(data: data)),
                  ],
                ).animate().fadeIn(duration: 300.ms, delay: 240.ms)
              else
                Column(
                  children: [
                    _FuelBreakdownCard(data: data),
                    const SizedBox(height: AppSpacing.xl),
                    _AirportTable(data: data),
                  ],
                ).animate().fadeIn(duration: 300.ms, delay: 240.ms),

              const SizedBox(height: AppSpacing.xxl),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Analytics', style: AppTypography.heading),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Order and revenue insights for your operations',
              style: AppTypography.bodyMuted,
            ),
          ],
        ),
        // Period selector (cosmetic)
        Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.calendar,
                size: 13,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Last 30 days',
                style: AppTypography.body.copyWith(fontSize: 13),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                LucideIcons.chevronDown,
                size: 12,
                color: AppColors.inkSubtle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Summary KPI strip
// ---------------------------------------------------------------------------

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.data, required this.isDesktop});
  final _AnalyticsData data;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final cards = [
      DSStatCard(
        label: 'Total Revenue',
        value: _gbp.format(data.totalRevenue),
        icon: LucideIcons.trendingUp,
        accentColor: AppColors.accent,
        valuePrefix: '£',
      ),
      DSStatCard(
        label: 'Total Orders',
        value: data.totalOrders.toString(),
        icon: LucideIcons.clipboardList,
        accentColor: AppColors.statusInProgress,
      ),
      DSStatCard(
        label: 'Avg Order Value',
        value: _gbp.format(data.avgOrderValue),
        icon: LucideIcons.banknote,
        accentColor: AppColors.purple,
        valuePrefix: '£',
      ),
      DSStatCard(
        label: 'Completion Rate',
        value: (data.completionRate * 100).toStringAsFixed(1),
        icon: LucideIcons.checkCircle2,
        accentColor: AppColors.statusCompleted,
        valueSuffix: '%',
      ),
    ];

    if (isDesktop) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.md),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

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

// ---------------------------------------------------------------------------
// Revenue trend chart
// ---------------------------------------------------------------------------

class _RevenueChart extends StatelessWidget {
  const _RevenueChart({required this.data});
  final _AnalyticsData data;

  @override
  Widget build(BuildContext context) {
    final maxRev = data.last7Days.fold(0.0, (m, d) => math.max(m, d.revenue));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Revenue Trend', style: AppTypography.subheading),
                  const SizedBox(height: AppSpacing.xxs),
                  Text('Last 7 days', style: AppTypography.caption),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '£${_gbp.format(data.last7Days.fold(0.0, (s, d) => s + d.revenue))}',
                  style: AppTypography.body.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxRev > 0 ? maxRev / 4 : 1,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: AppColors.borderSubtle,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: maxRev > 0 ? maxRev / 4 : 1,
                      getTitlesWidget: (value, meta) => Text(
                        value >= 1000
                            ? '£${(value / 1000).toStringAsFixed(0)}k'
                            : '£${value.toStringAsFixed(0)}',
                        style: AppTypography.codeSmall.copyWith(
                          fontSize: 9,
                          color: AppColors.inkSubtle,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= data.last7Days.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            data.last7Days[idx].label,
                            style: AppTypography.codeSmall.copyWith(
                              fontSize: 9,
                              color: AppColors.inkSubtle,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.last7Days
                        .asMap()
                        .entries
                        .map((e) => FlSpot(e.key.toDouble(), e.value.revenue))
                        .toList(),
                    isCurved: true,
                    color: AppColors.accent,
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) =>
                          FlDotCirclePainter(
                            radius: 3.5,
                            color: AppColors.surface,
                            strokeWidth: 2,
                            strokeColor: AppColors.accent,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.accent.withValues(alpha: 0.25),
                          AppColors.accent.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.ink,
                    getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                      return LineTooltipItem(
                        '£${_gbp.format(spot.y)}',
                        AppTypography.caption.copyWith(
                          color: AppColors.onDark,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                minY: 0,
                maxY: maxRev > 0 ? maxRev * 1.1 : 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Order volume bar chart
// ---------------------------------------------------------------------------

class _OrderVolumeChart extends StatelessWidget {
  const _OrderVolumeChart({required this.data});
  final _AnalyticsData data;

  @override
  Widget build(BuildContext context) {
    final maxOrders = data.last7Days.fold(
      0,
      (m, d) => math.max(m, d.orderCount),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order Volume', style: AppTypography.subheading),
              const SizedBox(height: AppSpacing.xxs),
              Text('Orders per day', style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxOrders > 0 ? maxOrders * 1.2 : 1,
                minY: 0,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.ink,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                        BarTooltipItem(
                          '${data.last7Days[group.x.toInt()].orderCount} orders',
                          AppTypography.caption.copyWith(
                            color: AppColors.onDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= data.last7Days.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            data.last7Days[idx].label,
                            style: AppTypography.codeSmall.copyWith(
                              fontSize: 9,
                              color: AppColors.inkSubtle,
                            ),
                          ),
                        );
                      },
                      reservedSize: 22,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: maxOrders > 0 ? maxOrders / 4 : 1,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: AppTypography.codeSmall.copyWith(
                          fontSize: 9,
                          color: AppColors.inkSubtle,
                        ),
                      ),
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxOrders > 0 ? maxOrders / 4 : 1,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: AppColors.borderSubtle,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: data.last7Days.asMap().entries.map((e) {
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.orderCount.toDouble(),
                        width: 20,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                        gradient: LinearGradient(
                          colors: [
                            AppColors.accent,
                            AppColors.accent.withValues(alpha: 0.75),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxOrders > 0 ? maxOrders * 1.2 : 1,
                          color: AppColors.surfaceElevated,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fuel type breakdown
// ---------------------------------------------------------------------------

class _FuelBreakdownCard extends StatelessWidget {
  const _FuelBreakdownCard({required this.data});
  final _AnalyticsData data;

  static const _fuelColors = [
    AppColors.accent,
    AppColors.purple,
    AppColors.statusCompleted,
    AppColors.statusPending,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fuel Type Mix', style: AppTypography.subheading),
          const SizedBox(height: AppSpacing.xxs),
          Text('Orders by fuel category', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xl),
          if (data.fuelBreakdown.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: DSEmptyState(
                icon: LucideIcons.droplets,
                title: 'No data yet',
                description: 'Fuel breakdown appears as orders arrive',
              ),
            )
          else
            ...data.fuelBreakdown.asMap().entries.map((e) {
              final color = _fuelColors[e.key % _fuelColors.length];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(e.value.label, style: AppTypography.body),
                          ],
                        ),
                        Text(
                          '${e.value.count} orders · ${(e.value.ratio * 100).toStringAsFixed(0)}%',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: e.value.ratio,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ).animate(delay: (e.key * 80).ms).fadeIn(duration: 350.ms),
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Airport performance table
// ---------------------------------------------------------------------------

class _AirportTable extends StatelessWidget {
  const _AirportTable({required this.data});
  final _AnalyticsData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Airport Performance',
                      style: AppTypography.subheading,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Top locations by order volume',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Table header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.sm,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surfaceElevated,
              border: Border.symmetric(
                horizontal: BorderSide(color: AppColors.border),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text('AIRPORT', style: AppTypography.label),
                ),
                Expanded(child: Text('ORDERS', style: AppTypography.label)),
                Expanded(child: Text('REVENUE', style: AppTypography.label)),
                Expanded(child: Text('COMPLETED', style: AppTypography.label)),
                Expanded(child: Text('RATE', style: AppTypography.label)),
              ],
            ),
          ),

          if (data.airportStats.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: DSEmptyState(
                icon: LucideIcons.mapPin,
                title: 'No airport data',
                description: 'Performance data appears as orders are fulfilled',
              ),
            )
          else
            ...data.airportStats.asMap().entries.map((e) {
              final a = e.value;
              final rate = a.orderCount == 0
                  ? 0.0
                  : a.completedCount / a.orderCount;

              return _AirportRow(stat: a, rate: rate, index: e.key);
            }),
        ],
      ),
    );
  }
}

class _AirportRow extends StatefulWidget {
  const _AirportRow({
    required this.stat,
    required this.rate,
    required this.index,
  });
  final _AirportStat stat;
  final double rate;
  final int index;

  @override
  State<_AirportRow> createState() => _AirportRowState();
}

class _AirportRowState extends State<_AirportRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: _hovered ? AppColors.surfaceElevated : Colors.transparent,
          border: const Border(
            bottom: BorderSide(color: AppColors.borderSubtle),
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            // Airport
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                    ),
                    child: Text(
                      widget.stat.iata,
                      style: AppTypography.codeSmall.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      widget.stat.name,
                      style: AppTypography.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Orders
            Expanded(
              child: Text(
                widget.stat.orderCount.toString(),
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            // Revenue
            Expanded(
              child: Text(
                '£${_gbp.format(widget.stat.revenue)}',
                style: AppTypography.code,
              ),
            ),
            // Completed
            Expanded(
              child: Text(
                widget.stat.completedCount.toString(),
                style: AppTypography.body,
              ),
            ),
            // Rate
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: widget.rate,
                        minHeight: 5,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          widget.rate >= 0.8
                              ? AppColors.statusCompleted
                              : widget.rate >= 0.5
                              ? AppColors.statusPending
                              : AppColors.statusCancelled,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    '${(widget.rate * 100).toStringAsFixed(0)}%',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ).animate(delay: (widget.index * 50).ms).fadeIn(duration: 300.ms),
    );
  }
}
