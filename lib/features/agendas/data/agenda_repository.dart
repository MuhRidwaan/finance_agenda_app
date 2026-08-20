import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'agenda_model.dart';

class AgendaRepository {
  const AgendaRepository({required this.dio});

  final Dio dio;

  /// GET /api/agendas
  Future<List<Agenda>> fetchAgendas() async {
    final response = await dio.get('/api/agendas');
    final data = response.data['data'];
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => Agenda.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/agendas
  Future<Agenda> createAgenda({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await dio.post('/api/agendas', data: {
      'title': title,
      'description': description,
      'start_date': startDate.toUtc().toIso8601String(),
      'end_date': endDate.toUtc().toIso8601String(),
    });
    return Agenda.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /api/agendas/:id
  Future<Agenda> updateAgenda({
    required String id,
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await dio.put('/api/agendas/$id', data: {
      'title': title,
      'description': description,
      'start_date': startDate.toUtc().toIso8601String(),
      'end_date': endDate.toUtc().toIso8601String(),
    });
    return Agenda.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /api/agendas/:id/status
  Future<Agenda> updateStatus({
    required String id,
    required String status,
  }) async {
    final response = await dio.put('/api/agendas/$id/status', data: {
      'status': status,
    });
    return Agenda.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/agendas/:id
  Future<void> deleteAgenda(String id) async {
    await dio.delete('/api/agendas/$id');
  }

  /// POST /api/agendas/:id/members — kirim email bukan user_id
  Future<void> addMember({
    required String agendaId,
    required String email,
  }) async {
    await dio.post('/api/agendas/$agendaId/members', data: {'email': email});
  }
}

final agendaRepositoryProvider = Provider<AgendaRepository>((ref) {
  return AgendaRepository(dio: ref.watch(dioProvider));
});
