import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:avira_aviations/features/notifications/data/models/notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications();
  Stream<List<AppNotification>> notificationsStream();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
}

class SupabaseNotificationRepository implements NotificationRepository {
  // Use Supabase.instance.client directly
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<List<AppNotification>> getNotifications() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final response = await _client
        .from('notifications')
        .select()
        .eq('recipient_profile_id', user.id)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => AppNotification.fromJson(json))
        .toList();
  }

  @override
  Stream<List<AppNotification>> notificationsStream() {
    final user = _client.auth.currentUser;
    if (user == null) return Stream.value([]);

    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('recipient_profile_id', user.id)
        .order('created_at', ascending: false)
        .map(
          (data) => data.map((json) => AppNotification.fromJson(json)).toList(),
        );
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  @override
  Future<void> markAllAsRead() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('recipient_profile_id', user.id)
        .eq('is_read', false);
  }
}
