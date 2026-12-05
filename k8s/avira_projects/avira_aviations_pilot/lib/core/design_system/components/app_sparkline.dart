import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum AppSparklineTrend { up, down, neutral }

class AppSparkline extends StatelessWidget {
  final List<double> points;
  final double width;
  final double height;
  final AppSparklineTrend trend;
  final bool showDot;
  final bool animated;

  const AppSparkline({
    super.key,
    required this.points,
    this.width = 80,
    this.height = 32,
    this.trend = AppSparklineTrend.neutral,
    this.showDot = false,
    this.animated = true,
  });

  Color get _lineColor {
    switch (trend) {
      case AppSparklineTrend.up:
        return AppColors.success;
      case AppSparklineTrend.down:
        return AppColors.error;
      case AppSparklineTrend.neutral:
        return AppColors.inkMuted;
    }
  }

  Color get _gradientStart => _lineColor.withValues(alpha: 0.3);
  Color get _gradientEnd => _lineColor.withValues(alpha: 0.0);

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(width: width, height: height);
    }

    final flSpots = _convertToFlSpots();

    return SizedBox(
      width: width,
      height: height,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: _getMinY(),
          maxY: _getMaxY(),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: flSpots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: _lineColor,
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: showDot,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 3,
                    color: _lineColor,
                    strokeWidth: 1,
                    strokeColor: AppColors.surface,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_gradientStart, _gradientEnd],
                ),
              ),
            ),
          ],
        ),
        duration: animated ? const Duration(milliseconds: 500) : Duration.zero,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  List<FlSpot> _convertToFlSpots() {
    return points.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value);
    }).toList();
  }

  double _getMinY() {
    if (points.isEmpty) return 0;
    final min = points.reduce((a, b) => a < b ? a : b);
    return (min * 0.9).clamp(0, double.infinity);
  }

  double _getMaxY() {
    if (points.isEmpty) return 100;
    final max = points.reduce((a, b) => a > b ? a : b);
    return max * 1.1;
  }
}

/// Auto-detects trend from data points
class AppSmartSparkline extends StatelessWidget {
  final List<double> points;
  final double width;
  final double height;
  final bool showDot;
  final bool animated;

  const AppSmartSparkline({
    super.key,
    required this.points,
    this.width = 80,
    this.height = 32,
    this.showDot = false,
    this.animated = true,
  });

  AppSparklineTrend get _detectedTrend {
    if (points.length < 2) return AppSparklineTrend.neutral;
    final firstHalf = points.take(points.length ~/ 2).average;
    final secondHalf = points.skip(points.length ~/ 2).average;
    if (secondHalf > firstHalf * 1.05) return AppSparklineTrend.up;
    if (secondHalf < firstHalf * 0.95) return AppSparklineTrend.down;
    return AppSparklineTrend.neutral;
  }

  @override
  Widget build(BuildContext context) {
    return AppSparkline(
      points: points,
      width: width,
      height: height,
      trend: _detectedTrend,
      showDot: showDot,
      animated: animated,
    );
  }
}

extension DoubleIterableExtension on Iterable<double> {
  double get average => isEmpty ? 0 : reduce((a, b) => a + b) / length;
}
