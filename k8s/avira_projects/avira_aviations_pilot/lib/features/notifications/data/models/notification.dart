import 'package:avira_aviations/core/design_system/design_system.dart';
import 'package:flutter/material.dart';

class AppNotification {
  final String id;
  final String title;
  final String content;
  final String type;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.title,
    required this.content,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['body'] as String? ?? json['content'] as String? ?? '',
      type: json['type'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  IconData get icon {
    switch (type) {
      case 'order_new':
      case 'new_request':
        return Icons.add_circle_outline;
      case 'order_accepted':
      case 'request_accepted':
      case 'accepted':
      case 'in_progress':
      case 'delivery_confirmed':
        return Icons.check_circle_outline;
      case 'request_rejected':
      case 'order_rejected':
      case 'rejected':
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'info_requested':
        return Icons.help_outline;
      case 'info_responded':
        return Icons.info_outline;
      case 'order_completed':
      case 'completed':
        return Icons.done_all;
      default:
        return Icons.notifications_none;
    }
  }

  Color get color {
    switch (type) {
      case 'order_accepted':
      case 'request_accepted':
      case 'accepted':
      case 'order_completed':
      case 'completed':
      case 'in_progress':
      case 'delivery_confirmed':
        return AppColors.success;
      case 'request_rejected':
      case 'order_rejected':
      case 'rejected':
      case 'cancelled':
        return AppColors.error;
      case 'info_requested':
        return AppColors.warning;
      case 'order_new':
      case 'new_request':
      case 'info_responded':
        return AppColors.info;
      default:
        return AppColors.inkMuted;
    }
  }
}
