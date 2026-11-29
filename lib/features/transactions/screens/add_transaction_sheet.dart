import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../../wallets/data/wallet_model.dart';
import '../../wallets/providers/wallet_provider.dart';
import '../data/category_model.dart';
import '../data/category_repository.dart';
import '../data/transaction_model.dart';
import '../providers/transaction_provider.dart';

/// Buka sheet tambah transaksi baru.
Future<void> showAddTransactionSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _TransactionFormSheet(),
  );
}

/// Buka sheet edit transaksi yang sudah ada.
Future<void> showEditTransactionSheet(
    BuildContext context, TransactionModel tx) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _TransactionFormSheet(existing: tx),
  );
}

class _TransactionFormSheet extends ConsumerStatefulWidget {
  const _TransactionFormSheet({this.existing});
  final TransactionModel? existing;

  @override
  ConsumerState<_TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<_TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;

  Category? _selectedCategory;
  WalletModel? _selectedWallet;
  late DateTime _selectedDate;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    _amountCtrl = TextEditingController(
        text: tx != null ? tx.amount.toStringAsFixed(0) : '');
    _notesCtrl = TextEditingController(text: tx?.notes ?? '');
    _selectedDate = tx?.date ?? DateTime.now();
    // Category will be pre-selected once categories load
    // Wallet will be pre-selected once wallets load (default wallet)
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih kategori terlebih dahulu')));
      return;
    }

    setState(() => _isSubmitting = true);
    final amount = double.tryParse(
            _amountCtrl.text.replaceAll('.', '').replaceAll(',', '')) ??
        0;
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    bool ok;
    if (_isEdit) {
      ok = await ref
          .read(transactionNotifierProvider.notifier)
          .updateTransaction(
            id: widget.existing!.id,
            categoryId: _selectedCategory!.id,
            amount: amount,
            date: dateStr,
            notes: _notesCtrl.text.trim(),
            walletId: _selectedWallet?.id,
          );
    } else {
      ok = await ref.read(transactionNotifierProvider.notifier).addTransaction(
            categoryId: _selectedCategory!.id,
            amount: amount,
            date: dateStr,
            notes: _notesCtrl.text.trim(),
            walletId: _selectedWallet?.id,
          );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
            ? 'Transaksi berhasil diperbarui!'
            : 'Transaksi berhasil disimpan!'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal menyimpan transaksi. Coba lagi.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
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
              _isEdit ? 'Edit Transaksi' : 'Tambah Transaksi',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // ── Nominal ──────────────────────────────────────────────
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixIcon: const Icon(Icons.payments_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
              validator: (v) {
                final n = double.tryParse(
                    v?.replaceAll('.', '').replaceAll(',', '') ?? '');
                if (n == null || n <= 0) return 'Masukkan nominal yang valid';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // ── Kategori ─────────────────────────────────────────────
            categoriesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Gagal memuat kategori',
                  style: TextStyle(color: Colors.red)),
              data: (categories) {
                // Pre-select category when editing
                _selectedCategory ??= _isEdit
                    ? categories
                        .where((c) => c.id == widget.existing!.category.id)
                        .firstOrNull
                    : null;
                return DropdownButtonFormField<Category>(
                  value: _selectedCategory,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    prefixIcon: const Icon(Icons.category_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    filled: true,
                  ),
                  items: categories
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Row(children: [
                              Icon(iconFromString(c.icon),
                                  size: 18,
                                  color: c.isIncome
                                      ? const Color(0xFF00897B)
                                      : Colors.redAccent),
                              const SizedBox(width: 8),
                              Text(c.name),
                              const SizedBox(width: 6),
                              Text(c.isIncome ? '(+)' : '(-)',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: c.isIncome
                                          ? const Color(0xFF00897B)
                                          : Colors.redAccent)),
                            ]),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val),
                  validator: (_) =>
                      _selectedCategory == null ? 'Pilih kategori' : null,
                );
              },
            ),
            const SizedBox(height: 14),

            // ── Dompet (opsional) ─────────────────────────────────────
            Consumer(
              builder: (context, ref, child) {
                final walletState = ref.watch(walletNotifierProvider);
                final wallets = walletState.wallets;

                // Pre-select default wallet
                if (_selectedWallet == null && wallets.isNotEmpty && !_isEdit) {
                  _selectedWallet = walletState.defaultWallet ?? wallets.first;
                }
                // Pre-select existing wallet when editing
                if (_selectedWallet == null &&
                    _isEdit &&
                    widget.existing?.walletId != null &&
                    wallets.isNotEmpty) {
                  _selectedWallet = wallets
                      .where((w) => w.id == widget.existing!.walletId)
                      .firstOrNull;
                }

                return DropdownButtonFormField<WalletModel?>(
                  value: _selectedWallet,
                  decoration: InputDecoration(
                    labelText: 'Dompet (opsional)',
                    prefixIcon:
                        const Icon(Icons.account_balance_wallet_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    filled: true,
                  ),
                  items: [
                    const DropdownMenuItem<WalletModel?>(
                      value: null,
                      child: Text('Semua Dompet / Dompet Utama'),
                    ),
                    ...wallets
                        .map((w) => DropdownMenuItem<WalletModel?>(
                              value: w,
                              child: Row(children: [
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: _hexColor(w.color),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(w.name),
                                if (w.isDefault) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.star_rounded,
                                      size: 14, color: Colors.amber),
                                ],
                              ]),
                            ))
                        .toList(),
                  ],
                  onChanged: (val) => setState(() => _selectedWallet = val),
                );
              },
            ),
            const SizedBox(height: 14),

            // ── Tanggal ───────────────────────────────────────────────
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
                child: Text(formatTanggal(_selectedDate)),
              ),
            ),
            const SizedBox(height: 14),

            // ── Catatan ───────────────────────────────────────────────
            TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Catatan (opsional)',
                prefixIcon: const Icon(Icons.notes_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
              ),
            ),
            const SizedBox(height: 20),

            // ── Tombol Simpan ─────────────────────────────────────────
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
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Transaksi',
                      style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

Color _hexColor(String hex) {
  final clean = hex.replaceAll('#', '');
  try {
    return Color(int.parse('FF$clean', radix: 16));
  } catch (_) {
    return const Color(0xFF6366F1);
  }
}
