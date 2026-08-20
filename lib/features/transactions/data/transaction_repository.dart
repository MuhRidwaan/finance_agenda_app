import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'transaction_model.dart';

class TransactionFetchResult {
  const TransactionFetchResult({
    required this.items,
    required this.totalItems,
    required this.page,
    required this.limit,
    required this.totalPages,
    required this.totalBalance,
    required this.totalExpenseToday,
  });

  final List<TransactionModel> items;
  final int totalItems;
  final int page;
  final int limit;
  final int totalPages;
  final double totalBalance;
  final double totalExpenseToday;
}

class TransactionRepository {
  const TransactionRepository({required this.dio});

  final Dio dio;

  /// GET /api/transactions
  Future<TransactionFetchResult> fetchTransactions({
    String? startDate,
    String? endDate,
    String? categoryId,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await dio.get('/api/transactions', queryParameters: {
      if (startDate != null && startDate.isNotEmpty) 'start_date': startDate,
      if (endDate != null && endDate.isNotEmpty) 'end_date': endDate,
      if (categoryId != null && categoryId.isNotEmpty) 'category_id': categoryId,
      'page': page,
      'limit': limit,
    });

    final data = response.data['data'];
    if (data == null) {
      return const TransactionFetchResult(
        items: [],
        totalItems: 0,
        page: 1,
        limit: 20,
        totalPages: 1,
        totalBalance: 0,
        totalExpenseToday: 0,
      );
    }

    final itemsRaw = data['items'] as List<dynamic>? ?? [];
    final items = itemsRaw
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return TransactionFetchResult(
      items: items,
      totalItems: (data['total_items'] as num?)?.toInt() ?? items.length,
      page: (data['page'] as num?)?.toInt() ?? page,
      limit: (data['limit'] as num?)?.toInt() ?? limit,
      totalPages: (data['total_pages'] as num?)?.toInt() ?? 1,
      totalBalance: (data['total_balance'] as num?)?.toDouble() ?? 0,
      totalExpenseToday: (data['total_expense_today'] as num?)?.toDouble() ?? 0,
    );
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
