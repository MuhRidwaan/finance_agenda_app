import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'wallet_model.dart';

class WalletFetchResult {
  const WalletFetchResult({
    required this.items,
    required this.totalBalance,
  });
  final List<WalletModel> items;
  final double totalBalance;
}

class WalletRepository {
  WalletRepository({required this.dio});
  final Dio dio;

  /// GET /api/wallets
  Future<WalletFetchResult> fetchWallets() async {
    final response = await dio.get('/api/wallets');
    final data = response.data['data'];
    final itemsRaw = data['items'] as List<dynamic>? ?? [];
    final items = itemsRaw
        .map((e) => WalletModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final totalBalance = (data['total_balance'] as num?)?.toDouble() ?? 0;
    return WalletFetchResult(items: items, totalBalance: totalBalance);
  }

  /// POST /api/wallets
  Future<WalletModel> createWallet({
    required String name,
    required String type,
    required double initialBalance,
    required String color,
    required String icon,
    required bool isDefault,
  }) async {
    final response = await dio.post('/api/wallets', data: {
      'name': name,
      'type': type,
      'initial_balance': initialBalance,
      'color': color,
      'icon': icon,
      'is_default': isDefault,
    });
    return WalletModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// PUT /api/wallets/:id
  Future<WalletModel> updateWallet({
    required String id,
    String? name,
    String? type,
    double? initialBalance,
    String? color,
    String? icon,
    bool? isDefault,
  }) async {
    final response = await dio.put('/api/wallets/$id', data: {
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (initialBalance != null) 'initial_balance': initialBalance,
      if (color != null) 'color': color,
      if (icon != null) 'icon': icon,
      if (isDefault != null) 'is_default': isDefault,
    });
    return WalletModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// DELETE /api/wallets/:id
  Future<void> deleteWallet(String id) async {
    await dio.delete('/api/wallets/$id');
  }

  /// POST /api/wallets/transfer
  Future<WalletTransferModel> createTransfer({
    required String fromWalletId,
    required String toWalletId,
    required double amount,
    required double adminFee,
    required String date,
    String? notes,
  }) async {
    final response = await dio.post('/api/wallets/transfer', data: {
      'from_wallet_id': fromWalletId,
      'to_wallet_id': toWalletId,
      'amount': amount,
      'admin_fee': adminFee,
      'date': date,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    return WalletTransferModel.fromJson(
        response.data['data'] as Map<String, dynamic>);
  }

  /// GET /api/wallets/transfers
  Future<List<WalletTransferModel>> fetchTransfers() async {
    final response = await dio.get('/api/wallets/transfers');
    final data = response.data['data'];
    final raw = data is List ? data : (data as List<dynamic>? ?? []);
    return raw
        .map((e) => WalletTransferModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(dio: ref.watch(dioProvider));
});
