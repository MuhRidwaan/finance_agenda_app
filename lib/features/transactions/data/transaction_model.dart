import '../../wallets/data/wallet_model.dart';
import 'category_model.dart';

/// Merepresentasikan satu transaksi keuangan dari API.
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.amount,
    required this.date,
    required this.notes,
    required this.category,
    this.walletId,
    this.wallet,
  });

  final String id;
  final double
      amount; // selalu positif dari API; tipe ditentukan oleh category.type
  final DateTime date;
  final String notes;
  final Category category;
  final String? walletId;
  final WalletModel? wallet;

  /// Nilai efektif: positif untuk pemasukan, negatif untuk pengeluaran.
  double get signedAmount => category.isIncome ? amount : -amount;

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    // Kategori bisa nested atau hanya ID — tangani keduanya.
    final catJson = json['category'] as Map<String, dynamic>?;
    final catName = catJson?['name'] as String? ?? '';
    final category = (catJson != null && catName.isNotEmpty)
        ? Category.fromJson(catJson)
        : Category(
            id: json['category_id'] as String? ?? '',
            name: 'Lainnya',
            type: 'expense',
            icon: 'tag',
          );

    final walletJson = json['wallet'] as Map<String, dynamic>?;

    return TransactionModel(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      notes: json['notes'] as String? ?? '',
      category: category,
      walletId: json['wallet_id'] as String?,
      wallet: walletJson != null ? WalletModel.fromJson(walletJson) : null,
    );
  }
}
