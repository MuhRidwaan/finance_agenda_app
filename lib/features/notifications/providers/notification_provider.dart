import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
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
  NotificationNotifier({
    required this.repository,
    required this.localNotificationService,
  }) : super(const NotificationState()) {
    fetchNotifications();
    _startAutoPolling();
  }

  final NotificationRepository repository;
  final LocalNotificationService localNotificationService;

  final Set<String> _knownIds = {};
  Timer? _timer;

  void _startAutoPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      fetchNotifications(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> fetchNotifications({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, errorMessage: null);
    }
    try {
      final list = await repository.fetchNotifications();
      // Terbaru di atas
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // Trigger notifikasi pop-up sistem untuk notifikasi baru yang unread
      for (final n in list) {
        if (!n.isRead && !_knownIds.contains(n.id)) {
          // Jika notifikasi ini baru pertama kali muncul, tampilkan notifikasi sistem Android
          if (_knownIds.isNotEmpty) {
            localNotificationService.showNotification(
              id: n.id.hashCode,
              title: n.title,
              body: n.message,
            );
          }
          _knownIds.add(n.id);
        }
      }

      // Pastikan semua id tercatat
      for (final n in list) {
        _knownIds.add(n.id);
      }

      state = state.copyWith(notifications: list, isLoading: false);
    } catch (_) {
      if (!silent) {
        state = state.copyWith(
            isLoading: false, errorMessage: 'Gagal memuat notifikasi.');
      }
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
    repository: ref.watch(notificationRepositoryProvider),
    localNotificationService: ref.watch(localNotificationServiceProvider),
  );
});
