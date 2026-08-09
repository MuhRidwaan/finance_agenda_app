import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/saving_model.dart';
import '../data/saving_repository.dart';

class SavingState {
  const SavingState({
    this.goals = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<SavingGoal> goals;
  final bool isLoading;
  final String? errorMessage;

  SavingState copyWith({
    List<SavingGoal>? goals,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SavingState(
      goals: goals ?? this.goals,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class SavingNotifier extends StateNotifier<SavingState> {
  SavingNotifier({required this.repository}) : super(const SavingState()) {
    fetchGoals();
  }

  final SavingRepository repository;

  Future<void> fetchGoals() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final goals = await repository.fetchGoals();
      state = state.copyWith(goals: goals, isLoading: false);
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Gagal memuat tabungan.');
    }
  }

  Future<bool> createGoal({
    required String title,
    required double targetAmount,
    required DateTime deadline,
  }) async {
    try {
      final goal = await repository.createGoal(
          title: title, targetAmount: targetAmount, deadline: deadline);
      state = state.copyWith(goals: [goal, ...state.goals]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateGoal({
    required String id,
    required String title,
    required double targetAmount,
    required DateTime deadline,
  }) async {
    try {
      final updated = await repository.updateGoal(
          id: id, title: title, targetAmount: targetAmount, deadline: deadline);
      state = state.copyWith(
          goals: state.goals.map((g) => g.id == id ? updated : g).toList());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteGoal(String id) async {
    try {
      await repository.deleteGoal(id);
      state =
          state.copyWith(goals: state.goals.where((g) => g.id != id).toList());
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> contribute({
    required String goalId,
    required double amount,
    required DateTime date,
  }) async {
    try {
      await repository.contribute(goalId: goalId, amount: amount, date: date);
      // Optimistic update
      state = state.copyWith(
        goals: state.goals
            .map((g) => g.id == goalId ? g.copyWithContribution(amount) : g)
            .toList(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> withdraw({
    required String goalId,
    required double amount,
    required DateTime date,
  }) async {
    try {
      await repository.withdraw(goalId: goalId, amount: amount, date: date);
      // Optimistic update — kurangi currentAmount
      state = state.copyWith(
        goals: state.goals
            .map((g) => g.id == goalId ? g.copyWithContribution(-amount) : g)
            .toList(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> addMember({
    required String goalId,
    required String email,
  }) async {
    try {
      await repository.addMember(goalId: goalId, email: email);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final savingNotifierProvider =
    StateNotifierProvider<SavingNotifier, SavingState>((ref) {
  return SavingNotifier(repository: ref.watch(savingRepositoryProvider));
});
