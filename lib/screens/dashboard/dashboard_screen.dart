import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/sync_provider.dart';
import '../../core/utils/formatters.dart';
import '../../features/notifications/providers/notification_provider.dart';
import '../../features/transactions/data/transaction_model.dart';
import '../../features/transactions/providers/transaction_provider.dart';
import '../../main.dart' show kBorderRadius;

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txState = ref.watch(transactionNotifierProvider);

    return Scaffold(
      appBar: _buildAppBar(context, ref),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(transactionNotifierProvider.notifier).fetchTransactions(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 0. Offline sync banner
              const _OfflineSyncBanner(),

              // 1. Hero balance card
              _HeroCard(
                balance: txState.totalBalance,
                expenseToday: txState.totalExpenseToday,
                isLoading: txState.isLoading,
              ),
              const SizedBox(height: 20),

              // 2. Quick actions (Budget & Laporan Baru)
              const _QuickActionsRow(),
              const SizedBox(height: 20),

              // 2.5 Wedding Planner Featured Banner
              const _WeddingPlannerBanner(),
              const SizedBox(height: 24),

              // 3. Transaksi terakhir
              _RecentTransactionsSection(
                transactions: txState.recent,
                isLoading: txState.isLoading,
                errorMessage: txState.errorMessage,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(notificationNotifierProvider).unreadCount;

    return AppBar(
      title: const Text('Beranda'),
      actions: [
        // Notification bell with badge
        IconButton(
          onPressed: () => context.push('/notifications'),
          icon: Badge(
            isLabelVisible: unreadCount > 0,
            label: Text('$unreadCount'),
            child: const Icon(Icons.notifications_outlined),
          ),
          tooltip: 'Notifikasi',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: () => context.go('/settings'),
            child: const CircleAvatar(
              radius: 18,
              child: Icon(Icons.person, size: 20),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// HeroCard — Menampilkan Total Saldo & Total Pengeluaran Hari Ini
// ---------------------------------------------------------------------------

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.balance,
    required this.expenseToday,
    required this.isLoading,
  });

  final double balance;
  final double expenseToday;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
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
          Text(
            'Total Saldo',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          isLoading
              ? const SizedBox(
                  height: 36,
                  width: 36,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5),
                )
              : Text(
                  formatRupiah(balance),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 30,
                      ),
                ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.today, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Pengeluaran Hari Ini:',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
                Text(
                  formatRupiah(expenseToday),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// QuickActionsRow — scrollable horizontal
// ---------------------------------------------------------------------------

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow();

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickActionData(
        icon: Icons.receipt_long,
        label: 'Transaksi',
        color: const Color(0xFF00897B),
        onTap: () => context.go('/transactions'),
      ),
      _QuickActionData(
        icon: Icons.pie_chart_outline,
        label: 'Budget',
        color: Colors.orange.shade700,
        onTap: () => context.push('/budget'),
      ),
      _QuickActionData(
        icon: Icons.bar_chart_outlined,
        label: 'Laporan',
        color: Colors.purple.shade600,
        onTap: () => context.push('/reports'),
      ),
      _QuickActionData(
        icon: Icons.event_outlined,
        label: 'Agenda',
        color: Colors.blueAccent,
        onTap: () => context.go('/agendas'),
      ),
      _QuickActionData(
        icon: Icons.wallet_outlined,
        label: 'Dompet',
        color: Colors.teal.shade600,
        onTap: () => context.push('/wallets'),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: actions
            .map((a) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _QuickActionItem(
                    icon: a.icon,
                    label: a.label,
                    color: a.color,
                    onTap: a.onTap,
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

class _QuickActionItem extends StatelessWidget {
  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(kBorderRadius),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// RecentTransactionsSection
// ---------------------------------------------------------------------------

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection({
    required this.transactions,
    required this.isLoading,
    this.errorMessage,
  });

  final List<TransactionModel> transactions;
  final bool isLoading;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Transaksi Terakhir',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => context.go('/transactions'),
              child: const Text('Lihat Semua'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (isLoading)
          const Center(
              child: Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: CircularProgressIndicator(),
          ))
        else if (errorMessage != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(errorMessage!,
                  style: const TextStyle(color: Colors.red)),
            ),
          )
        else if (transactions.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Belum ada transaksi.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.grey),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: transactions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) =>
                TransactionListItem(transaction: transactions[index]),
          ),
      ],
    );
  }
}

class TransactionListItem extends StatelessWidget {
  const TransactionListItem({super.key, required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.category.isIncome;
    final amountColor = isIncome ? Colors.green.shade600 : Colors.red.shade600;
    final prefix = isIncome ? '+' : '-';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          iconFromString(transaction.category.icon),
          size: 22,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(
        transaction.category.name,
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        transaction.notes.isNotEmpty
            ? transaction.notes
            : formatTanggal(transaction.date),
        style:
            Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$prefix${formatRupiah(transaction.amount)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: amountColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
          Text(
            formatTanggal(transaction.date),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Colors.grey, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Offline Sync Status Banner
// ---------------------------------------------------------------------------

class _OfflineSyncBanner extends ConsumerWidget {
  const _OfflineSyncBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncNotifierProvider);

    // Only show if offline mode is active, or not connected, or pending items exist
    if (!syncState.isOfflineMode &&
        syncState.isConnected &&
        syncState.pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final isOffline = syncState.isOfflineMode || !syncState.isConnected;
    final color = isOffline ? Colors.amber.shade900 : const Color(0xFF00897B);
    final bgColor = isOffline ? Colors.amber.shade50 : const Color(0xFFE0F2F1);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.cloud_off_outlined : Icons.cloud_upload_outlined,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isOffline
                  ? (syncState.isOfflineMode
                      ? 'Mode Offline aktif (${syncState.pendingCount} data di HP)'
                      : 'Koneksi terputus (${syncState.pendingCount} data di HP)')
                  : '${syncState.pendingCount} perubahan lokal siap disinkronkan',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (syncState.isConnected &&
              !syncState.isOfflineMode &&
              syncState.pendingCount > 0)
            syncState.isSyncing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(
                    onPressed: () =>
                        ref.read(syncNotifierProvider.notifier).syncNow(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('Sinkronkan',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Wedding Planner Featured Banner
// ---------------------------------------------------------------------------

class _WeddingPlannerBanner extends StatelessWidget {
  const _WeddingPlannerBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kBorderRadius),
        gradient: const LinearGradient(
          colors: [Color(0xFFE91E63), Color(0xFFAD1457)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(kBorderRadius),
          onTap: () => context.push('/wedding'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.favorite, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Wedding Planner',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Kelola checklist, anggaran & undangan nikah',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
