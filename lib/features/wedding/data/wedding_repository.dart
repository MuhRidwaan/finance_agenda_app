import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import 'wedding_models.dart';

class WeddingRepository {
  const WeddingRepository({required this.dio});

  final Dio dio;

  /// GET /api/wedding
  Future<WeddingOverview?> fetchWedding() async {
    final response = await dio.get('/api/wedding');
    final data = response.data['data'];
    if (data == null) return null;
    return WeddingOverview.fromJson(data as Map<String, dynamic>);
  }

  /// POST /api/wedding
  Future<void> createWedding({
    required String title,
    required String brideName,
    required String groomName,
    required DateTime weddingDate,
    String? venueName,
    double totalBudget = 0.0,
    String? notes,
    bool seedTemplate = true,
  }) async {
    await dio.post('/api/wedding', data: {
      'title': title,
      'bride_name': brideName,
      'groom_name': groomName,
      'wedding_date': weddingDate.toUtc().toIso8601String(),
      if (venueName != null && venueName.isNotEmpty) 'venue_name': venueName,
      'total_budget': totalBudget,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      'seed_template': seedTemplate,
    });
  }

  /// PUT /api/wedding
  Future<void> updateWedding(Map<String, dynamic> data) async {
    await dio.put('/api/wedding', data: data);
  }

  /// DELETE /api/wedding/:id
  Future<void> deleteWedding(String id) async {
    await dio.delete('/api/wedding/$id');
  }

  // ── Checklists ────────────────────────────────────────────────────────
  Future<void> addChecklist(Map<String, dynamic> data) async {
    await dio.post('/api/wedding/checklists', data: data);
  }

  Future<void> updateChecklist(String id, Map<String, dynamic> data) async {
    await dio.put('/api/wedding/checklists/$id', data: data);
  }

  Future<void> deleteChecklist(String id) async {
    await dio.delete('/api/wedding/checklists/$id');
  }

  // ── Budgets ───────────────────────────────────────────────────────────
  Future<void> addBudget(Map<String, dynamic> data) async {
    await dio.post('/api/wedding/budgets', data: data);
  }

  Future<void> updateBudget(String id, Map<String, dynamic> data) async {
    await dio.put('/api/wedding/budgets/$id', data: data);
  }

  Future<void> deleteBudget(String id) async {
    await dio.delete('/api/wedding/budgets/$id');
  }

  // ── Guests ────────────────────────────────────────────────────────────
  Future<void> addGuest(Map<String, dynamic> data) async {
    await dio.post('/api/wedding/guests', data: data);
  }

  Future<void> updateGuest(String id, Map<String, dynamic> data) async {
    await dio.put('/api/wedding/guests/$id', data: data);
  }

  Future<void> deleteGuest(String id) async {
    await dio.delete('/api/wedding/guests/$id');
  }

  // ── Vendors ───────────────────────────────────────────────────────────
  Future<void> addVendor(Map<String, dynamic> data) async {
    await dio.post('/api/wedding/vendors', data: data);
  }

  Future<void> updateVendor(String id, Map<String, dynamic> data) async {
    await dio.put('/api/wedding/vendors/$id', data: data);
  }

  Future<void> deleteVendor(String id) async {
    await dio.delete('/api/wedding/vendors/$id');
  }

  // ── Timelines ─────────────────────────────────────────────────────────
  Future<void> addTimeline(Map<String, dynamic> data) async {
    await dio.post('/api/wedding/timelines', data: data);
  }

  Future<void> updateTimeline(String id, Map<String, dynamic> data) async {
    await dio.put('/api/wedding/timelines/$id', data: data);
  }

  Future<void> deleteTimeline(String id) async {
    await dio.delete('/api/wedding/timelines/$id');
  }

  // ── Members ───────────────────────────────────────────────────────────
  /// POST /api/wedding/:id/members - Invite by email
  Future<void> inviteMember(String weddingId, String email) async {
    await dio.post('/api/wedding/$weddingId/members', data: {
      'email': email,
    });
  }

  /// GET /api/wedding/:id/members - List all members
  Future<List<WeddingMember>> getMembers(String weddingId) async {
    final response = await dio.get('/api/wedding/$weddingId/members');
    final data = response.data['data'] as List<dynamic>?;
    if (data == null) return [];
    return data
        .map((e) => WeddingMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// DELETE /api/wedding/:id/members/:userID - Remove member
  Future<void> removeMember(String weddingId, String userId) async {
    await dio.delete('/api/wedding/$weddingId/members/$userId');
  }
}

final weddingRepositoryProvider = Provider<WeddingRepository>((ref) {
  return WeddingRepository(dio: ref.watch(dioProvider));
});
