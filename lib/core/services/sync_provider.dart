import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';
import '../network/network_info.dart';
import 'sync_manager.dart';

class SyncState {
  const SyncState({
    required this.isOfflineMode,
    required this.pendingCount,
    required this.isSyncing,
    required this.lastSyncedAt,
    required this.isConnected,
  });

  final bool isOfflineMode;
  final int pendingCount;
  final bool isSyncing;
  final String? lastSyncedAt;
  final bool isConnected;

  SyncState copyWith({
    bool? isOfflineMode,
    int? pendingCount,
    bool? isSyncing,
    String? lastSyncedAt,
    bool? isConnected,
  }) {
    return SyncState(
      isOfflineMode: isOfflineMode ?? this.isOfflineMode,
      pendingCount: pendingCount ?? this.pendingCount,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}

class SyncNotifier extends StateNotifier<SyncState> {
  SyncNotifier({
    required this.db,
    required this.syncManager,
    required this.networkInfo,
  }) : super(const SyncState(
          isOfflineMode: false,
          pendingCount: 0,
          isSyncing: false,
          lastSyncedAt: null,
          isConnected: true,
        )) {
    _init();
  }

  final AppDatabase db;
  final SyncManager syncManager;
  final NetworkInfo networkInfo;
  StreamSubscription<bool>? _networkSub;
  StreamSubscription<void>? _queueSub;

  Future<void> _init() async {
    final offline = await db.isOfflineMode();
    final count = await db.getPendingQueueCount();
    final lastSynced = await db.getLastSyncedAt();
    final connected = await networkInfo.isConnected;

    state = state.copyWith(
      isOfflineMode: offline,
      pendingCount: count,
      lastSyncedAt: lastSynced.isNotEmpty ? lastSynced : null,
      isConnected: connected,
    );

    _networkSub = networkInfo.onConnectivityChanged.listen((connected) async {
      state = state.copyWith(isConnected: connected);
      if (connected && !state.isOfflineMode && state.pendingCount > 0) {
        syncNow();
      }
    });

    _queueSub = syncManager.onQueueChanged.listen((_) {
      refresh();
    });
  }

  Future<void> refresh() async {
    final offline = await db.isOfflineMode();
    final count = await db.getPendingQueueCount();
    final lastSynced = await db.getLastSyncedAt();
    final connected = await networkInfo.isConnected;

    state = state.copyWith(
      isOfflineMode: offline,
      pendingCount: count,
      lastSyncedAt: lastSynced.isNotEmpty ? lastSynced : null,
      isConnected: connected,
    );
  }

  Future<void> toggleOfflineMode(bool enabled) async {
    state = state.copyWith(isOfflineMode: enabled);
    await syncManager.toggleOfflineMode(enabled);
    await refresh();
  }

  Future<bool> syncNow() async {
    if (state.isSyncing) return false;
    state = state.copyWith(isSyncing: true);

    try {
      final success = await syncManager.syncPendingQueue();
      await refresh();
      state = state.copyWith(isSyncing: false);
      return success;
    } catch (_) {
      state = state.copyWith(isSyncing: false);
      return false;
    }
  }

  @override
  void dispose() {
    _networkSub?.cancel();
    _queueSub?.cancel();
    super.dispose();
  }
}

final syncNotifierProvider =
    StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  return SyncNotifier(
    db: AppDatabase.instance,
    syncManager: ref.watch(syncManagerProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});
