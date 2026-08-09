import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../features/savings/data/contribution_model.dart';
import '../../features/savings/data/saving_model.dart';
import '../../features/savings/data/saving_repository.dart';
import '../../main.dart' show kBorderRadius;

// ---------------------------------------------------------------------------
// Provider — fetch contributions for a specific goal
// ---------------------------------------------------------------------------

final contributionsProvider =
    FutureProvider.family<List<Contribution>, String>((ref, goalId) async {
  final repo = ref.watch(savingRepositoryProvider);
  final raw = await repo.fetchContributions(goalId);
  return raw
      .map((e) => Contribution.fromJson(e as Map<String, dynamic>))
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
});

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class SavingDetailScreen extends ConsumerWidget {
  const SavingDetailScreen({super.key, required this.goal});

  final SavingGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contributionsAsync = ref.watch(contributionsProvider(goal.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(contributionsProvider(goal.id)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(contributionsProvider(goal.id)),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Progress Summary Card ──────────────────────────────
              _ProgressCard(goal: goal),
              const SizedBox(height: 20),

              // ── Proporsi Tabungan & Riwayat ────────────────────────
              contributionsAsync.when(
                loading: () => const Center(
                    child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                )),
                error: (e, _) => Center(
                  child: Text('Gagal memuat riwayat: $e',
                      style: const TextStyle(color: Colors.red)),
                ),
                data: (contributions) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (contributions.isNotEmpty) ...[
                      _ProporsiSection(contributions: contributions),
                      const SizedBox(height: 20),
                    ],
                    _RiwayatSection(contributions: contributions),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Progress Card
// ---------------------------------------------------------------------------

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.goal});
  final SavingGoal goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kBorderRadius),
        gradient: const LinearGradient(
          colors: [Color(0xFF00897B), Color(0xFF1B5E20)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total Terkumpul',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(
            formatRupiah(goal.currentAmount),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: goal.progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(goal.progress * 100).toStringAsFixed(1)}% tercapai',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                'Target: ${formatRupiah(goal.targetAmount)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Deadline: ${formatTanggal(goal.deadline)}',
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Proporsi Tabungan Section
// ---------------------------------------------------------------------------

class _ProporsiSection extends StatelessWidget {
  const _ProporsiSection({required this.contributions});
  final List<Contribution> contributions;

  @override
  Widget build(BuildContext context) {
    // Group by user
    final Map<String, MemberContributionSummary> summaryMap = {};
    for (final c in contributions) {
      if (!summaryMap.containsKey(c.userId)) {
        summaryMap[c.userId] = MemberContributionSummary.fromContributions(
            c.userId, c.userName, contributions);
      }
    }
    final summaries = summaryMap.values.toList()
      ..sort((a, b) => b.net.compareTo(a.net));

    final totalNet =
        summaries.fold(0.0, (s, m) => s + m.net.clamp(0.0, double.infinity));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Proporsi Tabungan',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kBorderRadius)),
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: summaries.map((s) {
                final pct = totalNet > 0
                    ? (s.net.clamp(0.0, double.infinity) / totalNet)
                    : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor:
                                  const Color(0xFF00897B).withOpacity(0.15),
                              child: Text(
                                s.userName.isNotEmpty
                                    ? s.userName[0].toUpperCase()
                                    : 'A',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF00897B),
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(s.userName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500)),
                          ]),
                          Text(
                            formatRupiah(s.net.clamp(0, double.infinity)),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00897B)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF00897B)),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${(pct * 100).toStringAsFixed(1)}%  •  Setor: ${formatRupiah(s.totalContributed)}  •  Tarik: ${formatRupiah(s.totalWithdrawn)}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.grey, fontSize: 10),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Riwayat Transaksi Section
// ---------------------------------------------------------------------------

class _RiwayatSection extends StatelessWidget {
  const _RiwayatSection({required this.contributions});
  final List<Contribution> contributions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Riwayat Transaksi',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (contributions.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('Belum ada riwayat.',
                  style: TextStyle(color: Colors.grey.shade500)),
            ),
          )
        else
          Card(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kBorderRadius)),
            elevation: 1,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: contributions.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) =>
                  _ContributionTile(contribution: contributions[i]),
            ),
          ),
      ],
    );
  }
}

class _ContributionTile extends StatelessWidget {
  const _ContributionTile({required this.contribution});
  final Contribution contribution;

  @override
  Widget build(BuildContext context) {
    final isWithdraw = contribution.isWithdraw;
    final color = isWithdraw ? Colors.orange.shade700 : Colors.green.shade600;
    final prefix = isWithdraw ? '-' : '+';
    final icon =
        isWithdraw ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        contribution.userName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${isWithdraw ? 'Penarikan' : 'Setoran'}  •  ${formatTanggal(contribution.date)}',
        style:
            Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
      ),
      trailing: Text(
        '$prefix${formatRupiah(contribution.amount)}',
        style:
            TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}
