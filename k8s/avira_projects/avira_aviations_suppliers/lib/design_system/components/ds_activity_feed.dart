import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A single event in [DSActivityFeed].
class ActivityEvent {
  const ActivityEvent({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.timestamp,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String timestamp;
}

/// A vertical activity timeline with staggered entrance animation.
///
/// Usage:
/// ```dart
/// DSActivityFeed(
///   events: [
///     ActivityEvent(
///       icon: Icons.check_circle_outline,
///       iconColor: AppColors.statusCompleted,
///       title: 'Order #AVR-2024 completed',
///       subtitle: 'Payment released to supplier',
///       timestamp: '10:32 AM',
///     ),
///   ],
/// )
/// ```
class DSActivityFeed extends StatelessWidget {
  const DSActivityFeed({super.key, required this.events});

  final List<ActivityEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const DSEmptyState(
        icon: Icons.timeline_outlined,
        title: 'No activity yet',
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(events.length, (i) {
        final event = events[i];
        final isLast = i == events.length - 1;

        return _ActivityRow(event: event, showLine: !isLast)
            .animate(delay: (i * 60).ms)
            .fadeIn(duration: 300.ms)
            .slideY(
              begin: 0.15,
              end: 0,
              duration: 300.ms,
              curve: Curves.easeOut,
            );
      }),
    );
  }
}

// -----------------------------------------------------------------------------
// Single activity row
// -----------------------------------------------------------------------------
class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.event, required this.showLine});

  final ActivityEvent event;
  final bool showLine;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ----- Left column: icon + connecting line -----
          SizedBox(
            width: 36,
            child: Column(
              children: [
                // Icon circle
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: event.iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Icon(event.icon, size: 16, color: event.iconColor),
                ),
                // Connecting line
                if (showLine)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxs,
                      ),
                      color: AppColors.borderSubtle,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: AppSpacing.sm),

          // ----- Right column: text content -----
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: showLine ? AppSpacing.md : 0,
                top: 2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(event.title, style: AppTypography.body),
                        if (event.subtitle != null) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            event.subtitle!,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(event.timestamp, style: AppTypography.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
