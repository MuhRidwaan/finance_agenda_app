class Budget {
  const Budget({
    required this.id,
    required this.amount,
    required this.month,
    required this.year,
    this.categoryId,
    this.categoryName,
    this.usedAmount = 0,
    this.remainingAmount = 0,
    this.percentage = 0,
  });

  final String id;
  final double amount;
  final int month;
  final int year;
  final String? categoryId;
  final String? categoryName;
  final double usedAmount;
  final double remainingAmount;
  final double percentage;

  factory Budget.fromJson(Map<String, dynamic> json) {
    final catMap = json['category'] as Map<String, dynamic>?;
    return Budget(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      month: json['month'] as int,
      year: json['year'] as int,
      categoryId: json['category_id'] as String?,
      categoryName: catMap?['name'] as String?,
      usedAmount: (json['used_amount'] as num?)?.toDouble() ?? 0,
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0,
    );
  }
}
