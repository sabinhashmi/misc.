import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:avira_aviations/features/notifications/data/providers/notification_provider.dart';
import 'package:avira_aviations/features/notifications/data/models/notification.dart';

// Coral accent colour matching the design system
const Color _coral = AppColors.coral;

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);

    return notificationsAsync.when(
      data: (notifications) {
        final hasUnread = notifications.any((n) => !n.isRead);
        final groups = _groupByDate(notifications);

        return Column(
          children: [
            AviAppBar(
              title: 'Notifications',
              actions: hasUnread
                  ? [
                      TextButton(
                        onPressed: () => ref
                            .read(notificationRepositoryProvider)
                            .markAllAsRead(),
                        child: Text(
                          'Mark all read',
                          style: AppTextStyles.label.copyWith(
                            color: _coral,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ]
                  : null,
            ),
            Expanded(
              child: ColoredBox(
                color: AppColors.canvas,
                child: notifications.isEmpty
                    ? _buildEmptyState()
                    : CustomScrollView(
                        slivers: [
                          const SliverToBoxAdapter(
                            child: SizedBox(height: AppSpacing.md),
                          ),

                          for (final entry in groups.entries) ...[
                            // Section header
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  AppSpacing.xs,
                                ),
                                child: Text(
                                  entry.key.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.inkMuted,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ),

                            // Notification tiles for this group
                            SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.md,
                                    0,
                                    AppSpacing.md,
                                    8,
                                  ),
                                  child:
                                      _NotificationTile(
                                            notification: entry.value[index],
                                          )
                                          .animate(delay: (index * 40).ms)
                                          .fadeIn(
                                            duration: 280.ms,
                                            curve: Curves.easeOut,
                                          ),
                                ),
                                childCount: entry.value.length,
                              ),
                            ),
                          ],

                          const SliverToBoxAdapter(
                            child: SizedBox(height: AppSpacing.xxl),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );
      },
      loading: () => Column(
        children: [
          const AviAppBar(title: 'Notifications'),
          Expanded(child: _NotificationsLoadingState()),
        ],
      ),
      error: (_, _) => Column(
        children: [
          const AviAppBar(title: 'Notifications'),
          Expanded(
            child: Center(
              child: AppCard(
                child: Text(
                  'Unable to load notifications',
                  style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Groups notifications into Today / Yesterday / date string buckets,
  /// preserving sort order within each group.
  Map<String, List<AppNotification>> _groupByDate(
    List<AppNotification> notifications,
  ) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));

    final Map<String, List<AppNotification>> groups = {};

    for (final n in notifications) {
      final String key;
      if (n.createdAt.isAfter(todayStart)) {
        key = 'Today';
      } else if (n.createdAt.isAfter(yesterdayStart)) {
        key = 'Yesterday';
      } else {
        // Format as a readable date string
        final months = [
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
        key = '${n.createdAt.day} ${months[n.createdAt.month - 1]}';
      }
      groups.putIfAbsent(key, () => []).add(n);
    }

    // Preserve display order: Today → Yesterday → earlier dates
    final ordered = <String, List<AppNotification>>{};
    if (groups.containsKey('Today')) ordered['Today'] = groups['Today']!;
    if (groups.containsKey('Yesterday')) {
      ordered['Yesterday'] = groups['Yesterday']!;
    }
    for (final key in groups.keys) {
      if (key != 'Today' && key != 'Yesterday') {
        ordered[key] = groups[key]!;
      }
    }
    return ordered;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    LucideIcons.bellOff,
                    size: 36,
                    color: AppColors.inkMuted,
                  ),
                )
                .animate()
                .fadeIn(duration: 400.ms, curve: Curves.easeOut)
                .scale(
                  begin: const Offset(0.85, 0.85),
                  end: const Offset(1.0, 1.0),
                  duration: 400.ms,
                  curve: Curves.easeOutBack,
                ),
            const SizedBox(height: AppSpacing.lg),
            Text('No notifications yet', style: AppTextStyles.h3)
                .animate(delay: 150.ms)
                .fadeIn(duration: 300.ms, curve: Curves.easeOut)
                .slideY(
                  begin: 0.1,
                  end: 0,
                  duration: 300.ms,
                  curve: Curves.easeOutCubic,
                ),
            const SizedBox(height: AppSpacing.xs),
            Text(
                  'Order updates and alerts\nwill appear here',
                  style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
                  textAlign: TextAlign.center,
                )
                .animate(delay: 250.ms)
                .fadeIn(duration: 300.ms, curve: Curves.easeOut),
          ],
        ),
      ),
    );
  }
}

// ─── Notification Tile ────────────────────────────────────────────────────────

class _NotificationTile extends ConsumerWidget {
  final AppNotification notification;

  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUnread = !notification.isRead;

    return GestureDetector(
      onTap: () {
        if (isUnread) {
          ref.read(notificationRepositoryProvider).markAsRead(notification.id);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 40x40 circle icon — navy primary bg, white icon
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(notification.icon, color: AppColors.white, size: 18),
            ),
            const SizedBox(width: AppSpacing.md),

            // Title + subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isUnread
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      // Time + unread dot column
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatTime(notification.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          if (isUnread) ...[
                            const SizedBox(height: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: _coral,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.content,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.inkMuted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Returns a human-readable time string. For today's notifications this shows
  /// the clock time (e.g. "14:32"); for yesterday/earlier the grouping header
  /// already conveys the day so we show a short relative label.
  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) {
      final h = date.hour.toString().padLeft(2, '0');
      final m = date.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    if (difference.inDays == 1) return 'Yesterday';
    return '${date.day}/${date.month}';
  }
}

// ─── Loading State ────────────────────────────────────────────────────────────

class _NotificationsLoadingState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 5,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) => const AppSkeleton(
        width: double.infinity,
        height: 72,
        borderRadius: AppDimensions.radiusMd,
      ),
    );
  }
}
