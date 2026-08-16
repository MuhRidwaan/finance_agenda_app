import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/dio_client.dart';
import 'saving_model.dart';

class SavingRepository {
  const SavingRepository({required this.dio});

  final Dio dio;

  /// GET /api/savings
  Future<List<SavingGoal>> fetchGoals() async {
    final response = await dio.get('/api/savings');
    final data = response.data['data'];
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => SavingGoal.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/savings
  Future<SavingGoal> createGoal({
    required String title,
    required double targetAmount,
    required DateTime deadline,
  }) async {
    final response = await dio.post('/api/savings', data: {
      'title': title,
      'target_amount': targetAmount,
      'deadline': DateFormat('yyyy-MM-dd').format(deadline),
    });
    return SavingGoal.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /api/savings/:id
  Future<SavingGoal> updateGoal({
    required String id,
    required String title,
    required double targetAmount,
    required DateTime deadline,
  }) async {
    final response = await dio.put('/api/savings/$id', data: {
      'title': title,
      'target_amount': targetAmount,
      'deadline': DateFormat('yyyy-MM-dd').format(deadline),
    });
    return SavingGoal.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/savings/:id
  Future<void> deleteGoal(String id) async {
    await dio.delete('/api/savings/$id');
  }

  /// POST /api/savings/:id/contribute
  Future<void> contribute({
    required String goalId,
    required double amount,
    required DateTime date,
  }) async {
    await dio.post('/api/savings/$goalId/contribute', data: {
      'amount': amount,
      'date': DateFormat('yyyy-MM-dd').format(date),
    });
  }

  /// POST /api/savings/:id/withdraw
  Future<void> withdraw({
    required String goalId,
    required double amount,
    required DateTime date,
  }) async {
    await dio.post('/api/savings/$goalId/withdraw', data: {
      'amount': amount,
      'date': DateFormat('yyyy-MM-dd').format(date),
    });
  }

  /// POST /api/savings/:id/members — kirim email bukan user_id
  Future<void> addMember({
    required String goalId,
    required String email,
  }) async {
    await dio.post('/api/savings/$goalId/members', data: {'email': email});
  }

  /// GET /api/savings/:id/contributions
  Future<List<dynamic>> fetchContributions(String goalId) async {
    final response = await dio.get('/api/savings/$goalId/contributions');
    final data = response.data['data'];
    if (data is List) {
      return data;
    } else if (data is Map<String, dynamic> && data['history'] is List) {
      return data['history'] as List<dynamic>;
    }
    return [];
  }
}

final savingRepositoryProvider = Provider<SavingRepository>((ref) {
  return SavingRepository(dio: ref.watch(dioProvider));
});
