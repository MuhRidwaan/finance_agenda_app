import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'notification_model.dart';

class NotificationRepository {
  const NotificationRepository({required this.dio});

  final Dio dio;

  /// GET /api/notifications
  Future<List<AppNotification>> fetchNotifications() async {
    final response = await dio.get('/api/notifications');
    final data = response.data['data'];
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// PUT /api/notifications/:id/read
  Future<void> markAsRead(String id) async {
    await dio.put('/api/notifications/$id/read');
  }

  /// PUT /api/notifications/read-all
  Future<void> markAllAsRead() async {
    await dio.put('/api/notifications/read-all');
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(dio: ref.watch(dioProvider));
});
