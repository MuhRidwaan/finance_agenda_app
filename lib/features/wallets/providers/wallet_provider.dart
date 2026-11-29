import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wallet_model.dart';
import '../data/wallet_repository.dart';

class WalletState {
  const WalletState({
    this.wallets = const [],
    this.transfers = const [],
    this.totalBalance = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<WalletModel> wallets;
  final List<WalletTransferModel> transfers;
  final double totalBalance;
  final bool isLoading;
  final String? errorMessage;

  WalletModel? get defaultWallet =>
      wallets.where((w) => w.isDefault).firstOrNull ?? wallets.firstOrNull;

  WalletState copyWith({
    List<WalletModel>? wallets,
    List<WalletTransferModel>? transfers,
    double? totalBalance,
    bool? isLoading,
    String? errorMessage,
  }) {
    return WalletState(
      wallets: wallets ?? this.wallets,
      transfers: transfers ?? this.transfers,
      totalBalance: totalBalance ?? this.totalBalance,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  WalletNotifier({required this.repository}) : super(const WalletState()) {
    fetchWallets();
  }

  final WalletRepository repository;

  Future<void> fetchWallets() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await repository.fetchWallets();
      state = state.copyWith(
        wallets: result.items,
        totalBalance: result.totalBalance,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat daftar dompet.',
      );
    }
  }

  Future<void> fetchTransfers() async {
    try {
      final transfers = await repository.fetchTransfers();
      state = state.copyWith(transfers: transfers);
    } catch (_) {
      // non-fatal
    }
  }

  Future<bool> createWallet({
    required String name,
    required String type,
    required double initialBalance,
    required String color,
    required String icon,
    required bool isDefault,
  }) async {
    try {
      await repository.createWallet(
        name: name,
        type: type,
        initialBalance: initialBalance,
        color: color,
        icon: icon,
        isDefault: isDefault,
      );
      await fetchWallets();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateWallet({
    required String id,
    String? name,
    String? type,
    double? initialBalance,
    String? color,
    String? icon,
    bool? isDefault,
  }) async {
    try {
      await repository.updateWallet(
        id: id,
        name: name,
        type: type,
        initialBalance: initialBalance,
        color: color,
        icon: icon,
        isDefault: isDefault,
      );
      await fetchWallets();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteWallet(String id) async {
    try {
      await repository.deleteWallet(id);
      await fetchWallets();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> createTransfer({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    required double adminFee,
    required String date,
    String? notes,
  }) async {
    try {
      await repository.createTransfer(
        fromWalletId: fromWalletId,
        toWalletId: toWalletId,
        amount: amount,
        adminFee: adminFee,
        date: date,
        notes: notes,
      );
      await fetchWallets();
      await fetchTransfers();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final walletNotifierProvider =
    StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  return WalletNotifier(repository: ref.watch(walletRepositoryProvider));
});
