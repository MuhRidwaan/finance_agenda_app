import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/sheet_widgets.dart';
import '../../features/savings/data/saving_model.dart';
import '../../features/savings/providers/saving_provider.dart';
import '../../main.dart' show kBorderRadius;

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(savingNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tabungan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateGoalSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Buat Goal'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(savingNotifierProvider.notifier).fetchGoals(),
        child: _buildBody(context, ref, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, SavingState state) {
    if (state.isLoading && state.goals.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.goals.isEmpty) {
      return Center(child: Text(state.errorMessage!));
    }
    if (state.goals.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Belum ada goal tabungan.\nBuat goal pertama Anda!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: state.goals.length,
      itemBuilder: (context, index) {
        final goal = state.goals[index];
        return _SavingGoalCard(
          goal: goal,
          onContribute: () => _showContributeSheet(context, ref, goal),
          onWithdraw: () => _showWithdrawSheet(context, ref, goal),
          onInvite: () => _showInviteSheet(context, ref, goal.id),
          onEdit: () => _showEditGoalSheet(context, ref, goal),
          onDelete: () => _confirmDelete(context, ref, goal),
          onDetail: () =>
              context.push('/savings/${goal.id}/detail', extra: goal),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// SavingGoalCard
// ---------------------------------------------------------------------------

class _SavingGoalCard extends StatelessWidget {
  const _SavingGoalCard({
    required this.goal,
    required this.onContribute,
    required this.onWithdraw,
    required this.onInvite,
    required this.onEdit,
    required this.onDelete,
    required this.onDetail,
  });

  final SavingGoal goal;
  final VoidCallback onContribute;
  final VoidCallback onWithdraw;
  final VoidCallback onInvite;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final progressColor =
        goal.isCompleted ? Colors.green : const Color(0xFF00897B);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: progressColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.account_balance_wallet_outlined,
                      color: progressColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Deadline: ${formatTanggal(goal.deadline)}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                if (goal.isCompleted)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Tercapai!',
                      style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                // ── Edit / Delete menu ───────────────────────────────
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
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
                          Icon(Icons.delete_outline,
                              size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Hapus', style: TextStyle(color: Colors.red)),
                        ])),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Progress Bar ─────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: goal.progress,
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
            const SizedBox(height: 8),

            // ── Amounts ──────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Terkumpul',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.grey)),
                    Text(formatRupiah(goal.currentAmount),
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: progressColor)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Target',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.grey)),
                    Text(formatRupiah(goal.targetAmount),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Sisa: ${formatRupiah(goal.remaining)}  •  ${(goal.progress * 100).toStringAsFixed(1)}%',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // ── Action Buttons ────────────────────────────────────────
            // Baris 1: Setor (kiri) & Tarik (kanan)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onContribute,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Setor'),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onWithdraw,
                    icon: const Icon(Icons.remove, size: 18),
                    label: const Text('Tarik Dana'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange.shade700,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Baris 2: Undang Anggota
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onInvite,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Undang Anggota'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Detail button
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onDetail,
                icon: const Icon(Icons.bar_chart_outlined, size: 18),
                label: const Text('Lihat Riwayat & Proporsi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sheet launchers
// ---------------------------------------------------------------------------

void _showCreateGoalSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _GoalFormSheet(ref: ref),
  );
}

void _showEditGoalSheet(BuildContext context, WidgetRef ref, SavingGoal goal) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _GoalFormSheet(ref: ref, existing: goal),
  );
}

void _showContributeSheet(
    BuildContext context, WidgetRef ref, SavingGoal goal) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _AmountDateSheet(ref: ref, goal: goal, isWithdraw: false),
  );
}

void _showWithdrawSheet(BuildContext context, WidgetRef ref, SavingGoal goal) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _AmountDateSheet(ref: ref, goal: goal, isWithdraw: true),
  );
}

void _showInviteSheet(BuildContext context, WidgetRef ref, String goalId) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => InviteMemberSheet(
      onInvite: (email) => ref
          .read(savingNotifierProvider.notifier)
          .addMember(goalId: goalId, email: email),
    ),
  );
}

Future<void> _confirmDelete(
    BuildContext context, WidgetRef ref, SavingGoal goal) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Goal?'),
      content: Text('Goal "${goal.title}" akan dihapus permanen.'),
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
    final ok =
        await ref.read(savingNotifierProvider.notifier).deleteGoal(goal.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Goal berhasil dihapus.' : 'Gagal menghapus goal.'),
        backgroundColor: ok ? const Color(0xFF00897B) : Colors.red,
      ));
    }
  }
}

// ---------------------------------------------------------------------------
// Goal Form Sheet (Create & Edit)
// ---------------------------------------------------------------------------

class _GoalFormSheet extends StatefulWidget {
  const _GoalFormSheet({required this.ref, this.existing});
  final WidgetRef ref;
  final SavingGoal? existing;

  @override
  State<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<_GoalFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _targetCtrl;
  late DateTime _deadline;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _targetCtrl = TextEditingController(
        text: widget.existing != null
            ? widget.existing!.targetAmount.toStringAsFixed(0)
            : '');
    _deadline = widget.existing?.deadline ??
        DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final title = _titleCtrl.text.trim();
    final target =
        double.parse(_targetCtrl.text.replaceAll('.', '').replaceAll(',', ''));

    bool ok;
    if (_isEdit) {
      ok = await widget.ref.read(savingNotifierProvider.notifier).updateGoal(
            id: widget.existing!.id,
            title: title,
            targetAmount: target,
            deadline: _deadline,
          );
    } else {
      ok = await widget.ref.read(savingNotifierProvider.notifier).createGoal(
            title: title,
            targetAmount: target,
            deadline: _deadline,
          );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
            ? 'Goal berhasil diperbarui!'
            : 'Goal tabungan berhasil dibuat!'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal menyimpan. Coba lagi.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetWrapper(
      title: _isEdit ? 'Edit Goal Tabungan' : 'Buat Goal Tabungan',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheetField(
              controller: _titleCtrl,
              label: 'Nama Goal',
              icon: Icons.flag_outlined,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Nama tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: 14),
            sheetField(
              controller: _targetCtrl,
              label: 'Target (Rp)',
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
            InkWell(
              onTap: _pickDeadline,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Deadline',
                  prefixIcon: const Icon(Icons.calendar_today_outlined),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  filled: true,
                ),
                child: Text(formatTanggal(_deadline)),
              ),
            ),
            const SizedBox(height: 20),
            SheetSubmitButton(
              isSubmitting: _isSubmitting,
              label: _isEdit ? 'Simpan Perubahan' : 'Buat Goal',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Amount + Date Sheet (Setor & Tarik Dana)
// ---------------------------------------------------------------------------

class _AmountDateSheet extends StatefulWidget {
  const _AmountDateSheet({
    required this.ref,
    required this.goal,
    required this.isWithdraw,
  });
  final WidgetRef ref;
  final SavingGoal goal;
  final bool isWithdraw;

  @override
  State<_AmountDateSheet> createState() => _AmountDateSheetState();
}

class _AmountDateSheetState extends State<_AmountDateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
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
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final amount =
        double.parse(_amountCtrl.text.replaceAll('.', '').replaceAll(',', ''));

    bool ok;
    if (widget.isWithdraw) {
      ok = await widget.ref
          .read(savingNotifierProvider.notifier)
          .withdraw(goalId: widget.goal.id, amount: amount, date: _date);
    } else {
      ok = await widget.ref
          .read(savingNotifierProvider.notifier)
          .contribute(goalId: widget.goal.id, amount: amount, date: _date);
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.isWithdraw
            ? 'Penarikan berhasil!'
            : 'Setoran berhasil disimpan!'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal. Coba lagi.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetWrapper(
      title: widget.isWithdraw ? 'Tarik Dana' : 'Tambah Setoran',
      subtitle: widget.goal.title,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheetField(
              controller: _amountCtrl,
              label: widget.isWithdraw
                  ? 'Nominal Penarikan (Rp)'
                  : 'Nominal Setoran (Rp)',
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
            const SizedBox(height: 20),
            SheetSubmitButton(
              isSubmitting: _isSubmitting,
              label: widget.isWithdraw ? 'Tarik Dana' : 'Simpan Setoran',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
