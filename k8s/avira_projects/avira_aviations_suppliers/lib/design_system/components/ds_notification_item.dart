import 'package:flutter/material.dart';
import 'package:avira_aviations_suppliers/design_system/index.dart';

/// A single notification list item.
///
/// Unread items display a small blue dot on the right edge and a faintly
/// elevated background. Supports hover state highlighting.
///
/// Usage:
/// ```dart
/// DSNotificationItem(
///   icon: Icons.local_gas_station_outlined,
///   iconColor: AppColors.statusInProgress,
///   title: 'New Fuel Request',
///   body: 'Order AVR-20240301-A1B2 received from PIC.',
///   timestamp: '2 min ago',
///   isUnread: true,
///   onTap: () {},
/// )
/// ```
class DSNotificationItem extends StatefulWidget {
  const DSNotificationItem({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isUnread = false,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final String timestamp;
  final bool isUnread;
  final VoidCallback? onTap;

  @override
  State<DSNotificationItem> createState() => _DSNotificationItemState();
}

class _DSNotificationItemState extends State<DSNotificationItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          color: _hovered
              ? AppColors.surfaceElevated
              : widget.isUnread
              ? AppColors.surface
              : Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ----- Icon bubble -----
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: widget.iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Icon(widget.icon, size: 18, color: widget.iconColor),
              ),

              const SizedBox(width: AppSpacing.sm),

              // ----- Content -----
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: AppTypography.body.copyWith(
                              fontWeight: widget.isUnread
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(widget.timestamp, style: AppTypography.caption),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      widget.body,
                      style: AppTypography.bodyMuted.copyWith(fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // ----- Unread dot -----
              if (widget.isUnread) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
