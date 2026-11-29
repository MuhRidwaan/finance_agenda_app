import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/sync_manager.dart';
import 'category_model.dart';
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
  TransactionRepository({
    required this.dio,
    required this.db,
    required this.syncManager,
  });

  final Dio dio;
  final AppDatabase db;
  final SyncManager syncManager;
  final _uuid = const Uuid();

  /// GET /api/transactions (Online API -> Local DB Cache -> Offline Read Fallback)
  Future<TransactionFetchResult> fetchTransactions({
    String? startDate,
    String? endDate,
    String? categoryId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await dio.get('/api/transactions', queryParameters: {
        if (startDate != null && startDate.isNotEmpty) 'start_date': startDate,
        if (endDate != null && endDate.isNotEmpty) 'end_date': endDate,
        if (categoryId != null && categoryId.isNotEmpty)
          'category_id': categoryId,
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

      // Cache ke SQLite lokal untuk pembacaan offline cepat
      final database = await db.database;
      for (final tx in items) {
        await database.insert(
          'local_transactions',
          {
            'id': tx.id,
            'category_id': tx.category.id,
            'category_name': tx.category.name,
            'category_type': tx.category.type,
            'amount': tx.amount,
            'date': tx.date.toIso8601String(),
            'notes': tx.notes,
            'sync_status': 'synced',
            'updated_at': DateTime.now().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      return TransactionFetchResult(
        items: items,
        totalItems: (data['total_items'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        limit: (data['limit'] as num?)?.toInt() ?? limit,
        totalPages: (data['total_pages'] as num?)?.toInt() ?? 1,
        totalBalance: (data['total_balance'] as num?)?.toDouble() ?? 0,
        totalExpenseToday:
            (data['total_expense_today'] as num?)?.toDouble() ?? 0,
      );
    } catch (_) {
      // Fallback pembacaan offline dari database lokal HP jika koneksi internet terputus
      return await _fetchLocalTransactions(page: page, limit: limit);
    }
  }

  /// Pembacaan offline dari SQLite
  Future<TransactionFetchResult> _fetchLocalTransactions({
    int page = 1,
    int limit = 20,
  }) async {
    final database = await db.database;
    final rows =
        await database.query('local_transactions', orderBy: 'date DESC');

    double totalBalance = 0;
    double totalExpenseToday = 0;
    final nowStr = DateTime.now().toIso8601String().substring(0, 10);

    final items = rows.map((row) {
      final isIncome = row['category_type'] == 'income';
      final amount = (row['amount'] as num).toDouble();

      if (isIncome) {
        totalBalance += amount;
      } else {
        totalBalance -= amount;
        final dateStr = (row['date'] as String).substring(0, 10);
        if (dateStr == nowStr) {
          totalExpenseToday += amount;
        }
      }

      return TransactionModel(
        id: row['id'] as String,
        amount: amount,
        date: DateTime.parse(row['date'] as String),
        notes: row['notes'] as String? ?? '',
        category: Category(
          id: row['category_id'] as String? ?? '',
          name: row['category_name'] as String? ?? 'Lainnya',
          type: row['category_type'] as String? ?? 'expense',
          icon: 'tag',
        ),
      );
    }).toList();

    return TransactionFetchResult(
      items: items,
      totalItems: items.length,
      page: page,
      limit: limit,
      totalPages: 1,
      totalBalance: totalBalance,
      totalExpenseToday: totalExpenseToday,
    );
  }

  /// POST /api/transactions (Mendukung Offline & Online dengan UUID v4)
  Future<TransactionModel> createTransaction({
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
    String? walletId,
  }) async {
    final newId = _uuid.v4();
    final now = DateTime.now().toIso8601String();

    final payload = {
      'id': newId,
      'category_id': categoryId,
      if (walletId != null && walletId.isNotEmpty) 'wallet_id': walletId,
      'amount': amount,
      'date': date,
      'notes': notes,
    };

    // 1. Simpan langsung ke Local SQLite HP agar UI instan
    final database = await db.database;
    await database.insert('local_transactions', {
      'id': newId,
      'category_id': categoryId,
      'category_name': 'Transaksi Baru',
      'category_type': 'expense',
      'amount': amount,
      'date': date,
      'notes': notes,
      'sync_status': 'pending',
      'updated_at': now,
    });

    try {
      // 2. Coba kirim langsung ke server API jika Online
      final response = await dio.post('/api/transactions', data: payload);
      final created = TransactionModel.fromJson(
          response.data['data'] as Map<String, dynamic>);

      // Update status menjadi synced
      await database.update('local_transactions', {'sync_status': 'synced'},
          where: 'id = ?', whereArgs: [created.id]);

      return created;
    } catch (_) {
      // 3. Jika offline / gagal, masukkan ke antrean sync_queue
      await syncManager.queueChange(
        entityType: 'transaction',
        action: 'CREATE',
        payload: payload,
      );

      return TransactionModel(
        id: newId,
        amount: amount,
        date: DateTime.parse(date),
        notes: notes,
        category: Category(
          id: categoryId,
          name: 'Pending Sync',
          type: 'expense',
          icon: 'tag',
        ),
        walletId: walletId,
      );
    }
  }

  /// PUT /api/transactions/:id
  Future<TransactionModel> updateTransaction({
    required String id,
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
    String? walletId,
  }) async {
    final payload = {
      'category_id': categoryId,
      if (walletId != null && walletId.isNotEmpty) 'wallet_id': walletId,
      'amount': amount,
      'date': date,
      'notes': notes,
    };

    final database = await db.database;
    await database.update(
      'local_transactions',
      {
        'category_id': categoryId,
        'amount': amount,
        'date': date,
        'notes': notes,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );

    try {
      final response = await dio.put('/api/transactions/$id', data: payload);
      final updated = TransactionModel.fromJson(
          response.data['data'] as Map<String, dynamic>);
      await database.update('local_transactions', {'sync_status': 'synced'},
          where: 'id = ?', whereArgs: [id]);
      return updated;
    } catch (_) {
      await syncManager.queueChange(
        entityType: 'transaction',
        action: 'UPDATE',
        payload: {'id': id, ...payload},
      );

      return TransactionModel(
        id: id,
        amount: amount,
        date: DateTime.parse(date),
        notes: notes,
        category: Category(
          id: categoryId,
          name: 'Pending Sync',
          type: 'expense',
          icon: 'tag',
        ),
        walletId: walletId,
      );
    }
  }

  /// DELETE /api/transactions/:id
  Future<void> deleteTransaction(String id) async {
    final database = await db.database;
    await database
        .delete('local_transactions', where: 'id = ?', whereArgs: [id]);

    try {
      await dio.delete('/api/transactions/$id');
    } catch (_) {
      await syncManager.queueChange(
        entityType: 'transaction',
        action: 'DELETE',
        payload: {'id': id},
      );
    }
  }
}

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(
    dio: ref.watch(dioProvider),
    db: AppDatabase.instance,
    syncManager: ref.watch(syncManagerProvider),
  );
});
