/// Merepresentasikan satu saving goal dari API.
class SavingGoal {
  const SavingGoal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.deadline,
    this.ownerId,
  });

  final String id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime deadline;
  final String? ownerId;

  /// Persentase progress (0.0 – 1.0).
  double get progress =>
      targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;

  double get remaining =>
      (targetAmount - currentAmount).clamp(0.0, double.infinity);

  bool get isCompleted => currentAmount >= targetAmount;

  factory SavingGoal.fromJson(Map<String, dynamic> json) {
    return SavingGoal(
      id: json['id'] as String,
      title: json['title'] as String,
      targetAmount: (json['target_amount'] as num).toDouble(),
      currentAmount: (json['current_amount'] as num? ?? 0).toDouble(),
      deadline: DateTime.parse(json['deadline'] as String),
      ownerId: json['user_id'] as String?,
    );
  }

  /// Buat salinan dengan currentAmount yang diperbarui setelah kontribusi.
  SavingGoal copyWithContribution(double added) {
    return SavingGoal(
      id: id,
      title: title,
      targetAmount: targetAmount,
      currentAmount: currentAmount + added,
      deadline: deadline,
      ownerId: ownerId,
    );
  }
}
