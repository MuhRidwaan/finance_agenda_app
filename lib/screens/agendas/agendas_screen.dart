import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/sheet_widgets.dart';
import '../../features/agendas/data/agenda_model.dart';
import '../../features/agendas/providers/agenda_provider.dart';
import '../../main.dart' show kBorderRadius;

class AgendasScreen extends ConsumerWidget {
  const AgendasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(agendaNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Agenda')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAgendaFormSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Buat Agenda'),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(agendaNotifierProvider.notifier).fetchAgendas(),
        child: _buildBody(context, ref, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, AgendaState state) {
    if (state.isLoading && state.agendas.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.agendas.isEmpty) {
      return Center(child: Text(state.errorMessage!));
    }
    if (state.agendas.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_month_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Belum ada agenda.\nBuat agenda pertama Anda!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: state.agendas.length,
      itemBuilder: (context, index) {
        final agenda = state.agendas[index];
        return _AgendaCard(
          agenda: agenda,
          onInvite: () => showInviteAgendaSheet(context, ref, agenda.id),
          onEdit: () => showAgendaFormSheet(context, ref, existing: agenda),
          onDelete: () => confirmDeleteAgenda(context, ref, agenda),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// AgendaCard
// ---------------------------------------------------------------------------

class _AgendaCard extends StatelessWidget {
  const _AgendaCard({
    required this.agenda,
    required this.onInvite,
    required this.onEdit,
    required this.onDelete,
  });

  final Agenda agenda;
  final VoidCallback onInvite;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isOngoing =
        agenda.startDate.isBefore(now) && agenda.endDate.isAfter(now);
    final isPast = agenda.endDate.isBefore(now);

    Color statusColor;
    String statusLabel;
    if (isOngoing) {
      statusColor = const Color(0xFF00897B);
      statusLabel = 'Berlangsung';
    } else if (isPast) {
      statusColor = Colors.grey;
      statusLabel = 'Selesai';
    } else {
      statusColor = Colors.blueAccent;
      statusLabel = 'Akan Datang';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(kBorderRadius),
        onTap: () => context.push('/agendas/${agenda.id}/detail', extra: agenda),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      Icon(Icons.event_outlined, color: statusColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agenda.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (agenda.description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          agenda.description,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.grey),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: agenda.isCompleted
                        ? Colors.green.withOpacity(0.12)
                        : statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    agenda.isCompleted ? 'Terlaksana' : statusLabel,
                    style: TextStyle(
                        color: agenda.isCompleted ? Colors.green.shade700 : statusColor,
                        fontSize: 11,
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
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // ── Date Range & Status Toggle ───────────────────────────
            Row(
              children: [
                const Icon(Icons.schedule_outlined,
                    size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${_fmtDt(agenda.startDate)}  →  ${_fmtDt(agenda.endDate)}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.grey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),



            // ── Action Buttons ────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Consumer(
                    builder: (context, ref, _) {
                      return OutlinedButton.icon(
                        onPressed: () {
                          final newStatus =
                              agenda.isCompleted ? 'pending' : 'completed';
                          ref
                              .read(agendaNotifierProvider.notifier)
                              .updateStatus(id: agenda.id, status: newStatus);
                        },
                        icon: Icon(
                          agenda.isCompleted
                              ? Icons.undo
                              : Icons.check_circle_outline,
                          size: 18,
                          color: agenda.isCompleted ? Colors.orange : Colors.green,
                        ),
                        label: Text(
                          agenda.isCompleted
                              ? 'Tandai Belum'
                              : 'Tandai Terlaksana',
                          style: TextStyle(
                            color: agenda.isCompleted ? Colors.orange : Colors.green,
                            fontSize: 12,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onInvite,
                    icon: const Icon(Icons.person_add_outlined, size: 18),
                    label: const Text('Undang', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  }

  String _fmtDt(DateTime dt) =>
      '${formatTanggal(dt)} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}

// ---------------------------------------------------------------------------
// Sheet launchers
// ---------------------------------------------------------------------------

void showAgendaFormSheet(BuildContext context, WidgetRef ref,
    {Agenda? existing}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => AgendaFormSheet(ref: ref, existing: existing),
  );
}

void showInviteAgendaSheet(BuildContext context, WidgetRef ref, String agendaId) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => InviteMemberSheet(
      onInvite: (email) => ref
          .read(agendaNotifierProvider.notifier)
          .addMember(agendaId: agendaId, email: email),
    ),
  );
}

Future<void> confirmDeleteAgenda(
    BuildContext context, WidgetRef ref, Agenda agenda, {VoidCallback? onSuccess}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Agenda?'),
      content: Text('Agenda "${agenda.title}" akan dihapus permanen.'),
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
        await ref.read(agendaNotifierProvider.notifier).deleteAgenda(agenda.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(ok ? 'Agenda berhasil dihapus.' : 'Gagal menghapus agenda.'),
        backgroundColor: ok ? const Color(0xFF00897B) : Colors.red,
      ));
      if (ok && onSuccess != null) onSuccess();
    }
  }
}

// ---------------------------------------------------------------------------
// Agenda Form Sheet (Create & Edit)
// ---------------------------------------------------------------------------

class AgendaFormSheet extends StatefulWidget {
  const AgendaFormSheet({super.key, required this.ref, this.existing});
  final WidgetRef ref;
  final Agenda? existing;

  @override
  State<AgendaFormSheet> createState() => _AgendaFormSheetState();
}

class _AgendaFormSheetState extends State<AgendaFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _startDate = widget.existing?.startDate ?? DateTime.now();
    _endDate = widget.existing?.endDate ??
        DateTime.now().add(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    final combined =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _startDate = combined;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(const Duration(hours: 1));
        }
      } else {
        _endDate = combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tanggal selesai harus setelah tanggal mulai'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    setState(() => _isSubmitting = true);

    bool ok;
    if (_isEdit) {
      ok = await widget.ref.read(agendaNotifierProvider.notifier).updateAgenda(
            id: widget.existing!.id,
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            startDate: _startDate,
            endDate: _endDate,
          );
    } else {
      ok = await widget.ref.read(agendaNotifierProvider.notifier).createAgenda(
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            startDate: _startDate,
            endDate: _endDate,
          );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEdit
            ? 'Agenda berhasil diperbarui!'
            : 'Agenda berhasil dibuat!'),
        backgroundColor: const Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal menyimpan. Coba lagi.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  String _fmtDt(DateTime dt) =>
      '${formatTanggal(dt)}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return SheetWrapper(
      title: _isEdit ? 'Edit Agenda' : 'Buat Agenda Baru',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheetField(
              controller: _titleCtrl,
              label: 'Judul Agenda',
              icon: Icons.title,
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Judul tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: 14),
            sheetField(
              controller: _descCtrl,
              label: 'Deskripsi (opsional)',
              icon: Icons.notes_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => _pickDateTime(isStart: true),
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Tanggal & Waktu Mulai',
                  prefixIcon: const Icon(Icons.play_circle_outline),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  filled: true,
                ),
                child: Text(_fmtDt(_startDate)),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => _pickDateTime(isStart: false),
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Tanggal & Waktu Selesai',
                  prefixIcon: const Icon(Icons.stop_circle_outlined),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  filled: true,
                ),
                child: Text(_fmtDt(_endDate)),
              ),
            ),
            const SizedBox(height: 20),
            SheetSubmitButton(
              isSubmitting: _isSubmitting,
              label: _isEdit ? 'Simpan Perubahan' : 'Buat Agenda',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
