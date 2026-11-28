import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/sync_manager.dart';
import 'agenda_model.dart';

class AgendaRepository {
  AgendaRepository({
    required this.dio,
    required this.db,
    required this.syncManager,
  });

  final Dio dio;
  final AppDatabase db;
  final SyncManager syncManager;
  final _uuid = const Uuid();

  /// GET /api/agendas
  Future<List<Agenda>> fetchAgendas() async {
    try {
      final response = await dio.get('/api/agendas');
      final data = response.data['data'];
      if (data == null) return [];

      final items = (data as List<dynamic>)
          .map((e) => Agenda.fromJson(e as Map<String, dynamic>))
          .toList();

      final database = await db.database;
      for (final item in items) {
        await database.insert(
          'local_agendas',
          {
            'id': item.id,
            'title': item.title,
            'description': item.description,
            'date': item.startDate?.toIso8601String() ?? '',
            'is_completed': item.status == 'completed' ? 1 : 0,
            'sync_status': 'synced',
            'updated_at': DateTime.now().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      return items;
    } catch (_) {
      return await _fetchLocalAgendas();
    }
  }

  Future<List<Agenda>> _fetchLocalAgendas() async {
    final database = await db.database;
    final rows = await database.query('local_agendas', orderBy: 'date ASC');

    return rows.map((row) {
      final rawDate = row['date'] as String?;
      final date = (rawDate != null && rawDate.isNotEmpty)
          ? DateTime.parse(rawDate)
          : null;
      return Agenda(
        id: row['id'] as String,
        title: row['title'] as String,
        description: row['description'] as String? ?? '',
        startDate: date,
        endDate: date?.add(const Duration(hours: 1)),
        status: (row['is_completed'] as int) == 1 ? 'completed' : 'pending',
        members: const [],
      );
    }).toList();
  }

  /// POST /api/agendas — startDate & endDate opsional
  Future<Agenda> createAgenda({
    required String title,
    required String description,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final newId = _uuid.v4();
    final now = DateTime.now().toIso8601String();

    final payload = <String, dynamic>{
      'id': newId,
      'title': title,
      'description': description,
      if (startDate != null) 'start_date': startDate.toUtc().toIso8601String(),
      if (endDate != null) 'end_date': endDate.toUtc().toIso8601String(),
    };

    final database = await db.database;
    await database.insert('local_agendas', {
      'id': newId,
      'title': title,
      'description': description,
      'date': startDate?.toIso8601String() ?? '',
      'is_completed': 0,
      'sync_status': 'pending',
      'updated_at': now,
    });

    try {
      final response = await dio.post('/api/agendas', data: payload);
      final created =
          Agenda.fromJson(response.data['data'] as Map<String, dynamic>);
      await database.update('local_agendas', {'sync_status': 'synced'},
          where: 'id = ?', whereArgs: [created.id]);
      return created;
    } catch (_) {
      await syncManager.queueChange(
        entityType: 'agenda',
        action: 'CREATE',
        payload: payload,
      );
      return Agenda(
        id: newId,
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
        status: 'pending',
        members: const [],
      );
    }
  }

  /// PUT /api/agendas/:id — startDate & endDate opsional
  Future<Agenda> updateAgenda({
    required String id,
    required String title,
    required String description,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    // Kirim empty string agar backend tahu untuk clear tanggal
    // Backend handle: '' → set nil (hapus jadwal)
    final payload = <String, dynamic>{
      'title': title,
      'description': description,
      'start_date':
          startDate != null ? startDate.toUtc().toIso8601String() : '',
      'end_date': endDate != null ? endDate.toUtc().toIso8601String() : '',
    };

    final database = await db.database;
    await database.update(
      'local_agendas',
      {
        'title': title,
        'description': description,
        'date': startDate?.toIso8601String() ?? '',
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    try {
      final response = await dio.put('/api/agendas/$id', data: payload);
      final updated =
          Agenda.fromJson(response.data['data'] as Map<String, dynamic>);
      await database.update('local_agendas', {'sync_status': 'synced'},
          where: 'id = ?', whereArgs: [id]);
      return updated;
    } catch (_) {
      await syncManager.queueChange(
        entityType: 'agenda',
        action: 'UPDATE',
        payload: {'id': id, ...payload},
      );
      return Agenda(
        id: id,
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
        status: 'pending',
        members: const [],
      );
    }
  }

  /// PUT /api/agendas/:id/status
  Future<Agenda> updateStatus({
    required String id,
    required String status,
  }) async {
    final isCompleted = status == 'completed' ? 1 : 0;
    final database = await db.database;
    await database.update(
      'local_agendas',
      {'is_completed': isCompleted, 'sync_status': 'pending'},
      where: 'id = ?',
      whereArgs: [id],
    );

    try {
      final response =
          await dio.put('/api/agendas/$id/status', data: {'status': status});
      return Agenda.fromJson(response.data['data'] as Map<String, dynamic>);
    } catch (_) {
      await syncManager.queueChange(
        entityType: 'agenda',
        action: 'UPDATE_STATUS',
        payload: {'id': id, 'status': status},
      );
      final rows = await database
          .query('local_agendas', where: 'id = ?', whereArgs: [id]);
      final rawDate = rows.isNotEmpty ? rows.first['date'] as String? : null;
      final date = (rawDate != null && rawDate.isNotEmpty)
          ? DateTime.parse(rawDate)
          : null;
      return Agenda(
        id: id,
        title: rows.isNotEmpty ? rows.first['title'] as String : 'Agenda',
        description:
            rows.isNotEmpty ? rows.first['description'] as String? ?? '' : '',
        startDate: date,
        endDate: date?.add(const Duration(hours: 1)),
        status: status,
        members: const [],
      );
    }
  }

  /// DELETE /api/agendas/:id
  Future<void> deleteAgenda(String id) async {
    final database = await db.database;
    await database.delete('local_agendas', where: 'id = ?', whereArgs: [id]);

    try {
      await dio.delete('/api/agendas/$id');
    } catch (_) {
      await syncManager.queueChange(
        entityType: 'agenda',
        action: 'DELETE',
        payload: {'id': id},
      );
    }
  }

  /// POST /api/agendas/:id/members
  Future<void> addMember({
    required String agendaId,
    required String email,
  }) async {
    try {
      await dio.post('/api/agendas/$agendaId/members', data: {'email': email});
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> pushPendingChanges() async {
    return await syncManager.syncPendingQueue();
  }
}

final agendaRepositoryProvider = Provider<AgendaRepository>((ref) {
  return AgendaRepository(
    dio: ref.watch(dioProvider),
    db: AppDatabase.instance,
    syncManager: ref.watch(syncManagerProvider),
  );
});
