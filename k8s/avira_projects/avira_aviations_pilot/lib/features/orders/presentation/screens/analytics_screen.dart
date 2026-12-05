import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/suppliers/data/providers/repository_provider.dart';
import 'package:avira_aviations/features/home/data/models/recent_order.dart';

// ─── Analytics Screen ─────────────────────────────────────────────────────────

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _selectedPeriod = 'ALL';

  List<RecentOrder> _filterByPeriod(List<RecentOrder> orders) {
    if (_selectedPeriod == 'ALL') return orders;
    final now = DateTime.now();
    final days = _selectedPeriod == '7D'
        ? 7
        : _selectedPeriod == '30D'
        ? 30
        : 90;
    final cutoff = now.subtract(Duration(days: days));
    return orders.where((o) => o.requestedDate.isAfter(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersStreamProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        body: Column(
          children: [
            // ── Header ──────────────────────────────────────────────
            _AnalyticsHeader(),

            // ── Scrollable body ─────────────────────────────────────
            Expanded(
              child: ordersAsync.when(
                loading: () => const Center(child: AppLoadingIndicator()),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.alertCircle,
                          size: 40,
                          color: AppColors.error,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Failed to load analytics',
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (allOrders) {
                  final filtered = _filterByPeriod(allOrders);
                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Period selector
                        _PeriodSelector(
                          selected: _selectedPeriod,
                          onSelect: (p) => setState(() => _selectedPeriod = p),
                        ),

                        // Stats row
                        _StatsRow(orders: filtered),

                        // Chart
                        _SpendChart(orders: filtered, period: _selectedPeriod),

                        // Fuel breakdown
                        _FuelBreakdown(orders: filtered),

                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _AnalyticsHeader extends StatelessWidget {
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
            onTap: context.canPop() ? () => context.pop() : null,
            semanticsLabel: 'Back',
          ),
          const Expanded(
            child: Text(
              'Analytics',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          // Spacer to balance back button
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

// ─── Period Selector ──────────────────────────────────────────────────────────

class _PeriodSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;

  static const _periods = ['7D', '30D', '90D', 'ALL'];

  const _PeriodSelector({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Row(
        children: _periods.map((period) {
          final isSelected = period == selected;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                onTap: () => onSelect(period),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 36,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.coral : AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    period,
                    style: AppTextStyles.label.copyWith(
                      color: isSelected ? Colors.white : AppColors.inkMuted,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Stats Row ────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final List<RecentOrder> orders;

  const _StatsRow({required this.orders});

  @override
  Widget build(BuildContext context) {
    final totalSpend = orders.fold<double>(0, (s, o) => s + o.totalAmount);
    final orderCount = orders.length;
    final avgOrder = orderCount > 0 ? totalSpend / orderCount : 0.0;

    String formatAmount(double v) {
      if (v >= 1000) {
        return '£${(v / 1000).toStringAsFixed(1)}k';
      }
      return '£${v.toStringAsFixed(0)}';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Row(
        children: [
          _StatCard(value: formatAmount(totalSpend), label: 'Total Spend'),
          const SizedBox(width: AppSpacing.xs),
          _StatCard(value: '$orderCount', label: 'Orders'),
          const SizedBox(width: AppSpacing.xs),
          _StatCard(value: formatAmount(avgOrder), label: 'Avg. Order'),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;

  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: AppTextStyles.subheading.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.xxxs),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Spend Chart ──────────────────────────────────────────────────────────────

class _SpendChart extends StatelessWidget {
  final List<RecentOrder> orders;
  final String period;

  const _SpendChart({required this.orders, required this.period});

  List<_ChartBar> _buildBars() {
    if (orders.isEmpty) return [];

    // Group by date — use abbreviated label
    final grouped = <String, double>{};
    final dateOrder = <String>[];

    for (final o in orders) {
      final d = o.requestedDate;
      final key = '${_abbrevMonth(d.month)} ${d.day}';
      if (!grouped.containsKey(key)) {
        grouped[key] = 0;
        dateOrder.add(key);
      }
      grouped[key] = grouped[key]! + o.totalAmount;
    }

    // Take last 7 unique dates (already sorted by order stream desc, reverse)
    final keys = dateOrder.reversed.toList();
    final displayKeys = keys.length > 7 ? keys.sublist(keys.length - 7) : keys;

    final maxVal = displayKeys.fold<double>(
      0,
      (m, k) => math.max(m, grouped[k]!),
    );

    return displayKeys
        .map((k) => _ChartBar(label: k, value: grouped[k]!, maxValue: maxVal))
        .toList();
  }

  static String _abbrevMonth(int m) {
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
    return months[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    final bars = _buildBars();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spend Over Time',
              style: AppTextStyles.body.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 160,
              child: bars.isEmpty
                  ? Center(
                      child: Text(
                        'No data yet',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.inkMuted,
                        ),
                      ),
                    )
                  : CustomPaint(
                      painter: _BarChartPainter(bars: bars),
                      size: const Size(double.infinity, 160),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartBar {
  final String label;
  final double value;
  final double maxValue;

  const _ChartBar({
    required this.label,
    required this.value,
    required this.maxValue,
  });
}

class _BarChartPainter extends CustomPainter {
  final List<_ChartBar> bars;

  const _BarChartPainter({required this.bars});

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;

    const barWidth = 24.0;
    const labelHeight = 20.0;
    const chartPaddingBottom = labelHeight + 4;
    final chartHeight = size.height - chartPaddingBottom;

    final paint = Paint()
      ..color = AppColors.coral
      ..style = PaintingStyle.fill;

    final bgPaint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.fill;

    final n = bars.length;
    final totalBarSpace = barWidth * n;
    final totalGapSpace = size.width - totalBarSpace;
    final gap = n > 1 ? totalGapSpace / (n + 1) : (size.width - barWidth) / 2;

    final maxVal = bars.fold<double>(0, (m, b) => math.max(m, b.maxValue));

    for (int i = 0; i < n; i++) {
      final bar = bars[i];
      final x = gap + i * (barWidth + gap);

      // Background bar (full height)
      final bgRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 0, barWidth, chartHeight),
        const Radius.circular(6),
      );
      canvas.drawRRect(bgRect, bgPaint);

      // Filled bar
      final fillRatio = maxVal > 0 ? (bar.value / maxVal).clamp(0.0, 1.0) : 0.0;
      final fillHeight = chartHeight * fillRatio;
      final fillTop = chartHeight - fillHeight;

      if (fillHeight > 0) {
        final fillRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, fillTop, barWidth, fillHeight),
          const Radius.circular(6),
        );
        canvas.drawRRect(fillRect, paint);
      }

      // X-axis label
      final textPainter = TextPainter(
        text: TextSpan(
          text: bar.label,
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.inkMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: barWidth + gap);

      textPainter.paint(
        canvas,
        Offset(x + (barWidth - textPainter.width) / 2, chartHeight + 4),
      );
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter oldDelegate) => oldDelegate.bars != bars;
}

// ─── Fuel Breakdown ───────────────────────────────────────────────────────────

class _FuelBreakdown extends StatelessWidget {
  final List<RecentOrder> orders;

  const _FuelBreakdown({required this.orders});

  Map<String, double> _breakdown() {
    final totals = <String, double>{};
    for (final o in orders) {
      totals[o.fuelType] = (totals[o.fuelType] ?? 0) + o.totalAmount;
    }
    return totals;
  }

  @override
  Widget build(BuildContext context) {
    final totals = _breakdown();
    final grandTotal = totals.values.fold<double>(0, (s, v) => s + v);
    final sortedKeys = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fuel Breakdown',
              style: AppTextStyles.body.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (sortedKeys.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    'No orders yet',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
              )
            else
              ...sortedKeys.map((fuelType) {
                final pct = grandTotal > 0
                    ? (totals[fuelType]! / grandTotal)
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _FuelRow(fuelType: fuelType, pct: pct),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _FuelRow extends StatelessWidget {
  final String fuelType;
  final double pct;

  const _FuelRow({required this.fuelType, required this.pct});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            fuelType,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 13,
              color: AppColors.ink,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(
              children: [
                // Background track
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                // Fill
                FractionallySizedBox(
                  widthFactor: pct.clamp(0.0, 1.0),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.coral,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 36,
          child: Text(
            '${(pct * 100).toStringAsFixed(0)}%',
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              color: AppColors.inkMuted,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
