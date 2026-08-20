import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/budget_model.dart';
import '../data/budget_repository.dart';

class BudgetState {
  const BudgetState({
    this.budgets = const [],
    this.isLoading = false,
    this.errorMessage,
    this.selectedMonth,
    this.selectedYear,
  });

  final List<Budget> budgets;
  final bool isLoading;
  final String? errorMessage;
  final int? selectedMonth;
  final int? selectedYear;

  BudgetState copyWith({
    List<Budget>? budgets,
    bool? isLoading,
    String? errorMessage,
    int? selectedMonth,
    int? selectedYear,
  }) {
    return BudgetState(
      budgets: budgets ?? this.budgets,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      selectedYear: selectedYear ?? this.selectedYear,
    );
  }
}

class BudgetNotifier extends StateNotifier<BudgetState> {
  BudgetNotifier({required this.repository}) : super(const BudgetState()) {
    final now = DateTime.now();
    state = state.copyWith(selectedMonth: now.month, selectedYear: now.year);
    fetchBudgets();
  }

  final BudgetRepository repository;

  Future<void> fetchBudgets({int? month, int? year}) async {
    final m = month ?? state.selectedMonth ?? DateTime.now().month;
    final y = year ?? state.selectedYear ?? DateTime.now().year;

    state = state.copyWith(
        isLoading: true, errorMessage: null, selectedMonth: m, selectedYear: y);

    try {
      final budgets = await repository.fetchBudgets(month: m, year: y);
      state = state.copyWith(budgets: budgets, isLoading: false);
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Gagal memuat budget bulanan.');
    }
  }

  Future<bool> createBudget({
    String? categoryId,
    required double amount,
    required int month,
    required int year,
  }) async {
    try {
      await repository.createBudget(
          categoryId: categoryId, amount: amount, month: month, year: year);
      await fetchBudgets(month: month, year: year);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateBudget({
    required String id,
    String? categoryId,
    required double amount,
    required int month,
    required int year,
  }) async {
    try {
      await repository.updateBudget(
          id: id,
          categoryId: categoryId,
          amount: amount,
          month: month,
          year: year);
      await fetchBudgets(month: month, year: year);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteBudget(String id) async {
    try {
      await repository.deleteBudget(id);
      state = state.copyWith(
          budgets: state.budgets.where((b) => b.id != id).toList());
      return true;
    } catch (_) {
      return false;
    }
  }
}

final budgetNotifierProvider =
    StateNotifierProvider<BudgetNotifier, BudgetState>((ref) {
  return BudgetNotifier(repository: ref.watch(budgetRepositoryProvider));
});
