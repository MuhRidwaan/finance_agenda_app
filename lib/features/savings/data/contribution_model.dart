/// Satu entri kontribusi/penarikan pada saving goal.
class Contribution {
  const Contribution({
    required this.id,
    required this.goalId,
    required this.userId,
    required this.userName,
    required this.amount,
    required this.date,
    required this.type,
  });

  final String id;
  final String goalId;
  final String userId;
  final String userName;
  final double amount; // selalu positif
  final DateTime date;
  final String type; // "contribute" | "withdraw" | "in" | "out"

  bool get isWithdraw => type == 'withdraw' || type == 'out';

  factory Contribution.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final userName = json['contributor_name'] as String? ??
        json['user_name'] as String? ??
        user?['name'] as String? ??
        'Anggota';
    final rawType = (json['type'] as String?)?.toLowerCase() ?? 'in';
    final isOut = rawType == 'out' || rawType == 'withdraw';

    return Contribution(
      id: json['id'] as String,
      goalId: json['goal_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      userName: userName,
      amount: (json['amount'] as num).toDouble().abs(),
      date: DateTime.parse(json['date'] as String),
      type: isOut ? 'withdraw' : 'contribute',
    );
  }
}

/// Ringkasan kontribusi per anggota.
class MemberContributionSummary {
  const MemberContributionSummary({
    required this.userId,
    required this.userName,
    required this.totalContributed,
    required this.totalWithdrawn,
  });

  final String userId;
  final String userName;
  final double totalContributed;
  final double totalWithdrawn;

  double get net => totalContributed - totalWithdrawn;

  factory MemberContributionSummary.fromContributions(
      String userId, String userName, List<Contribution> all) {
    final mine = all.where((c) => c.userId == userId);
    final contributed =
        mine.where((c) => !c.isWithdraw).fold(0.0, (s, c) => s + c.amount);
    final withdrawn =
        mine.where((c) => c.isWithdraw).fold(0.0, (s, c) => s + c.amount);
    return MemberContributionSummary(
      userId: userId,
      userName: userName,
      totalContributed: contributed,
      totalWithdrawn: withdrawn,
    );
  }
}
