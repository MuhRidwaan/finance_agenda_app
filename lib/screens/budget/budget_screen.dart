import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/sheet_widgets.dart';
import '../../features/budget/data/budget_model.dart';
import '../../features/budget/providers/budget_provider.dart';
import '../../features/transactions/data/category_repository.dart';
import '../../main.dart' show kBorderRadius;

// ---------------------------------------------------------------------------
// Month–Year Picker Dialog
// ---------------------------------------------------------------------------

/// Menampilkan dialog pemilih bulan dan tahun.
/// Mengembalikan [DateTime] dengan hari=1, atau null jika dibatalkan.
Future<DateTime?> showMonthYearPicker({
  required BuildContext context,
  required int initialMonth,
  required int initialYear,
}) async {
  int pickedYear = initialYear;
  int pickedMonth = initialMonth;

  final result = await showDialog<DateTime>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          final monthNames = [
            'Januari',
            'Februari',
            'Maret',
            'April',
            'Mei',
            'Juni',
            'Juli',
            'Agustus',
            'September',
            'Oktober',
            'November',
            'Desember',
          ];

          return AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kBorderRadius)),
            title: const Text('Pilih Periode'),
            content: SizedBox(
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Year Selector ─────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => setDialogState(() => pickedYear--),
                      ),
                      Text(
                        '$pickedYear',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => setDialogState(() => pickedYear++),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // ── Month Grid ────────────────────────────────────────
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 2.2,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: 12,
                    itemBuilder: (_, i) {
                      final isSelected = (i + 1) == pickedMonth;
                      return GestureDetector(
                        onTap: () => setDialogState(() => pickedMonth = i + 1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF00897B)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF00897B)
                                  : Colors.grey.shade300,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            monthNames[i],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(ctx, DateTime(pickedYear, pickedMonth)),
                child: const Text('Pilih'),
              ),
            ],
          );
        },
      );
    },
  );

  return result;
}

// ---------------------------------------------------------------------------
// Budget Screen
// ---------------------------------------------------------------------------

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(budgetNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Budget Bulanan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showBudgetFormSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Buat Budget'),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(budgetNotifierProvider.notifier).fetchBudgets(),
        child: _buildBody(context, ref, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, BudgetState state) {
    if (state.isLoading && state.budgets.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final now = DateTime.now();
    final month = state.selectedMonth ?? now.month;
    final year = state.selectedYear ?? now.year;

    final monthNames = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return Column(
      children: [
        // ── Month–Year Selector ────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ← Previous month
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Bulan sebelumnya',
                onPressed: () {
                  final prev = DateTime(year, month - 1);
                  ref
                      .read(budgetNotifierProvider.notifier)
                      .fetchBudgets(month: prev.month, year: prev.year);
                },
              ),

              // Tap to open month–year picker
              GestureDetector(
                onTap: () async {
                  final picked = await showMonthYearPicker(
                    context: context,
                    initialMonth: month,
                    initialYear: year,
                  );
                  if (picked != null) {
                    ref
                        .read(budgetNotifierProvider.notifier)
                        .fetchBudgets(month: picked.month, year: picked.year);
                  }
                },
                child: Row(
                  children: [
                    Text(
                      '${monthNames[month - 1]} $year',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, color: Color(0xFF00897B)),
                  ],
                ),
              ),

              // Next month →
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Bulan berikutnya',
                onPressed: () {
                  final next = DateTime(year, month + 1);
                  ref
                      .read(budgetNotifierProvider.notifier)
                      .fetchBudgets(month: next.month, year: next.year);
                },
              ),
            ],
          ),
        ),

        const Divider(height: 1),

        if (state.budgets.isEmpty)
          const Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pie_chart_outline, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada batas budget untuk bulan ini.\nBuat budget baru untuk mengontrol pengeluaran!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: state.budgets.length,
              itemBuilder: (context, index) {
                final budget = state.budgets[index];
                return _BudgetCard(budget: budget, ref: ref);
              },
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Budget Card
// ---------------------------------------------------------------------------

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.budget, required this.ref});
  final Budget budget;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final isExceeded = budget.percentage >= 100;
    final isWarning = budget.percentage >= 80 && !isExceeded;

    Color color;
    if (isExceeded) {
      color = Colors.red;
    } else if (isWarning) {
      color = Colors.orange;
    } else {
      color = const Color(0xFF00897B);
    }

    final catLabel = budget.categoryName ?? 'Semua Kategori (Global)';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    catLabel,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showBudgetFormSheet(context, ref, existing: budget);
                    } else if (val == 'delete') {
                      ref
                          .read(budgetNotifierProvider.notifier)
                          .deleteBudget(budget.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(
                        value: 'delete',
                        child:
                            Text('Hapus', style: TextStyle(color: Colors.red))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (budget.percentage / 100).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Terpakai: ${formatRupiah(budget.usedAmount)}',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                Text(
                  'Limit: ${formatRupiah(budget.amount)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Sisa: ${formatRupiah(budget.remainingAmount)}  •  ${budget.percentage.toStringAsFixed(1)}%',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Budget Form Sheet
// ---------------------------------------------------------------------------

void _showBudgetFormSheet(BuildContext context, WidgetRef ref,
    {Budget? existing}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _BudgetFormSheet(ref: ref, existing: existing),
  );
}

class _BudgetFormSheet extends StatefulWidget {
  const _BudgetFormSheet({required this.ref, this.existing});
  final WidgetRef ref;
  final Budget? existing;

  @override
  State<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<_BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  String? _selectedCategoryId;
  late int _selectedMonth;
  late int _selectedYear;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _amountCtrl = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.amount.toStringAsFixed(0)
          : '',
    );
    _selectedCategoryId = widget.existing?.categoryId;
    _selectedMonth = widget.existing?.month ?? now.month;
    _selectedYear = widget.existing?.year ?? now.year;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPeriod() async {
    final picked = await showMonthYearPicker(
      context: context,
      initialMonth: _selectedMonth,
      initialYear: _selectedYear,
    );
    if (picked != null) {
      setState(() {
        _selectedMonth = picked.month;
        _selectedYear = picked.year;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final amount =
        double.parse(_amountCtrl.text.replaceAll('.', '').replaceAll(',', ''));

    bool ok;
    if (_isEdit) {
      ok = await widget.ref.read(budgetNotifierProvider.notifier).updateBudget(
            id: widget.existing!.id,
            categoryId: _selectedCategoryId,
            amount: amount,
            month: _selectedMonth,
            year: _selectedYear,
          );
    } else {
      ok = await widget.ref.read(budgetNotifierProvider.notifier).createBudget(
            categoryId: _selectedCategoryId,
            amount: amount,
            month: _selectedMonth,
            year: _selectedYear,
          );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(_isEdit ? 'Budget diperbarui!' : 'Budget berhasil dibuat!'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal menyimpan budget.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetWrapper(
      title: _isEdit ? 'Edit Budget Bulanan' : 'Buat Budget Bulanan',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Period Selector ──────────────────────────────────────
            GestureDetector(
              onTap: _isEdit ? null : _pickPeriod,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).inputDecorationTheme.fillColor ??
                      Colors.grey.shade100,
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 20,
                      color: _isEdit ? Colors.grey : const Color(0xFF00897B),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Periode Budget',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_monthNames[_selectedMonth - 1]} $_selectedYear',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_isEdit)
                      const Icon(Icons.arrow_drop_down,
                          color: Color(0xFF00897B)),
                  ],
                ),
              ),
            ),

            if (_isEdit)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text(
                  'Periode tidak dapat diubah saat edit.',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
              ),

            const SizedBox(height: 14),

            // ── Amount ───────────────────────────────────────────────
            sheetField(
              controller: _amountCtrl,
              label: 'Batas Budget (Rp)',
              icon: Icons.payments_outlined,
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = double.tryParse(
                    v?.replaceAll('.', '').replaceAll(',', '') ?? '');
                if (n == null || n <= 0) return 'Masukkan nominal valid';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // ── Category Dropdown ────────────────────────────────────
            Consumer(
              builder: (context, ref, _) {
                final categoriesAsync = ref.watch(categoriesProvider);
                return categoriesAsync.when(
                  data: (categories) {
                    return DropdownButtonFormField<String?>(
                      value: _selectedCategoryId,
                      decoration: InputDecoration(
                        labelText: 'Kategori (Opsional)',
                        prefixIcon: const Icon(Icons.category_outlined),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                        filled: true,
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Semua Kategori (Global)'),
                        ),
                        ...categories.map(
                          (c) => DropdownMenuItem<String?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedCategoryId = val),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                );
              },
            ),
            const SizedBox(height: 20),

            SheetSubmitButton(
              isSubmitting: _isSubmitting,
              label: _isEdit ? 'Simpan' : 'Buat Budget',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
