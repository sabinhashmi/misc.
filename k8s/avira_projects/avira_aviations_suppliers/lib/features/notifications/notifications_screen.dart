import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/models/models.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

final _df = DateFormat('dd MMM yyyy');

String _relativeTime(DateTime dt) {
  final d = DateTime.now().difference(dt);
  if (d.inSeconds < 60) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return _df.format(dt);
}

(IconData, Color) _iconForType(NotificationType t) => switch (t) {
  NotificationType.orderNew => (LucideIcons.plus, AppColors.statusInProgress),
  NotificationType.orderAccepted => (
    LucideIcons.checkCircle2,
    AppColors.statusCompleted,
  ),
  NotificationType.orderCompleted => (
    LucideIcons.check,
    AppColors.statusCompleted,
  ),
  NotificationType.payment => (LucideIcons.banknote, AppColors.purple),
  NotificationType.alert => (
    LucideIcons.alertTriangle,
    AppColors.statusWarning,
  ),
  NotificationType.system => (LucideIcons.settings, AppColors.inkMuted),
  NotificationType.orderCancelled => (
    LucideIcons.xCircle,
    AppColors.statusCancelled,
  ),
};

bool _matchesTab(NotificationModel n, int tab) => switch (tab) {
  1 => !n.isRead,
  2 =>
    n.type == NotificationType.orderNew ||
        n.type == NotificationType.orderAccepted ||
        n.type == NotificationType.orderCompleted,
  3 => n.type == NotificationType.system,
  4 => n.type == NotificationType.alert,
  _ => true,
};

// ---------------------------------------------------------------------------
// NotificationsScreen
// ---------------------------------------------------------------------------

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _tab = 0;

  void _onNotifTap(BuildContext context, NotificationModel n) async {
    // Mark as read
    if (!n.isRead) {
      try {
        await markNotificationRead(n.id);
      } catch (_) {}
    }
    // Navigate to relevant order if available
    if (n.orderId != null && context.mounted) {
      final order = ref
          .read(ordersProvider)
          .whenOrNull(
            data: (orders) {
              try {
                return orders.firstWhere((o) => o.id == n.orderId);
              } catch (_) {
                return null;
              }
            },
          );
      if (order != null && context.mounted) {
        ref.read(selectedOrderProvider.notifier).state = order;
        context.go('/orders');
      } else if (context.mounted) {
        context.go('/orders');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifAsync = ref.watch(notificationsProvider);
    final hasUnread =
        notifAsync.whenOrNull(data: (list) => list.any((n) => !n.isRead)) ??
        false;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DSPageHeader(
            title: 'Notifications',
            actions: [
              if (hasUnread)
                DSButton(
                  label: 'Mark all read',
                  variant: ButtonVariant.ghost,
                  size: ButtonSize.sm,
                  icon: const Icon(LucideIcons.checkCheck, size: 14),
                  onPressed: () async {
                    final uid = ref.read(authStateProvider).valueOrNull?.id;
                    if (uid == null) return;
                    try {
                      await markAllNotificationsRead(uid);
                    } catch (_) {}
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          DSTabs(
            tabs: const ['All', 'Unread', 'Orders', 'System', 'Alerts'],
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
            variant: TabVariant.pill,
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: notifAsync.when(
              loading: () => _LoadingList(),
              error: (e, _) => DSEmptyState(
                icon: LucideIcons.alertCircle,
                title: 'Failed to load',
                description: e.toString(),
              ),
              data: (all) {
                final filtered = all
                    .where((n) => _matchesTab(n, _tab))
                    .toList();

                if (filtered.isEmpty) {
                  return const DSEmptyState(
                    icon: LucideIcons.bellOff,
                    title: 'No notifications',
                    description: "You're all caught up",
                  );
                }

                final now = DateTime.now();
                final today = filtered
                    .where((n) => now.difference(n.timestamp).inHours < 24)
                    .toList();
                final thisWeek = filtered.where((n) {
                  final d = now.difference(n.timestamp);
                  return d.inHours >= 24 && d.inDays < 7;
                }).toList();
                final earlier = filtered
                    .where((n) => now.difference(n.timestamp).inDays >= 7)
                    .toList();

                return ListView(
                  children: [
                    if (today.isNotEmpty) ...[
                      const _GroupHeader(label: 'Today'),
                      ...today.asMap().entries.map(
                        (e) => _NotifItem(
                          n: e.value,
                          index: e.key,
                          onTap: () => _onNotifTap(context, e.value),
                        ),
                      ),
                    ],
                    if (thisWeek.isNotEmpty) ...[
                      const _GroupHeader(label: 'This Week'),
                      ...thisWeek.asMap().entries.map(
                        (e) => _NotifItem(
                          n: e.value,
                          index: e.key,
                          onTap: () => _onNotifTap(context, e.value),
                        ),
                      ),
                    ],
                    if (earlier.isNotEmpty) ...[
                      const _GroupHeader(label: 'Earlier'),
                      ...earlier.asMap().entries.map(
                        (e) => _NotifItem(
                          n: e.value,
                          index: e.key,
                          onTap: () => _onNotifTap(context, e.value),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, top: AppSpacing.md),
      child: Text(label, style: AppTypography.label),
    );
  }
}

class _NotifItem extends StatelessWidget {
  const _NotifItem({required this.n, required this.index, required this.onTap});
  final NotificationModel n;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _iconForType(n.type);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: DSNotificationItem(
        icon: icon,
        iconColor: color,
        title: n.title,
        body: n.body,
        timestamp: _relativeTime(n.timestamp),
        isUnread: !n.isRead,
        onTap: onTap,
      ),
    ).animate(delay: (index * 40).ms).fadeIn(duration: 250.ms);
  }
}

class _LoadingList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 8,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (_, _) => const DSSkeletonRow(),
    );
  }
}
