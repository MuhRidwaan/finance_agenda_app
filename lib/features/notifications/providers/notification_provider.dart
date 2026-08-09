import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notification_model.dart';
import '../data/notification_repository.dart';

class NotificationState {
  const NotificationState({
    this.notifications = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<AppNotification> notifications;
  final bool isLoading;
  final String? errorMessage;

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  NotificationState copyWith({
    List<AppNotification>? notifications,
    bool? isLoading,
    String? errorMessage,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier({required this.repository})
      : super(const NotificationState()) {
    fetchNotifications();
  }

  final NotificationRepository repository;

  Future<void> fetchNotifications() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await repository.fetchNotifications();
      // Terbaru di atas
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = state.copyWith(notifications: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Gagal memuat notifikasi.');
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await repository.markAsRead(id);
      // Optimistic update
      state = state.copyWith(
        notifications: state.notifications
            .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
            .toList(),
      );
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await repository.markAllAsRead();
      state = state.copyWith(
        notifications:
            state.notifications.map((n) => n.copyWith(isRead: true)).toList(),
      );
    } catch (_) {}
  }
}

final notificationNotifierProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  return NotificationNotifier(
      repository: ref.watch(notificationRepositoryProvider));
});
