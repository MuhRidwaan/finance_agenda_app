import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'budget_model.dart';

class BudgetRepository {
  const BudgetRepository({required this.dio});

  final Dio dio;

  /// GET /api/budgets?month=X&year=Y
  Future<List<Budget>> fetchBudgets({int? month, int? year}) async {
    final response = await dio.get('/api/budgets', queryParameters: {
      if (month != null) 'month': month,
      if (year != null) 'year': year,
    });
    final data = response.data['data'];
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => Budget.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/budgets
  Future<Budget> createBudget({
    String? categoryId,
    required double amount,
    required int month,
    required int year,
  }) async {
    final response = await dio.post('/api/budgets', data: {
      if (categoryId != null && categoryId.isNotEmpty) 'category_id': categoryId,
      'amount': amount,
      'month': month,
      'year': year,
    });
    return Budget.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /api/budgets/:id
  Future<Budget> updateBudget({
    required String id,
    String? categoryId,
    required double amount,
    required int month,
    required int year,
  }) async {
    final response = await dio.put('/api/budgets/$id', data: {
      if (categoryId != null && categoryId.isNotEmpty) 'category_id': categoryId,
      'amount': amount,
      'month': month,
      'year': year,
    });
    return Budget.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/budgets/:id
  Future<void> deleteBudget(String id) async {
    await dio.delete('/api/budgets/$id');
  }
}

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(dio: ref.watch(dioProvider));
});
