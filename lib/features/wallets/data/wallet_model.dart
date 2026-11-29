/// Model untuk satu dompet / rekening keuangan user.
class WalletModel {
  const WalletModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.color,
    required this.icon,
    required this.isDefault,
    this.currentBalance = 0,
    this.totalIncome = 0,
    this.totalExpense = 0,
  });

  final String id;
  final String userId;
  final String name;
  final String type; // cash | bank | ewallet | investment | other
  final double initialBalance;
  final String color; // hex color e.g. "#6366f1"
  final String icon;
  final bool isDefault;
  final double currentBalance; // dihitung server
  final double totalIncome;
  final double totalExpense;

  String get typeLabel {
    switch (type) {
      case 'bank':
        return 'Rekening Bank';
      case 'ewallet':
        return 'E-Wallet';
      case 'investment':
        return 'Investasi';
      case 'other':
        return 'Lainnya';
      default:
        return 'Tunai';
    }
  }

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? '',
      name: json['name'] as String,
      type: json['type'] as String? ?? 'cash',
      initialBalance: (json['initial_balance'] as num?)?.toDouble() ?? 0,
      color: json['color'] as String? ?? '#6366f1',
      icon: json['icon'] as String? ?? 'wallet',
      isDefault: json['is_default'] as bool? ?? false,
      currentBalance: (json['current_balance'] as num?)?.toDouble() ?? 0,
      totalIncome: (json['total_income'] as num?)?.toDouble() ?? 0,
      totalExpense: (json['total_expense'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Model untuk satu catatan transfer antar dompet.
class WalletTransferModel {
  const WalletTransferModel({
    required this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    required this.adminFee,
    required this.date,
    this.notes,
    this.fromWallet,
    this.toWallet,
  });

  final String id;
  final String fromWalletId;
  final String toWalletId;
  final double amount;
  final double adminFee;
  final DateTime date;
  final String? notes;
  final WalletModel? fromWallet;
  final WalletModel? toWallet;

  factory WalletTransferModel.fromJson(Map<String, dynamic> json) {
    final fromJson = json['from_wallet'] as Map<String, dynamic>?;
    final toJson = json['to_wallet'] as Map<String, dynamic>?;
    return WalletTransferModel(
      id: json['id'] as String,
      fromWalletId: json['from_wallet_id'] as String,
      toWalletId: json['to_wallet_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      adminFee: (json['admin_fee'] as num?)?.toDouble() ?? 0,
      date: DateTime.parse(json['date'] as String),
      notes: json['notes'] as String?,
      fromWallet: fromJson != null ? WalletModel.fromJson(fromJson) : null,
      toWallet: toJson != null ? WalletModel.fromJson(toJson) : null,
    );
  }
}
