import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/formatters.dart';
import '../../core/widgets/sheet_widgets.dart';
import '../../features/agendas/data/agenda_model.dart';
import '../../features/agendas/providers/agenda_provider.dart';
import '../../main.dart' show kBorderRadius;

// ---------------------------------------------------------------------------
// Agendas Screen
// ---------------------------------------------------------------------------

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

    final filtered = state.filtered;

    return Column(
      children: [
        // ── Filter Chips ─────────────────────────────────────────────
        _FilterBar(activeFilter: state.activeFilter),
        const Divider(height: 1),

        if (state.agendas.isEmpty)
          const Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_month_outlined,
                      size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada agenda.\nBuat agenda pertama Anda!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        else if (filtered.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.filter_list_off,
                      size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(
                    'Tidak ada agenda\nuntuk filter "${state.activeFilter.label}"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final agenda = filtered[index];
                return _AgendaCard(
                  agenda: agenda,
                  onInvite: () =>
                      showInviteAgendaSheet(context, ref, agenda.id),
                  onEdit: () =>
                      showAgendaFormSheet(context, ref, existing: agenda),
                  onDelete: () => confirmDeleteAgenda(context, ref, agenda),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Filter Bar
// ---------------------------------------------------------------------------

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.activeFilter});
  final AgendaFilter activeFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: AgendaFilter.values.map((f) {
          final isActive = f == activeFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(f.label),
              selected: isActive,
              onSelected: (_) =>
                  ref.read(agendaNotifierProvider.notifier).setFilter(f),
              selectedColor: const Color(0xFF00897B).withOpacity(0.15),
              checkmarkColor: const Color(0xFF00897B),
              labelStyle: TextStyle(
                color: isActive ? const Color(0xFF00897B) : null,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              side: BorderSide(
                color:
                    isActive ? const Color(0xFF00897B) : Colors.grey.shade300,
              ),
              showCheckmark: false,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
            ),
          );
        }).toList(),
      ),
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

    // Tentukan status display
    _AgendaDisplayStatus display;
    if (agenda.isCompleted) {
      display = _AgendaDisplayStatus.completed;
    } else if (agenda.isCancelled) {
      display = _AgendaDisplayStatus.cancelled;
    } else if (agenda.isUnscheduled) {
      display = _AgendaDisplayStatus.unscheduled;
    } else if (agenda.startDate!.isBefore(now) &&
        agenda.endDate!.isAfter(now)) {
      display = _AgendaDisplayStatus.ongoing;
    } else if (agenda.startDate!.isAfter(now)) {
      display = _AgendaDisplayStatus.upcoming;
    } else {
      display = _AgendaDisplayStatus.past;
    }

    final color = display.color;
    final label = display.label;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kBorderRadius)),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(kBorderRadius),
        onTap: () =>
            context.push('/agendas/${agenda.id}/detail', extra: agenda),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ───────────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      agenda.isUnscheduled
                          ? Icons.lightbulb_outline
                          : Icons.event_outlined,
                      color: color,
                      size: 22,
                    ),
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
                  // Status badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  // Edit / Delete menu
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

              // ── Date Row ─────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    agenda.isUnscheduled
                        ? Icons.event_busy_outlined
                        : Icons.schedule_outlined,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      agenda.isUnscheduled
                          ? 'Belum dijadwalkan'
                          : '${_fmtDt(agenda.startDate!)}  →  ${_fmtDt(agenda.endDate!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: agenda.isUnscheduled
                                ? Colors.orange.shade700
                                : Colors.grey,
                            fontStyle: agenda.isUnscheduled
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── Action Buttons ────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, _) {
                        // Status toggle: cycle pending ↔ completed
                        // Tambahkan opsi "Batalkan" via long press / popup
                        final isCompleted = agenda.isCompleted;
                        final isCancelled = agenda.isCancelled;

                        if (isCancelled) {
                          // Tombol restore dari cancelled
                          return OutlinedButton.icon(
                            onPressed: () => ref
                                .read(agendaNotifierProvider.notifier)
                                .updateStatus(id: agenda.id, status: 'pending'),
                            icon: const Icon(Icons.restore,
                                size: 18, color: Colors.blueAccent),
                            label: const Text('Pulihkan',
                                style: TextStyle(
                                    color: Colors.blueAccent, fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10))),
                          );
                        }

                        return PopupMenuButton<String>(
                          onSelected: (val) => ref
                              .read(agendaNotifierProvider.notifier)
                              .updateStatus(id: agenda.id, status: val),
                          itemBuilder: (_) => [
                            if (!isCompleted)
                              const PopupMenuItem(
                                value: 'completed',
                                child: Row(children: [
                                  Icon(Icons.check_circle_outline,
                                      size: 18, color: Colors.green),
                                  SizedBox(width: 8),
                                  Text('Tandai Terlaksana'),
                                ]),
                              ),
                            if (isCompleted)
                              const PopupMenuItem(
                                value: 'pending',
                                child: Row(children: [
                                  Icon(Icons.undo,
                                      size: 18, color: Colors.orange),
                                  SizedBox(width: 8),
                                  Text('Tandai Belum'),
                                ]),
                              ),
                            const PopupMenuItem(
                              value: 'cancelled',
                              child: Row(children: [
                                Icon(Icons.cancel_outlined,
                                    size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Tidak Terlaksana',
                                    style: TextStyle(color: Colors.red)),
                              ]),
                            ),
                          ],
                          child: OutlinedButton.icon(
                            onPressed: null,
                            icon: Icon(
                              isCompleted
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 18,
                              color: isCompleted
                                  ? Colors.green
                                  : const Color(0xFF00897B),
                            ),
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isCompleted ? 'Terlaksana' : 'Ubah Status',
                                  style: TextStyle(
                                    color: isCompleted
                                        ? Colors.green
                                        : const Color(0xFF00897B),
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 16,
                                  color: isCompleted
                                      ? Colors.green
                                      : const Color(0xFF00897B),
                                ),
                              ],
                            ),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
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
                      label:
                          const Text('Undang', style: TextStyle(fontSize: 12)),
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
// Display status helper
// ---------------------------------------------------------------------------

enum _AgendaDisplayStatus {
  ongoing,
  upcoming,
  unscheduled,
  past,
  completed,
  cancelled,
}

extension _StatusDisplay on _AgendaDisplayStatus {
  Color get color {
    switch (this) {
      case _AgendaDisplayStatus.ongoing:
        return const Color(0xFF00897B);
      case _AgendaDisplayStatus.upcoming:
        return Colors.blueAccent;
      case _AgendaDisplayStatus.unscheduled:
        return Colors.orange;
      case _AgendaDisplayStatus.past:
        return Colors.grey;
      case _AgendaDisplayStatus.completed:
        return Colors.green;
      case _AgendaDisplayStatus.cancelled:
        return Colors.red;
    }
  }

  String get label {
    switch (this) {
      case _AgendaDisplayStatus.ongoing:
        return 'Berlangsung';
      case _AgendaDisplayStatus.upcoming:
        return 'Akan Datang';
      case _AgendaDisplayStatus.unscheduled:
        return 'Rencana';
      case _AgendaDisplayStatus.past:
        return 'Lewat';
      case _AgendaDisplayStatus.completed:
        return 'Terlaksana';
      case _AgendaDisplayStatus.cancelled:
        return 'Dibatalkan';
    }
  }
}

// ---------------------------------------------------------------------------
// Sheet Launchers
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

void showInviteAgendaSheet(
    BuildContext context, WidgetRef ref, String agendaId) {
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
    BuildContext context, WidgetRef ref, Agenda agenda,
    {VoidCallback? onSuccess}) async {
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

  bool _hasSchedule = false; // toggle jadwal opsional
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isSubmitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');

    // Jika agenda existing punya tanggal, aktifkan toggle
    if (widget.existing?.startDate != null) {
      _hasSchedule = true;
      _startDate = widget.existing!.startDate;
      _endDate = widget.existing!.endDate;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = (isStart ? _startDate : _endDate) ??
        DateTime.now().add(Duration(hours: isStart ? 0 : 2));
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
        if (_endDate != null && _endDate!.isBefore(_startDate!)) {
          _endDate = _startDate!.add(const Duration(hours: 1));
        }
        _endDate ??= combined.add(const Duration(hours: 1));
      } else {
        _endDate = combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_hasSchedule) {
      if (_startDate == null || _endDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Isi tanggal mulai dan selesai'),
          backgroundColor: Colors.red,
        ));
        return;
      }
      if (_endDate!.isBefore(_startDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tanggal selesai harus setelah tanggal mulai'),
          backgroundColor: Colors.red,
        ));
        return;
      }
    }

    setState(() => _isSubmitting = true);

    bool ok;
    if (_isEdit) {
      ok = await widget.ref.read(agendaNotifierProvider.notifier).updateAgenda(
            id: widget.existing!.id,
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            startDate: _hasSchedule ? _startDate : null,
            endDate: _hasSchedule ? _endDate : null,
          );
    } else {
      ok = await widget.ref.read(agendaNotifierProvider.notifier).createAgenda(
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            startDate: _hasSchedule ? _startDate : null,
            endDate: _hasSchedule ? _endDate : null,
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

            // ── Toggle Jadwal ───────────────────────────────────────
            SwitchListTile.adaptive(
              value: _hasSchedule,
              onChanged: (val) => setState(() {
                _hasSchedule = val;
                if (!val) {
                  _startDate = null;
                  _endDate = null;
                } else {
                  _startDate ??= DateTime.now();
                  _endDate ??= DateTime.now().add(const Duration(hours: 1));
                }
              }),
              title: const Text('Tambahkan Jadwal',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: Text(
                _hasSchedule
                    ? 'Agenda memiliki tanggal & waktu pelaksanaan'
                    : 'Simpan sebagai rencana tanpa jadwal',
                style: const TextStyle(fontSize: 12),
              ),
              activeColor: const Color(0xFF00897B),
              contentPadding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),

            // ── Date Pickers (muncul saat _hasSchedule = true) ──────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _hasSchedule
                  ? Column(
                      key: const ValueKey('date_fields'),
                      children: [
                        const SizedBox(height: 10),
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
                            child: Text(_startDate != null
                                ? _fmtDt(_startDate!)
                                : 'Pilih tanggal mulai'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () => _pickDateTime(isStart: false),
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Tanggal & Waktu Selesai',
                              prefixIcon:
                                  const Icon(Icons.stop_circle_outlined),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              filled: true,
                            ),
                            child: Text(_endDate != null
                                ? _fmtDt(_endDate!)
                                : 'Pilih tanggal selesai'),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(key: ValueKey('no_date')),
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
