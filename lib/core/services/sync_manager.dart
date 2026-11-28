import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../network/dio_client.dart';
import '../network/network_info.dart';

class SyncManager {
  SyncManager({
    required this.db,
    required this.dio,
    required this.networkInfo,
  });

  final AppDatabase db;
  final Dio dio;
  final NetworkInfo networkInfo;
  final _uuid = const Uuid();
  final _queueChangeController = StreamController<void>.broadcast();
  Stream<void> get onQueueChanged => _queueChangeController.stream;

  /// Menambahkan item perubahan (create/update/delete) ke antrean offline
  Future<void> queueChange({
    required String entityType, // 'transaction' | 'agenda'
    required String action,     // 'CREATE' | 'UPDATE' | 'DELETE'
    required Map<String, dynamic> payload,
  }) async {
    final database = await db.database;
    final queueId = _uuid.v4();
    final now = DateTime.now().toIso8601String();

    await database.insert('sync_queue', {
      'id': queueId,
      'entity_type': entityType,
      'action': action,
      'payload': jsonEncode(payload),
      'created_at': now,
    });

    _queueChangeController.add(null);

    // Pemicu sync jika ada internet
    if (await networkInfo.isConnected) {
      syncPendingQueue();
    }
  }

  /// Memproses pengiriman antrean lokal HP ke server Go API
  Future<bool> syncPendingQueue() async {
    if (!await networkInfo.isConnected) return false;

    // Jika mode offline dikunci oleh pengguna, lewati auto sync
    if (await db.isOfflineMode()) return false;

    final database = await db.database;
    final queueItems = await database.query('sync_queue', orderBy: 'created_at ASC');

    if (queueItems.isEmpty) return true;

    try {
      final itemsToSync = queueItems.map((item) {
        return {
          'id': item['id'],
          'entity_type': item['entity_type'],
          'action': item['action'],
          'payload': jsonDecode(item['payload'] as String),
          'created_at': item['created_at'],
        };
      }).toList();

      final response = await dio.post('/api/sync/bulk', data: {
        'items': itemsToSync,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Hapus antrean yang sudah sukses terkirim
        final idsToDelete = queueItems.map((e) => e['id'] as String).toList();
        for (final id in idsToDelete) {
          await database.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
        }
        await db.setLastSyncedAt(DateTime.now().toIso8601String());
        _queueChangeController.add(null);
        return true;
      }
    } catch (_) {
      // Jika terjadi kesalahan jaringan / server down, antrean tetap tersimpan di SQLite
    }
    return false;
  }

  /// Toggle mode offline manual
  Future<void> toggleOfflineMode(bool enabled) async {
    await db.setOfflineMode(enabled);
    if (!enabled) {
      await syncPendingQueue();
    }
  }
}

final syncManagerProvider = Provider<SyncManager>((ref) {
  return SyncManager(
    db: AppDatabase.instance,
    dio: ref.watch(dioProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});
