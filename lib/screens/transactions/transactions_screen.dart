import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../features/transactions/data/transaction_model.dart';
import '../../features/transactions/providers/transaction_provider.dart';
import '../../features/transactions/screens/add_transaction_sheet.dart';

// ─── Colour hex parser ───────────────────────────────────────────────────────
Color _hexColor(String hex) {
  final clean = hex.replaceAll('#', '');
  try {
    return Color(int.parse('FF$clean', radix: 16));
  } catch (_) {
    return const Color(0xFF6366F1);
  }
}

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final ScrollController _scrollController = ScrollController();
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref
          .read(transactionNotifierProvider.notifier)
          .fetchTransactions(isRefresh: false);
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      ref.read(transactionNotifierProvider.notifier).fetchTransactions(
            startDate: _startDate!.toString().substring(0, 10),
            endDate: _endDate!.toString().substring(0, 10),
            isRefresh: true,
          );
    }
  }

  void _clearDateFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
    ref.read(transactionNotifierProvider.notifier).fetchTransactions(
          startDate: '',
          endDate: '',
          isRefresh: true,
        );
  }

  @override
  Widget build(BuildContext context) {
    final txState = ref.watch(transactionNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi'),
        actions: [
          if (!txState.isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  formatRupiah(txState.totalBalance),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: txState.totalBalance >= 0
                        ? const Color(0xFF00897B)
                        : Colors.red,
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddTransactionSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          // ── Date Range Filter Bar ─────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withOpacity(0.5),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDateRange,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.filter_alt_outlined,
                              size: 18, color: Color(0xFF00897B)),
                          const SizedBox(width: 8),
                          Text(
                            _startDate != null && _endDate != null
                                ? '${formatTanggal(_startDate!)} - ${formatTanggal(_endDate!)}'
                                : 'Filter Rentang Tanggal',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: _startDate != null
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _startDate != null
                                  ? const Color(0xFF00897B)
                                  : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_startDate != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: _clearDateFilter,
                    tooltip: 'Hapus Filter',
                  ),
              ],
            ),
          ),

          // ── Transactions List dengan Infinite Scroll ─────────────
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(transactionNotifierProvider.notifier)
                  .fetchTransactions(isRefresh: true),
              child: _buildBody(context, txState),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, TransactionState state) {
    if (state.isLoading && state.transactions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(state.errorMessage!),
          ],
        ),
      );
    }
    if (state.transactions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Belum ada transaksi.\nTambahkan transaksi pertama Anda!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: state.transactions.length + (state.isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index == state.transactions.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final tx = state.transactions[index];
        return _TransactionTile(
          transaction: tx,
          onEdit: () => showEditTransactionSheet(context, tx),
          onDelete: () => _confirmDelete(context, ref, tx),
        );
      },
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, TransactionModel tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
            'Transaksi "${tx.category.name}" sebesar ${formatRupiah(tx.amount)} akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final ok = await ref
          .read(transactionNotifierProvider.notifier)
          .deleteTransaction(tx.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok
              ? 'Transaksi berhasil dihapus.'
              : 'Gagal menghapus transaksi.'),
          backgroundColor: ok ? const Color(0xFF00897B) : Colors.red,
        ));
      }
    }
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.onEdit,
    required this.onDelete,
  });

  final TransactionModel transaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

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
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (transaction.wallet != null)
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _hexColor(transaction.wallet!.color).withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                    color:
                        _hexColor(transaction.wallet!.color).withOpacity(0.3)),
              ),
              child: Text(
                transaction.wallet!.name,
                style: TextStyle(
                  fontSize: 9,
                  color: _hexColor(transaction.wallet!.color),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Text(
            transaction.notes.isNotEmpty
                ? transaction.notes
                : formatTanggal(transaction.date),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Colors.grey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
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
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            onSelected: (val) {
              if (val == 'edit') onEdit();
              if (val == 'delete') onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'edit',
                  child: Row(children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Edit'),
                  ])),
              PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Hapus', style: TextStyle(color: Colors.red)),
                  ])),
            ],
          ),
        ],
      ),
    );
  }
}
