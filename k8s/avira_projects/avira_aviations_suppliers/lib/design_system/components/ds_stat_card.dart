import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A KPI stat card with icon, value, label, trend badge, sparkline, and a
/// colored bottom border. Supports shimmer loading state and count-up
/// entrance animation.
///
/// Usage:
/// ```dart
/// DSStatCard(
///   label: 'Completed Orders',
///   value: '142',
///   trend: '+12%',
///   trendUp: true,
///   icon: Icons.check_circle_outline,
///   accentColor: AppColors.statusCompleted,
///   sparklineData: [10, 20, 15, 30, 25, 40, 35],
///   useGradient: false,
/// )
/// ```
class DSStatCard extends StatelessWidget {
  const DSStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.trend,
    this.trendUp,
    this.isLoading = false,
    this.sparklineData,
    this.useGradient = false,
    this.valuePrefix = '',
    this.valueSuffix = '',
    this.animateValue = true,
    this.intOnly = false,
  });

  /// Label text displayed below the value.
  final String label;

  /// The numeric value to display (as string for non-animated, or target for animated).
  final String value;

  /// Icon displayed in the top-right bubble.
  final IconData icon;

  /// Accent color for the card (used for top border, icon bubble, trend).
  final Color accentColor;

  /// Optional trend text (e.g., "+12%", "-3%").
  final String? trend;

  /// Whether the trend is positive (up) or negative (down).
  final bool? trendUp;

  /// If true, shows shimmer loading skeleton.
  final bool isLoading;

  /// Optional sparkline data (list of values 0-100).
  final List<double>? sparklineData;

  /// If true, uses gradient background instead of surface.
  final bool useGradient;

  /// Prefix for the value (e.g., '£').
  final String valuePrefix;

  /// Suffix for the value (e.g., '%', ' orders').
  final String valueSuffix;

  /// If true, animates the value counting up.
  final bool animateValue;

  /// If true, only displays integer part of animated value.
  final bool intOnly;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const _StatCardSkeleton();

    // Flutter forbids non-uniform border colors with borderRadius.
    // Accent top bar is rendered as a separate Container inside ClipRRect.
    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icon circle + trend badge row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconBubble(
              icon: icon,
              color: useGradient ? AppColors.onAccent : accentColor,
            ),
            const Spacer(),
            if (trend != null)
              _TrendBadge(
                label: trend!,
                up: trendUp ?? true,
                inverted: useGradient,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Value with animated counter support
        _buildValue(useGradient: useGradient),

        const SizedBox(height: AppSpacing.xxs),

        // Label
        Text(
          label,
          style: AppTypography.bodyMuted.copyWith(
            color: useGradient
                ? AppColors.onAccent.withValues(alpha: 0.8)
                : null,
          ),
        ),

        // Sparkline
        if (sparklineData != null && sparklineData!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 32,
            child: _SparklineChart(
              data: sparklineData!,
              color: useGradient ? AppColors.onAccent : accentColor,
            ),
          ),
        ],
      ],
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: useGradient
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          decoration: BoxDecoration(
            color: useGradient ? null : AppColors.surface,
            gradient: useGradient
                ? LinearGradient(
                    colors: [accentColor, accentColor.withValues(alpha: 0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            border: Border.all(
              color: useGradient ? Colors.transparent : AppColors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!useGradient) Container(height: 3, color: accentColor),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: cardContent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildValue({required bool useGradient}) {
    final textColor = useGradient ? AppColors.onAccent : AppColors.ink;

    // Try to parse as number for animation
    final numericValue = num.tryParse(value.replaceAll(RegExp(r'[^\d.]'), ''));

    if (animateValue && numericValue != null) {
      return DSAnimatedCounter(
            target: numericValue,
            prefix: valuePrefix,
            suffix: valueSuffix,
            intOnly: intOnly,
            style: AppTypography.displayXl.copyWith(
              color: textColor,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
          )
          .animate()
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.25, end: 0, duration: 400.ms, curve: Curves.easeOut);
    }

    return Text(
          '$valuePrefix$value$valueSuffix',
          style: AppTypography.displayXl.copyWith(
            color: textColor,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.25, end: 0, duration: 400.ms, curve: Curves.easeOut);
  }
}

// -----------------------------------------------------------------------------
// Icon bubble
// -----------------------------------------------------------------------------
class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.09),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.20),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

// -----------------------------------------------------------------------------
// Trend badge
// -----------------------------------------------------------------------------
class _TrendBadge extends StatelessWidget {
  const _TrendBadge({
    required this.label,
    required this.up,
    this.inverted = false,
  });

  final String label;
  final bool up;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final (color, bg) = inverted
        ? (AppColors.onAccent, AppColors.onAccent.withValues(alpha: 0.2))
        : up
        ? (AppColors.statusCompleted, AppColors.statusCompletedBg)
        : (AppColors.statusCancelled, AppColors.statusCancelledBg);

    final icon = up ? Icons.trending_up_rounded : Icons.trending_down_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Mini sparkline chart
// -----------------------------------------------------------------------------
class _SparklineChart extends StatelessWidget {
  const _SparklineChart({required this.data, required this.color});

  final List<double> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final maxVal = data.reduce((a, b) => a > b ? a : b);
    final minVal = data.reduce((a, b) => a < b ? a : b);
    final range = maxVal - minVal;
    final normalizedData = range > 0
        ? data.map((v) => (v - minVal) / range).toList()
        : data.map((_) => 0.5).toList();

    return CustomPaint(
      size: Size.infinite,
      painter: _SparklinePainter(data: normalizedData, color: color),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.data, required this.color});

  final List<double> data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    final stepX = size.width / (data.length - 1);

    for (var i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y =
          size.height - (data[i] * size.height * 0.8) - (size.height * 0.1);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.color != color;
  }
}

// -----------------------------------------------------------------------------
// Skeleton shimmer
// -----------------------------------------------------------------------------
class _StatCardSkeleton extends StatelessWidget {
  const _StatCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceElevated,
      highlightColor: AppColors.border,
      child: Container(
        height: 148,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
    );
  }
}
