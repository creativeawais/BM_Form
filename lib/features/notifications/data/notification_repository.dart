import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/app_notification.dart';

class NotificationRepository {
  NotificationRepository(this._client);

  final SupabaseClient _client;

  static const pageSize = 20;

  Future<List<AppNotification>> fetchNotifications({required String farmId, required int page}) async {
    final data = await _client
        .from('notifications')
        .select()
        .eq('farm_id', farmId)
        .lte('scheduled_for', DateTime.now().toUtc().toIso8601String())
        .order('scheduled_for', ascending: false)
        .range(page * pageSize, page * pageSize + pageSize - 1);
    return (data as List).map((row) => AppNotification.fromMap(row as Map<String, dynamic>)).toList();
  }

  Future<int> fetchUnreadCount(String farmId) async {
    final data = await _client
        .from('notifications')
        .select('id')
        .eq('farm_id', farmId)
        .eq('is_read', false)
        .lte('scheduled_for', DateTime.now().toUtc().toIso8601String());
    return (data as List).length;
  }

  Future<void> markRead(String id) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id);
  }

  Future<void> markAllRead(String farmId) async {
    await _client.from('notifications').update({'is_read': true}).eq('farm_id', farmId).eq('is_read', false);
  }

  Future<void> delete(String id) async {
    await _client.from('notifications').delete().eq('id', id);
  }
}
