import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Visual variant of a [DSBadge].
enum BadgeVariant {
  pending,
  inProgress,
  completed,
  cancelled,
  warning,
  neutral,
  accent,
}

/// A status badge pill widget with an optional pulsing leading dot.
///
/// Usage:
/// ```dart
/// DSBadge(label: 'In Progress', variant: BadgeVariant.inProgress)
/// ```
class DSBadge extends StatelessWidget {
  const DSBadge({
    super.key,
    required this.label,
    required this.variant,
    this.showDot = true,
  });

  final String label;
  final BadgeVariant variant;

  /// Whether to show the leading status dot.
  /// The inProgress dot pulses; all others are static.
  final bool showDot;

  Color get _bg {
    return switch (variant) {
      BadgeVariant.pending => AppColors.statusPendingBg,
      BadgeVariant.inProgress => AppColors.statusInProgressBg,
      BadgeVariant.completed => AppColors.statusCompletedBg,
      BadgeVariant.cancelled => AppColors.statusCancelledBg,
      BadgeVariant.warning => AppColors.statusWarningBg,
      BadgeVariant.neutral => AppColors.surfaceElevated,
      BadgeVariant.accent => AppColors.accentSubtle,
    };
  }

  Color get _fg {
    return switch (variant) {
      BadgeVariant.pending => AppColors.statusPending,
      BadgeVariant.inProgress => AppColors.statusInProgress,
      BadgeVariant.completed => AppColors.statusCompleted,
      BadgeVariant.cancelled => AppColors.statusCancelled,
      BadgeVariant.warning => AppColors.statusWarning,
      BadgeVariant.neutral => AppColors.inkMuted,
      BadgeVariant.accent => AppColors.accent,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            if (variant == BadgeVariant.inProgress)
              _PulsingDot(color: _fg)
            else
              _StaticDot(color: _fg),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: AppTypography.caption.copyWith(
                color: _fg,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Internal: static dot
// -----------------------------------------------------------------------------
class _StaticDot extends StatelessWidget {
  const _StaticDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

// -----------------------------------------------------------------------------
// Internal: pulsing dot (for inProgress)
// -----------------------------------------------------------------------------
class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color});

  final Color color;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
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
      begin: 0.25,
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
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}
