import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/utils/formatters.dart';
import '../../features/wallets/data/wallet_model.dart';
import '../../features/wallets/providers/wallet_provider.dart';
import '../../main.dart' show kBorderRadius;

// ─── Colour hex parser ───────────────────────────────────────────────────────
Color _hexColor(String hex) {
  final clean = hex.replaceAll('#', '');
  try {
    return Color(int.parse('FF$clean', radix: 16));
  } catch (_) {
    return const Color(0xFF6366F1);
  }
}

// ─── Wallet type icon ────────────────────────────────────────────────────────
IconData _walletIcon(String type) {
  switch (type) {
    case 'bank':
      return Icons.account_balance_outlined;
    case 'ewallet':
      return Icons.phone_android_outlined;
    case 'investment':
      return Icons.trending_up_outlined;
    default:
      return Icons.account_balance_wallet_outlined;
  }
}

// ─── Wallet type options ─────────────────────────────────────────────────────
const _walletTypes = [
  ('cash', 'Tunai'),
  ('bank', 'Rekening Bank'),
  ('ewallet', 'E-Wallet'),
  ('investment', 'Investasi'),
  ('other', 'Lainnya'),
];

const _walletColors = [
  '#6366f1',
  '#8b5cf6',
  '#ec4899',
  '#f43f5e',
  '#f97316',
  '#eab308',
  '#22c55e',
  '#14b8a6',
  '#06b6d4',
  '#3b82f6',
  '#64748b',
  '#1e293b',
];

// ─── Main Screen ─────────────────────────────────────────────────────────────

class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key});

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Load transfers when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(walletNotifierProvider.notifier).fetchTransfers();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet Saya'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(walletNotifierProvider.notifier).fetchWallets(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
                icon: Icon(Icons.account_balance_wallet_outlined),
                text: 'Dompet'),
            Tab(
                icon: Icon(Icons.swap_horiz_outlined),
                text: 'Riwayat Transfer'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _WalletsTab(walletState: walletState),
          _TransferHistoryTab(walletState: walletState),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (walletState.wallets.length >= 2)
            FloatingActionButton.extended(
              heroTag: 'transfer',
              onPressed: () => _showTransferSheet(context),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Transfer'),
              backgroundColor: Colors.teal,
            ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'add_wallet',
            onPressed: () => _showWalletFormSheet(context),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Dompet'),
          ),
        ],
      ),
    );
  }

  void _showWalletFormSheet(BuildContext context, {WalletModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _WalletFormSheet(existing: existing),
    );
  }

  void _showTransferSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _TransferFormSheet(),
    );
  }
}

// ─── Wallets Tab ─────────────────────────────────────────────────────────────

class _WalletsTab extends ConsumerWidget {
  const _WalletsTab({required this.walletState});
  final WalletState walletState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (walletState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (walletState.errorMessage != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 12),
          Text(walletState.errorMessage!),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                ref.read(walletNotifierProvider.notifier).fetchWallets(),
            child: const Text('Coba Lagi'),
          ),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(walletNotifierProvider.notifier).fetchWallets(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          // ── Total Balance Card ─────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(kBorderRadius),
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Semua Dompet',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupiah(walletState.totalBalance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${walletState.wallets.length} dompet terdaftar',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Wallet Cards ───────────────────────────────────────────
          if (walletState.wallets.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Belum ada dompet.\nTambahkan dompet pertama Anda!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...walletState.wallets.map((w) => _WalletCard(wallet: w)),
        ],
      ),
    );
  }
}

class _WalletCard extends ConsumerWidget {
  const _WalletCard({required this.wallet});
  final WalletModel wallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _hexColor(wallet.color);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 2,
      child: Column(
        children: [
          // Color top bar
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(kBorderRadius)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Icon
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_walletIcon(wallet.type),
                          color: color, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                wallet.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              if (wallet.isDefault) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.star_rounded,
                                    size: 16, color: Colors.amber),
                              ],
                            ],
                          ),
                          Text(
                            wallet.typeLabel,
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (val) {
                        if (val == 'edit') {
                          // Find the WalletsScreen ancestor to call _showWalletFormSheet
                          _showEditSheet(context, wallet);
                        } else if (val == 'delete') {
                          _confirmDelete(context, ref, wallet);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                            value: 'edit',
                            child: Row(children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ])),
                        if (!wallet.isDefault)
                          const PopupMenuItem(
                              value: 'delete',
                              child: Row(children: [
                                Icon(Icons.delete_outline,
                                    size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Hapus',
                                    style: TextStyle(color: Colors.red)),
                              ])),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Current Balance
                Text(
                  'Saldo Saat Ini',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  formatRupiah(wallet.currentBalance),
                  style: TextStyle(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                // Income / Expense / Initial row
                Row(
                  children: [
                    _StatChip(
                      label: 'Pemasukan',
                      value: formatRupiah(wallet.totalIncome),
                      color: Colors.green.shade700,
                    ),
                    const SizedBox(width: 8),
                    _StatChip(
                      label: 'Pengeluaran',
                      value: formatRupiah(wallet.totalExpense),
                      color: Colors.red.shade600,
                    ),
                    const SizedBox(width: 8),
                    _StatChip(
                      label: 'Saldo Awal',
                      value: formatRupiah(wallet.initialBalance),
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),

                if (wallet.isDefault) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                        SizedBox(width: 4),
                        Text(
                          'Dompet Utama',
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.amber,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(BuildContext context, WalletModel wallet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _WalletFormSheet(existing: wallet),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, WalletModel wallet) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Dompet?'),
        content: Text(
            'Dompet "${wallet.name}" akan dihapus. Dompet yang masih memiliki transaksi tidak dapat dihapus.'),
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
    if (confirmed == true && context.mounted) {
      final ok = await ref
          .read(walletNotifierProvider.notifier)
          .deleteWallet(wallet.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ok
              ? 'Dompet berhasil dihapus.'
              : 'Gagal menghapus dompet. Mungkin masih ada transaksi terkait.'),
          backgroundColor: ok ? const Color(0xFF00897B) : Colors.red,
        ));
      }
    }
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.bold, color: color),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

// ─── Transfer History Tab ─────────────────────────────────────────────────────

class _TransferHistoryTab extends ConsumerWidget {
  const _TransferHistoryTab({required this.walletState});
  final WalletState walletState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transfers = walletState.transfers;

    if (transfers.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.swap_horiz_outlined,
              size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          const Text(
            'Belum ada riwayat transfer.',
            style: TextStyle(color: Colors.grey),
          ),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(walletNotifierProvider.notifier).fetchTransfers();
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: transfers.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) => _TransferTile(transfer: transfers[i]),
      ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  const _TransferTile({required this.transfer});
  final WalletTransferModel transfer;

  @override
  Widget build(BuildContext context) {
    final fromName =
        transfer.fromWallet?.name ?? transfer.fromWalletId.substring(0, 8);
    final toName =
        transfer.toWallet?.name ?? transfer.toWalletId.substring(0, 8);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.indigo.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.swap_horiz_outlined,
            color: Colors.indigo, size: 22),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(fromName,
                style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                    fontSize: 13),
                overflow: TextOverflow.ellipsis),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.arrow_forward, size: 14, color: Colors.grey),
          ),
          Flexible(
            child: Text(toName,
                style: const TextStyle(
                    color: Color(0xFF00897B),
                    fontWeight: FontWeight.w600,
                    fontSize: 13),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      subtitle: Text(
        '${formatTanggal(transfer.date)}${transfer.notes != null && transfer.notes!.isNotEmpty ? " · ${transfer.notes}" : ""}',
        style: const TextStyle(color: Colors.grey, fontSize: 11),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatRupiah(transfer.amount),
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF4F46E5),
                fontSize: 13),
          ),
          if (transfer.adminFee > 0)
            Text(
              'Adm: ${formatRupiah(transfer.adminFee)}',
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
        ],
      ),
    );
  }
}

// ─── Wallet Form Sheet (Add / Edit) ──────────────────────────────────────────

class _WalletFormSheet extends ConsumerStatefulWidget {
  const _WalletFormSheet({this.existing});
  final WalletModel? existing;

  @override
  ConsumerState<_WalletFormSheet> createState() => _WalletFormSheetState();
}

class _WalletFormSheetState extends ConsumerState<_WalletFormSheet> {
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  String _type = 'cash';
  String _color = '#6366f1';
  bool _isDefault = false;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final w = widget.existing!;
      _nameCtrl.text = w.name;
      _balanceCtrl.text = w.initialBalance.toStringAsFixed(0);
      _type = w.type;
      _color = w.color;
      _isDefault = w.isDefault;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nama dompet wajib diisi')));
      return;
    }
    setState(() => _isSubmitting = true);

    final initialBalance = double.tryParse(
            _balanceCtrl.text.replaceAll('.', '').replaceAll(',', '')) ??
        0;

    bool ok;
    if (_isEdit) {
      ok = await ref.read(walletNotifierProvider.notifier).updateWallet(
            id: widget.existing!.id,
            name: _nameCtrl.text.trim(),
            type: _type,
            initialBalance: initialBalance,
            color: _color,
            isDefault: _isDefault,
          );
    } else {
      ok = await ref.read(walletNotifierProvider.notifier).createWallet(
            name: _nameCtrl.text.trim(),
            type: _type,
            initialBalance: initialBalance,
            color: _color,
            icon: 'wallet',
            isDefault: _isDefault,
          );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
            ? 'Dompet berhasil diperbarui!'
            : 'Dompet berhasil dibuat!'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal menyimpan dompet. Coba lagi.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isEdit ? 'Edit Dompet' : 'Tambah Dompet Baru',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // Nama
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Dompet',
                hintText: 'Contoh: BCA Utama, GoPay, Tunai',
                prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 14),

            // Tipe
            DropdownButtonFormField<String>(
              value: _type,
              decoration: InputDecoration(
                labelText: 'Tipe Dompet',
                prefixIcon: const Icon(Icons.category_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
              items: _walletTypes
                  .map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? 'cash'),
            ),
            const SizedBox(height: 14),

            // Saldo Awal
            TextField(
              controller: _balanceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Saldo Awal (Rp)',
                prefixIcon: const Icon(Icons.payments_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 16),

            // Color Picker
            Text(
              'Warna Dompet',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _walletColors.map((hex) {
                final c = _hexColor(hex);
                final isSelected = _color == hex;
                return GestureDetector(
                  onTap: () => setState(() => _color = hex),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 2.5)
                          : null,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                  color: c.withOpacity(0.5), blurRadius: 6)
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Is Default
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.star_outline_rounded),
              title: const Text('Jadikan Dompet Utama',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              subtitle: const Text('Transaksi baru otomatis pakai dompet ini',
                  style: TextStyle(fontSize: 12)),
              value: _isDefault,
              onChanged: (v) => setState(() => _isDefault = v),
              activeColor: const Color(0xFF6366F1),
            ),
            const SizedBox(height: 20),

            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Buat Dompet',
                      style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Transfer Form Sheet ──────────────────────────────────────────────────────

class _TransferFormSheet extends ConsumerStatefulWidget {
  const _TransferFormSheet();

  @override
  ConsumerState<_TransferFormSheet> createState() => _TransferFormSheetState();
}

class _TransferFormSheetState extends ConsumerState<_TransferFormSheet> {
  final _amountCtrl = TextEditingController();
  final _adminFeeCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();
  String? _fromWalletId;
  String? _toWalletId;
  DateTime _date = DateTime.now();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Pre-select default wallet as source
    final defaultWallet = ref.read(walletNotifierProvider).defaultWallet;
    if (defaultWallet != null) _fromWalletId = defaultWallet.id;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _adminFeeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (_fromWalletId == null || _toWalletId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih dompet asal dan tujuan')));
      return;
    }
    if (_fromWalletId == _toWalletId) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Dompet asal dan tujuan tidak boleh sama')));
      return;
    }
    final amount = double.tryParse(
            _amountCtrl.text.replaceAll('.', '').replaceAll(',', '')) ??
        0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Masukkan jumlah transfer yang valid')));
      return;
    }

    setState(() => _isSubmitting = true);
    final adminFee = double.tryParse(
            _adminFeeCtrl.text.replaceAll('.', '').replaceAll(',', '')) ??
        0;

    final ok = await ref.read(walletNotifierProvider.notifier).createTransfer(
          fromWalletId: _fromWalletId!,
          toWalletId: _toWalletId!,
          amount: amount,
          adminFee: adminFee,
          date: DateFormat('yyyy-MM-dd').format(_date),
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Transfer berhasil dicatat!'),
        backgroundColor: Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal mencatat transfer. Coba lagi.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = ref.watch(walletNotifierProvider).wallets;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Transfer Antar Dompet',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // Dari Dompet
            DropdownButtonFormField<String>(
              value: _fromWalletId,
              decoration: InputDecoration(
                labelText: 'Dari Dompet',
                prefixIcon: const Icon(Icons.arrow_circle_up_outlined,
                    color: Colors.red),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
              items: wallets
                  .map((w) => DropdownMenuItem(
                      value: w.id,
                      child: Text(
                          '${w.name} (${formatRupiah(w.currentBalance)})')))
                  .toList(),
              onChanged: (v) => setState(() => _fromWalletId = v),
            ),
            const SizedBox(height: 14),

            // Ke Dompet
            DropdownButtonFormField<String>(
              value: _toWalletId,
              decoration: InputDecoration(
                labelText: 'Ke Dompet',
                prefixIcon: const Icon(Icons.arrow_circle_down_outlined,
                    color: Color(0xFF00897B)),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
              items: wallets
                  .map(
                      (w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                  .toList(),
              onChanged: (v) => setState(() => _toWalletId = v),
            ),
            const SizedBox(height: 14),

            // Jumlah
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Jumlah Transfer (Rp)',
                prefixIcon: const Icon(Icons.payments_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 14),

            // Biaya Admin
            TextField(
              controller: _adminFeeCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Biaya Admin (Rp) — opsional',
                prefixIcon: const Icon(Icons.price_change_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 14),

            // Tanggal
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Tanggal',
                  prefixIcon: const Icon(Icons.calendar_today_outlined),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  filled: true,
                ),
                child: Text(formatTanggal(_date)),
              ),
            ),
            const SizedBox(height: 14),

            // Catatan
            TextField(
              controller: _notesCtrl,
              decoration: InputDecoration(
                labelText: 'Catatan (opsional)',
                prefixIcon: const Icon(Icons.notes_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 20),

            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : const Text('Catat Transfer',
                      style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
