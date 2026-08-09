import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'transaction_model.dart';

class TransactionRepository {
  const TransactionRepository({required this.dio});

  final Dio dio;

  /// GET /api/transactions
  Future<List<TransactionModel>> fetchTransactions() async {
    final response = await dio.get('/api/transactions');
    final data = response.data['data'];
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /api/transactions
  Future<TransactionModel> createTransaction({
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
  }) async {
    final response = await dio.post('/api/transactions', data: {
      'category_id': categoryId,
      'amount': amount,
      'date': date,
      'notes': notes,
    });
    return TransactionModel.fromJson(
        response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /api/transactions/:id
  Future<TransactionModel> updateTransaction({
    required String id,
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
  }) async {
    final response = await dio.put('/api/transactions/$id', data: {
      'category_id': categoryId,
      'amount': amount,
      'date': date,
      'notes': notes,
    });
    return TransactionModel.fromJson(
        response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/transactions/:id
  Future<void> deleteTransaction(String id) async {
    await dio.delete('/api/transactions/$id');
  }
}

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(dio: ref.watch(dioProvider));
});
