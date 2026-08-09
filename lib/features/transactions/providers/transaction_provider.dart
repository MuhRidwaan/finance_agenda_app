import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/transaction_model.dart';
import '../data/transaction_repository.dart';

class TransactionState {
  const TransactionState({
    this.transactions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<TransactionModel> transactions;
  final bool isLoading;
  final String? errorMessage;

  TransactionState copyWith({
    List<TransactionModel>? transactions,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TransactionState(
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  double get totalBalance =>
      transactions.fold(0.0, (sum, t) => sum + t.signedAmount);

  List<TransactionModel> get recent => transactions.take(5).toList();
}

class TransactionNotifier extends StateNotifier<TransactionState> {
  TransactionNotifier({required this.repository})
      : super(const TransactionState()) {
    fetchTransactions();
  }

  final TransactionRepository repository;

  Future<void> fetchTransactions() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await repository.fetchTransactions();
      list.sort((a, b) => b.date.compareTo(a.date));
      state = state.copyWith(transactions: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Gagal memuat transaksi.');
    }
  }

  Future<bool> addTransaction({
    required String categoryId,
    required double amount,
    required String date,
    required String notes,
  }) async {
    try {
      final newTx = await repository.createTransaction(
        categoryId: categoryId,
        amount: amount,
        date: date,
        notes: notes,
      );
      final updated = [newTx, ...state.transactions]
        ..sort((a, b) => b.date.compareTo(a.date));
      state = state.copyWith(transactions: updated);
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
  }) async {
    try {
      final updated = await repository.updateTransaction(
        id: id,
        categoryId: categoryId,
        amount: amount,
        date: date,
        notes: notes,
      );
      final list = state.transactions
          .map((t) => t.id == id ? updated : t)
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      state = state.copyWith(transactions: list);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteTransaction(String id) async {
    try {
      await repository.deleteTransaction(id);
      state = state.copyWith(
        transactions: state.transactions.where((t) => t.id != id).toList(),
      );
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
