import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// Status of a single timeline step.
enum TimelineStepStatus { completed, active, pending }

/// Data model for a single step in [DSStatusTimeline].
class TimelineStep {
  const TimelineStep({
    required this.label,
    required this.status,
    this.subtitle,
    this.timestamp,
  });

  final String label;
  final String? subtitle;
  final String? timestamp;
  final TimelineStepStatus status;
}

/// A vertical status stepper that visualises an order's lifecycle.
///
/// Usage:
/// ```dart
/// DSStatusTimeline(
///   steps: [
///     TimelineStep(label: 'Order Placed', status: TimelineStepStatus.completed, timestamp: '10:32'),
///     TimelineStep(label: 'In Progress',  status: TimelineStepStatus.active,    timestamp: '10:45'),
///     TimelineStep(label: 'Completed',    status: TimelineStepStatus.pending),
///   ],
/// )
/// ```
class DSStatusTimeline extends StatelessWidget {
  const DSStatusTimeline({super.key, required this.steps});

  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(steps.length, (i) {
        final step = steps[i];
        final isLast = i == steps.length - 1;
        return _TimelineRow(step: step, showLine: !isLast);
      }),
    );
  }
}

// -----------------------------------------------------------------------------
// Single timeline row
// -----------------------------------------------------------------------------
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.showLine});

  final TimelineStep step;
  final bool showLine;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ----- Left column: dot + connecting line -----
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 3), // vertical alignment nudge
                _StepDot(status: step.status),
                if (showLine)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxs,
                      ),
                      color: step.status == TimelineStepStatus.completed
                          ? AppColors.statusCompleted.withValues(alpha: 0.4)
                          : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: AppSpacing.sm),

          // ----- Right column: content -----
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showLine ? AppSpacing.md : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.label,
                          style: AppTypography.body.copyWith(
                            color: step.status == TimelineStepStatus.pending
                                ? AppColors.inkSubtle
                                : AppColors.ink,
                            fontWeight: step.status == TimelineStepStatus.active
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        if (step.subtitle != null) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(step.subtitle!, style: AppTypography.caption),
                        ],
                      ],
                    ),
                  ),
                  if (step.timestamp != null)
                    Text(step.timestamp!, style: AppTypography.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Step dot
// -----------------------------------------------------------------------------
class _StepDot extends StatelessWidget {
  const _StepDot({required this.status});

  final TimelineStepStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      TimelineStepStatus.completed => Container(
        width: 16,
        height: 16,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.statusCompleted,
        ),
        child: const Icon(
          Icons.check_rounded,
          size: 10,
          color: AppColors.onAccent,
        ),
      ),
      TimelineStepStatus.active => _PulsingActiveDot(),
      TimelineStepStatus.pending => Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border, width: 2),
        ),
      ),
    };
  }
}

// -----------------------------------------------------------------------------
// Pulsing active dot
// -----------------------------------------------------------------------------
class _PulsingActiveDot extends StatefulWidget {
  @override
  State<_PulsingActiveDot> createState() => _PulsingActiveDotState();
}

class _PulsingActiveDotState extends State<_PulsingActiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _scale = Tween<double>(
      begin: 0.85,
      end: 1.15,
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
      animation: _scale,
      builder: (_, _) => Transform.scale(
        scale: _scale.value,
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent,
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.4),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
