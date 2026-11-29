import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/transaction_model.dart';
import '../data/transaction_repository.dart';

class TransactionState {
  const TransactionState({
    this.transactions = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.totalBalance = 0,
    this.totalExpenseToday = 0,
    this.page = 1,
    this.totalPages = 1,
    this.hasMore = true,
    this.startDate,
    this.endDate,
    this.categoryId,
  });

  final List<TransactionModel> transactions;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final double totalBalance;
  final double totalExpenseToday;
  final int page;
  final int totalPages;
  final bool hasMore;
  final String? startDate;
  final String? endDate;
  final String? categoryId;

  TransactionState copyWith({
    List<TransactionModel>? transactions,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    double? totalBalance,
    double? totalExpenseToday,
    int? page,
    int? totalPages,
    bool? hasMore,
    String? startDate,
    String? endDate,
    String? categoryId,
  }) {
    return TransactionState(
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
      totalBalance: totalBalance ?? this.totalBalance,
      totalExpenseToday: totalExpenseToday ?? this.totalExpenseToday,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      hasMore: hasMore ?? this.hasMore,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      categoryId: categoryId ?? this.categoryId,
    );
  }

  List<TransactionModel> get recent => transactions.take(5).toList();
}

class TransactionNotifier extends StateNotifier<TransactionState> {
  TransactionNotifier({required this.repository})
      : super(const TransactionState()) {
    fetchTransactions();
  }

  final TransactionRepository repository;

  Future<void> fetchTransactions({
    String? startDate,
    String? endDate,
    String? categoryId,
    bool isRefresh = true,
  }) async {
    final page = isRefresh ? 1 : state.page + 1;

    if (isRefresh) {
      state = state.copyWith(
        isLoading: true,
        errorMessage: null,
        startDate: startDate,
        endDate: endDate,
        categoryId: categoryId,
        page: 1,
      );
    } else {
      if (!state.hasMore || state.isLoadingMore) return;
      state = state.copyWith(isLoadingMore: true);
    }

    try {
      final res = await repository.fetchTransactions(
        startDate: startDate ?? state.startDate,
        endDate: endDate ?? state.endDate,
        categoryId: categoryId ?? state.categoryId,
        page: page,
        limit: 20,
      );

      final newList =
          isRefresh ? res.items : [...state.transactions, ...res.items];

      state = state.copyWith(
        transactions: newList,
        isLoading: false,
        isLoadingMore: false,
        page: page,
        totalPages: res.totalPages,
        hasMore: page < res.totalPages,
        totalBalance: res.totalBalance,
        totalExpenseToday: res.totalExpenseToday,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        errorMessage: 'Gagal memuat transaksi.',
      );
    }
  }

  Future<bool> addTransaction({
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
    String? walletId,
  }) async {
    try {
      await repository.createTransaction(
        categoryId: categoryId,
        amount: amount,
        date: date,
        notes: notes,
        walletId: walletId,
      );
      await fetchTransactions(isRefresh: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateTransaction({
    required String id,
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
    String? walletId,
  }) async {
    try {
      await repository.updateTransaction(
        id: id,
        categoryId: categoryId,
        amount: amount,
        date: date,
        notes: notes,
        walletId: walletId,
      );
      await fetchTransactions(isRefresh: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteTransaction(String id) async {
    try {
      await repository.deleteTransaction(id);
      await fetchTransactions(isRefresh: true);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final transactionNotifierProvider =
    StateNotifierProvider<TransactionNotifier, TransactionState>((ref) {
  return TransactionNotifier(
      repository: ref.watch(transactionRepositoryProvider));
});
