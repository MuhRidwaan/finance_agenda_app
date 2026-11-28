import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/utils/formatters.dart';
import '../../features/wedding/data/wedding_models.dart';
import '../../features/wedding/providers/wedding_provider.dart';
import '../../main.dart' show kBorderRadius;
import 'wedding_members_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────

const _kPink = Color(0xFFE91E63);
const _kDarkPink = Color(0xFFAD1457);

// ─────────────────────────────────────────────────────────────────────────────
// Root Screen
// ─────────────────────────────────────────────────────────────────────────────

class WeddingScreen extends ConsumerStatefulWidget {
  const WeddingScreen({super.key});

  @override
  ConsumerState<WeddingScreen> createState() => _WeddingScreenState();
}

class _WeddingScreenState extends ConsumerState<WeddingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weddingAsync = ref.watch(weddingNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wedding Planner'),
        actions: [
          weddingAsync.maybeWhen(
            data: (overview) => overview != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.people_outline),
                        tooltip: 'Kelola Anggota',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WeddingMembersScreen(
                              weddingId: overview.wedding.id,
                              members: overview.wedding.members,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit Rencana Pernikahan',
                        onPressed: () => _showEditWeddingSheet(
                            context, ref, overview.wedding),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        tooltip: 'Buat Wedding Baru',
                        onPressed: () =>
                            _showCreateNewWeddingSheet(context, ref),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: () =>
                ref.read(weddingNotifierProvider.notifier).refresh(),
          ),
        ],
      ),
      body: weddingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text('Terjadi kesalahan: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    ref.read(weddingNotifierProvider.notifier).refresh(),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
        data: (overview) {
          if (overview == null) return const _EmptyWeddingState();
          return _WeddingActiveDashboard(
            overview: overview,
            tabController: _tabController,
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit Wedding Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

void _showCreateNewWeddingSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _CreateNewWeddingSheet(ref: ref),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Create New Wedding Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _CreateNewWeddingSheet extends StatefulWidget {
  const _CreateNewWeddingSheet({required this.ref});
  final WidgetRef ref;

  @override
  State<_CreateNewWeddingSheet> createState() => _CreateNewWeddingSheetState();
}

class _CreateNewWeddingSheetState extends State<_CreateNewWeddingSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _groomCtrl;
  late final TextEditingController _brideCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _budgetCtrl;
  late DateTime _weddingDate;
  bool _seedTemplate = false; // Changed to false to avoid FK issues
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: 'Pernikahan Impian');
    _groomCtrl = TextEditingController();
    _brideCtrl = TextEditingController();
    _venueCtrl = TextEditingController();
    _budgetCtrl = TextEditingController(text: '50000000');
    _weddingDate = DateTime.now().add(const Duration(days: 120));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _groomCtrl.dispose();
    _brideCtrl.dispose();
    _venueCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weddingDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _weddingDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final budget =
          double.tryParse(_budgetCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
              0.0;
      await widget.ref.read(weddingNotifierProvider.notifier).createWedding(
            title: _titleCtrl.text.trim(),
            brideName: _brideCtrl.text.trim(),
            groomName: _groomCtrl.text.trim(),
            weddingDate: _weddingDate,
            venueName: _venueCtrl.text.trim(),
            totalBudget: budget,
            seedTemplate: _seedTemplate,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Rencana pernikahan berhasil dibuat!'),
          backgroundColor: _kPink,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal membuat rencana: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
              Text('Buat Rencana Pernikahan Baru',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _field(_titleCtrl, 'Nama / Judul Acara', Icons.bookmark_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Wajib diisi' : null),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _field(_groomCtrl, 'Mempelai Pria', Icons.male,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null)),
                const SizedBox(width: 10),
                Expanded(
                    child: _field(_brideCtrl, 'Mempelai Wanita', Icons.female,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null)),
              ]),
              const SizedBox(height: 12),
              // Date picker tile
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_month, color: _kPink, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Tanggal Pernikahan',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                            Text(
                              DateFormat('EEEE, dd MMMM yyyy')
                                  .format(_weddingDate),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ]),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              _field(_venueCtrl, 'Lokasi / Venue', Icons.location_on_outlined),
              const SizedBox(height: 12),
              _field(
                  _budgetCtrl, 'Target Anggaran (Rp)', Icons.payments_outlined,
                  keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _seedTemplate,
                title: const Text('Gunakan Template Otomatis',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: const Text('Buat 10 checklist standar pernikahan'),
                onChanged: (v) => setState(() => _seedTemplate = v ?? true),
                activeColor: _kPink,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _kPink,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Buat Rencana'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {TextInputType? keyboardType, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }
}

void _showEditWeddingSheet(
    BuildContext context, WidgetRef ref, Wedding wedding) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _EditWeddingSheet(ref: ref, wedding: wedding),
  );
}

class _EditWeddingSheet extends StatefulWidget {
  const _EditWeddingSheet({required this.ref, required this.wedding});
  final WidgetRef ref;
  final Wedding wedding;

  @override
  State<_EditWeddingSheet> createState() => _EditWeddingSheetState();
}

class _EditWeddingSheetState extends State<_EditWeddingSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _groomCtrl;
  late final TextEditingController _brideCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _budgetCtrl;
  late DateTime _weddingDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.wedding.title);
    _groomCtrl = TextEditingController(text: widget.wedding.groomName);
    _brideCtrl = TextEditingController(text: widget.wedding.brideName);
    _venueCtrl = TextEditingController(text: widget.wedding.venueName ?? '');
    _budgetCtrl = TextEditingController(
        text: widget.wedding.totalBudget.toStringAsFixed(0));
    _weddingDate = widget.wedding.weddingDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _groomCtrl.dispose();
    _brideCtrl.dispose();
    _venueCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weddingDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) setState(() => _weddingDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final budget =
        double.tryParse(_budgetCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
            widget.wedding.totalBudget;

    try {
      await widget.ref.read(weddingNotifierProvider.notifier).updateWedding({
        'id': widget.wedding.id,
        'title': _titleCtrl.text.trim(),
        'groom_name': _groomCtrl.text.trim(),
        'bride_name': _brideCtrl.text.trim(),
        'wedding_date': _weddingDate.toUtc().toIso8601String(),
        'venue_name': _venueCtrl.text.trim(),
        'total_budget': budget,
        'status': widget.wedding.status,
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Rencana pernikahan berhasil diperbarui!'),
          backgroundColor: _kPink,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
              Text('Edit Rencana Pernikahan',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _field(_titleCtrl, 'Nama / Judul Acara', Icons.bookmark_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Wajib diisi' : null),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _field(_groomCtrl, 'Mempelai Pria', Icons.male,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null)),
                const SizedBox(width: 10),
                Expanded(
                    child: _field(_brideCtrl, 'Mempelai Wanita', Icons.female,
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Wajib diisi' : null)),
              ]),
              const SizedBox(height: 12),
              // Date picker tile
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_month, color: _kPink, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Tanggal Pernikahan',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                            Text(
                              DateFormat('EEEE, dd MMMM yyyy')
                                  .format(_weddingDate),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ]),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              _field(_venueCtrl, 'Lokasi / Venue', Icons.location_on_outlined),
              const SizedBox(height: 12),
              _field(
                  _budgetCtrl, 'Target Anggaran (Rp)', Icons.payments_outlined,
                  keyboardType: TextInputType.number),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _kPink,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Simpan Perubahan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {TextInputType? keyboardType, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty State
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyWeddingState extends ConsumerStatefulWidget {
  const _EmptyWeddingState();

  @override
  ConsumerState<_EmptyWeddingState> createState() => _EmptyWeddingStateState();
}

class _EmptyWeddingStateState extends ConsumerState<_EmptyWeddingState> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController(text: 'Pernikahan Impian');
  final _brideCtrl = TextEditingController();
  final _groomCtrl = TextEditingController();
  final _venueCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController(text: '50000000');
  DateTime _weddingDate = DateTime.now().add(const Duration(days: 120));
  bool _seedTemplate = false; // Changed to false
  bool _isSubmitting = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weddingDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _weddingDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final budget =
          double.tryParse(_budgetCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
              0.0;
      await ref.read(weddingNotifierProvider.notifier).createWedding(
            title: _titleCtrl.text.trim(),
            brideName: _brideCtrl.text.trim(),
            groomName: _groomCtrl.text.trim(),
            weddingDate: _weddingDate,
            venueName: _venueCtrl.text.trim(),
            totalBudget: budget,
            seedTemplate: _seedTemplate,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Gagal membuat rencana: $e'),
            backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(kBorderRadius),
                gradient: const LinearGradient(
                  colors: [_kPink, _kDarkPink],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Column(
                children: [
                  Icon(Icons.favorite, color: Colors.white, size: 48),
                  SizedBox(height: 12),
                  Text(
                    'Rencanakan Pernikahan Impian Anda',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Kelola checklist, anggaran, daftar tamu, dan rundown acara dalam satu tempat.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nama / Judul Acara',
                  prefixIcon: Icon(Icons.bookmark_outline),
                  border: OutlineInputBorder()),
              validator: (v) => v == null || v.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _groomCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Mempelai Pria',
                      prefixIcon: Icon(Icons.male),
                      border: OutlineInputBorder()),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Wajib diisi' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _brideCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Mempelai Wanita',
                      prefixIcon: Icon(Icons.female),
                      border: OutlineInputBorder()),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Wajib diisi' : null,
                ),
              ),
            ]),
            const SizedBox(height: 16),
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4)),
              leading: const Icon(Icons.calendar_month, color: _kPink),
              title: const Text('Tanggal Pernikahan',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              subtitle: Text(
                DateFormat('EEEE, dd MMMM yyyy').format(_weddingDate),
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              trailing: const Icon(Icons.arrow_drop_down),
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _venueCtrl,
              decoration: const InputDecoration(
                  labelText: 'Lokasi / Gedung (Venue)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Target Anggaran Biaya (Rp)',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _seedTemplate,
              title: const Text('Gunakan Template Otomatis',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: const Text(
                  'Buat checklist standar pernikahan secara otomatis',
                  style: TextStyle(fontSize: 12)),
              onChanged: (v) => setState(() => _seedTemplate = v ?? true),
              activeColor: _kPink,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check_circle_outline),
              label:
                  Text(_isSubmitting ? 'Memproses...' : 'Mulai Buat Rencana'),
              style: FilledButton.styleFrom(
                backgroundColor: _kPink,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Active Dashboard
// ─────────────────────────────────────────────────────────────────────────────

class _WeddingActiveDashboard extends StatelessWidget {
  const _WeddingActiveDashboard(
      {required this.overview, required this.tabController});

  final WeddingOverview overview;
  final TabController tabController;

  @override
  Widget build(BuildContext context) {
    final wedding = overview.wedding;
    final stats = overview.stats;

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kBorderRadius),
            gradient: const LinearGradient(
              colors: [_kPink, _kDarkPink],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.timer, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text('${stats.countdownDays} Hari Lagi',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ]),
                ),
                Text(DateFormat('dd MMM yyyy').format(wedding.weddingDate),
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
              const SizedBox(height: 12),
              Text('${wedding.groomName} & ${wedding.brideName}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              if (wedding.venueName != null &&
                  wedding.venueName!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.location_on,
                      color: Colors.white70, size: 14),
                  const SizedBox(width: 4),
                  Text(wedding.venueName!,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
              ],
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _MiniStat(
                    label: 'Tugas Selesai',
                    value: '${stats.completedTasks}/${stats.totalTasks}'),
                _MiniStat(
                    label: 'Budget',
                    value: '${stats.budgetUtilizationPct.toStringAsFixed(0)}%'),
                _MiniStat(
                    label: 'Tamu Hadir',
                    value: '${stats.rsvpAttendingCount} org'),
              ]),
            ],
          ),
        ),
        TabBar(
          controller: tabController,
          isScrollable: true,
          labelColor: _kPink,
          unselectedLabelColor: Colors.grey,
          indicatorColor: _kPink,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_outlined), text: 'Overview'),
            Tab(icon: Icon(Icons.checklist_outlined), text: 'Checklist'),
            Tab(icon: Icon(Icons.payments_outlined), text: 'Anggaran'),
            Tab(icon: Icon(Icons.people_outline), text: 'Tamu'),
            Tab(icon: Icon(Icons.event_note_outlined), text: 'Vendor & Acara'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: tabController,
            children: [
              _OverviewTab(overview: overview),
              _ChecklistTab(
                  checklists: wedding.checklists, weddingId: wedding.id),
              _BudgetTab(
                  budgets: wedding.budgets,
                  stats: stats,
                  weddingId: wedding.id),
              _GuestTab(
                  guests: wedding.guests, stats: stats, weddingId: wedding.id),
              _VendorTimelineTab(
                  vendors: wedding.vendors,
                  timelines: wedding.timelines,
                  weddingId: wedding.id),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      const SizedBox(height: 2),
      Text(value,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. Overview Tab
// ─────────────────────────────────────────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.overview});
  final WeddingOverview overview;

  @override
  Widget build(BuildContext context) {
    final stats = overview.stats;
    return ListView(padding: const EdgeInsets.all(16), children: [
      _SectionCard(
        title: 'Ringkasan Anggaran',
        child: Column(children: [
          _Row2('Target Anggaran:', formatRupiah(stats.totalPlannedBudget)),
          const SizedBox(height: 6),
          _Row2(
              'Realisasi Pengeluaran:', formatRupiah(stats.totalActualExpense),
              valueColor: Colors.red),
          const SizedBox(height: 6),
          _Row2('Sisa Saldo:', formatRupiah(stats.remainingBudget),
              valueColor:
                  stats.remainingBudget >= 0 ? Colors.green : Colors.red),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (stats.budgetUtilizationPct / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                stats.budgetUtilizationPct > 100 ? Colors.red : _kPink,
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      _SectionCard(
        title: 'Status Kehadiran Undangan',
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _BadgeCount(
              label: 'Hadir',
              count: stats.rsvpAttendingCount,
              color: Colors.green),
          _BadgeCount(
              label: 'Menunggu',
              count: stats.rsvpPendingCount,
              color: Colors.orange),
          _BadgeCount(
              label: 'Batal',
              count: stats.rsvpDeclinedCount,
              color: Colors.red),
        ]),
      ),
    ]);
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kBorderRadius)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          child,
        ]),
      ),
    );
  }
}

class _Row2 extends StatelessWidget {
  const _Row2(this.label, this.value, {this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label),
      Text(value,
          style: TextStyle(fontWeight: FontWeight.bold, color: valueColor)),
    ]);
  }
}

class _BadgeCount extends StatelessWidget {
  const _BadgeCount(
      {required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: color.withOpacity(0.12)),
        child: Text('$count',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Checklist Tab
// ─────────────────────────────────────────────────────────────────────────────

class _ChecklistTab extends ConsumerWidget {
  const _ChecklistTab({required this.checklists, required this.weddingId});
  final List<WeddingChecklist> checklists;
  final String weddingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: checklists.isEmpty
          ? const Center(child: Text('Belum ada checklist tugas.'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
              itemCount: checklists.length,
              itemBuilder: (ctx, idx) {
                final item = checklists[idx];
                final isDone = item.status == 'completed';
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Tap area checkbox ─────────────────────
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => ref
                              .read(weddingNotifierProvider.notifier)
                              .toggleChecklistStatus(item),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Icon(
                              isDone
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: isDone ? _kPink : Colors.grey,
                              size: 26,
                            ),
                          ),
                        ),

                        // ── Teks ─────────────────────────────────
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => ref
                                .read(weddingNotifierProvider.notifier)
                                .toggleChecklistStatus(item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: TextStyle(
                                      decoration: isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color:
                                          isDone ? Colors.grey : Colors.black87,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.category} • ${_priorityLabel(item.priority)}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // ── Priority badge ────────────────────────
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color:
                                _priorityColor(item.priority).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _priorityLabel(item.priority),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _priorityColor(item.priority),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),

                        // ── Actions popup ─────────────────────────
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert,
                              color: Colors.grey, size: 20),
                          onSelected: (val) {
                            if (val == 'edit') {
                              _showChecklistDialog(context, ref,
                                  weddingId: weddingId, existing: item);
                            } else if (val == 'delete') {
                              ref
                                  .read(weddingNotifierProvider.notifier)
                                  .deleteChecklist(item.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 8),
                                Text('Edit'),
                              ]),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(children: [
                                Icon(Icons.delete_outline,
                                    size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Hapus',
                                    style: TextStyle(color: Colors.red)),
                              ]),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kPink,
        icon: const Icon(Icons.add, color: Colors.white),
        label:
            const Text('Tambah Tugas', style: TextStyle(color: Colors.white)),
        onPressed: () =>
            _showChecklistDialog(context, ref, weddingId: weddingId),
      ),
    );
  }

  String _priorityLabel(String p) {
    switch (p) {
      case 'high':
        return 'Tinggi';
      case 'low':
        return 'Rendah';
      default:
        return 'Sedang';
    }
  }

  Color _priorityColor(String p) {
    switch (p) {
      case 'high':
        return Colors.red;
      case 'low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  void _showChecklistDialog(BuildContext context, WidgetRef ref,
      {required String weddingId, WeddingChecklist? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final catCtrl =
        TextEditingController(text: existing?.category ?? 'Persiapan');
    String priority = existing?.priority ?? 'medium';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Checklist' : 'Edit Checklist'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Judul Tugas')),
            const SizedBox(height: 8),
            TextField(
                controller: catCtrl,
                decoration: const InputDecoration(labelText: 'Kategori')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: priority,
              decoration: const InputDecoration(labelText: 'Prioritas'),
              items: const [
                DropdownMenuItem(value: 'high', child: Text('Tinggi')),
                DropdownMenuItem(value: 'medium', child: Text('Sedang')),
                DropdownMenuItem(value: 'low', child: Text('Rendah')),
              ],
              onChanged: (v) => setDialogState(() => priority = v ?? 'medium'),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPink),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final notifier = ref.read(weddingNotifierProvider.notifier);
                if (existing == null) {
                  await notifier.addChecklist({
                    'wedding_id': weddingId,
                    'title': titleCtrl.text.trim(),
                    'category': catCtrl.text.trim(),
                    'priority': priority,
                    'status': 'pending',
                  });
                } else {
                  await notifier.updateChecklist(existing.id, {
                    'wedding_id': existing.weddingId,
                    'title': titleCtrl.text.trim(),
                    'category': catCtrl.text.trim(),
                    'priority': priority,
                    'status': existing.status,
                  });
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Budget Tab
// ─────────────────────────────────────────────────────────────────────────────

class _BudgetTab extends ConsumerWidget {
  const _BudgetTab(
      {required this.budgets, required this.stats, required this.weddingId});
  final List<WeddingBudget> budgets;
  final WeddingStats stats;
  final String weddingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: budgets.isEmpty
          ? const Center(child: Text('Belum ada item anggaran.'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
              itemCount: budgets.length,
              itemBuilder: (ctx, idx) {
                final b = budgets[idx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  child: ListTile(
                    title: Text(b.itemName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${b.category} • ${_paymentLabel(b.paymentStatus)}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (val) {
                        if (val == 'edit') {
                          _showBudgetDialog(context, ref,
                              weddingId: weddingId, existing: b);
                        } else if (val == 'delete') {
                          ref
                              .read(weddingNotifierProvider.notifier)
                              .deleteBudget(b.id);
                        }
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
                              Text('Hapus',
                                  style: TextStyle(color: Colors.red)),
                            ])),
                      ],
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(formatRupiah(b.plannedCost),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13)),
                          if (b.actualCost > 0)
                            Text('Realisasi: ${formatRupiah(b.actualCost)}',
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kPink,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Tambah Anggaran',
            style: TextStyle(color: Colors.white)),
        onPressed: () => _showBudgetDialog(context, ref, weddingId: weddingId),
      ),
    );
  }

  String _paymentLabel(String s) {
    switch (s) {
      case 'paid':
        return 'Lunas';
      case 'deposit_paid':
        return 'DP Dibayar';
      default:
        return 'Belum Bayar';
    }
  }

  void _showBudgetDialog(BuildContext context, WidgetRef ref,
      {required String weddingId, WeddingBudget? existing}) {
    final itemCtrl = TextEditingController(text: existing?.itemName ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'Vendor');
    final plannedCtrl = TextEditingController(
        text: existing != null ? existing.plannedCost.toStringAsFixed(0) : '');
    final actualCtrl = TextEditingController(
        text: existing != null && existing.actualCost > 0
            ? existing.actualCost.toStringAsFixed(0)
            : '');
    final depositCtrl = TextEditingController(
        text: existing != null && existing.depositPaid > 0
            ? existing.depositPaid.toStringAsFixed(0)
            : '');
    String paymentStatus = existing?.paymentStatus ?? 'unpaid';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
              existing == null ? 'Tambah Pos Anggaran' : 'Edit Pos Anggaran'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: itemCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Nama Item / Pos Biaya')),
              const SizedBox(height: 8),
              TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Kategori')),
              const SizedBox(height: 8),
              TextField(
                  controller: plannedCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Estimasi Biaya (Rp)')),
              const SizedBox(height: 8),
              TextField(
                  controller: actualCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Biaya Realisasi (Rp)')),
              const SizedBox(height: 8),
              TextField(
                  controller: depositCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Deposit / DP Dibayar (Rp)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: paymentStatus,
                decoration:
                    const InputDecoration(labelText: 'Status Pembayaran'),
                items: const [
                  DropdownMenuItem(value: 'unpaid', child: Text('Belum Bayar')),
                  DropdownMenuItem(
                      value: 'deposit_paid', child: Text('DP Dibayar')),
                  DropdownMenuItem(value: 'paid', child: Text('Lunas')),
                ],
                onChanged: (v) =>
                    setDialogState(() => paymentStatus = v ?? 'unpaid'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPink),
              onPressed: () async {
                if (itemCtrl.text.trim().isEmpty) return;
                double toNum(TextEditingController c) =>
                    double.tryParse(c.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                    0.0;

                final notifier = ref.read(weddingNotifierProvider.notifier);
                final payload = {
                  'wedding_id': weddingId,
                  'item_name': itemCtrl.text.trim(),
                  'category': catCtrl.text.trim(),
                  'planned_cost': toNum(plannedCtrl),
                  'actual_cost': toNum(actualCtrl),
                  'deposit_paid': toNum(depositCtrl),
                  'payment_status': paymentStatus,
                };
                if (existing == null) {
                  await notifier.addBudget(payload);
                } else {
                  await notifier.updateBudget(existing.id, payload);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Guest Tab
// ─────────────────────────────────────────────────────────────────────────────

class _GuestTab extends ConsumerWidget {
  const _GuestTab(
      {required this.guests, required this.stats, required this.weddingId});
  final List<WeddingGuest> guests;
  final WeddingStats stats;
  final String weddingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: guests.isEmpty
          ? const Center(child: Text('Belum ada tamu undangan.'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
              itemCount: guests.length,
              itemBuilder: (ctx, idx) {
                final g = guests[idx];
                final isAttending = g.rsvpStatus == 'attending';
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isAttending
                          ? Colors.green.shade100
                          : Colors.grey.shade200,
                      child: Icon(
                        isAttending ? Icons.check : Icons.person,
                        color: isAttending ? Colors.green : Colors.grey,
                      ),
                    ),
                    title: Text(g.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${_sideLabel(g.side)} • RSVP: ${_rsvpLabel(g.rsvpStatus)} (${g.attendeesCount} pax)'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (val) {
                        if (val == 'edit') {
                          _showGuestDialog(context, ref,
                              weddingId: weddingId, existing: g);
                        } else if (val == 'delete') {
                          ref
                              .read(weddingNotifierProvider.notifier)
                              .deleteGuest(g.id);
                        } else {
                          ref
                              .read(weddingNotifierProvider.notifier)
                              .updateGuestRsvp(g.id, val);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'edit',
                            child: Row(children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ])),
                        PopupMenuDivider(),
                        PopupMenuItem(
                            value: 'attending', child: Text('Tandai Hadir')),
                        PopupMenuItem(
                            value: 'declined', child: Text('Tandai Batal')),
                        PopupMenuItem(
                            value: 'pending', child: Text('Tandai Menunggu')),
                        PopupMenuDivider(),
                        PopupMenuItem(
                            value: 'delete',
                            child: Text('Hapus Tamu',
                                style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kPink,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Tambah Tamu', style: TextStyle(color: Colors.white)),
        onPressed: () => _showGuestDialog(context, ref, weddingId: weddingId),
      ),
    );
  }

  String _sideLabel(String s) {
    switch (s) {
      case 'groom':
        return 'Pihak Pria';
      case 'bride':
        return 'Pihak Wanita';
      default:
        return 'Bersama';
    }
  }

  String _rsvpLabel(String s) {
    switch (s) {
      case 'attending':
        return 'Hadir';
      case 'declined':
        return 'Batal';
      default:
        return 'Menunggu';
    }
  }

  void _showGuestDialog(BuildContext context, WidgetRef ref,
      {required String weddingId, WeddingGuest? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final contactCtrl = TextEditingController(text: existing?.contact ?? '');
    final paxCtrl =
        TextEditingController(text: (existing?.attendeesCount ?? 1).toString());
    String side = existing?.side ?? 'both';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
              existing == null ? 'Tambah Tamu Undangan' : 'Edit Tamu Undangan'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Tamu')),
            const SizedBox(height: 8),
            TextField(
                controller: contactCtrl,
                decoration: const InputDecoration(
                    labelText: 'No. HP / Kontak (opsional)')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: side,
              decoration: const InputDecoration(labelText: 'Pihak Keluarga'),
              items: const [
                DropdownMenuItem(value: 'groom', child: Text('Pihak Pria')),
                DropdownMenuItem(value: 'bride', child: Text('Pihak Wanita')),
                DropdownMenuItem(
                    value: 'both', child: Text('Keluarga / Bersama')),
              ],
              onChanged: (v) => setDialogState(() => side = v ?? 'both'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: paxCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Jumlah Orang (Pax)'),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPink),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final pax = int.tryParse(paxCtrl.text) ?? 1;
                final notifier = ref.read(weddingNotifierProvider.notifier);
                final payload = {
                  'wedding_id': weddingId,
                  'name': nameCtrl.text.trim(),
                  if (contactCtrl.text.isNotEmpty)
                    'contact': contactCtrl.text.trim(),
                  'side': side,
                  'rsvp_status': existing?.rsvpStatus ?? 'pending',
                  'attendees_count': pax,
                };
                if (existing == null) {
                  await notifier.addGuest(payload);
                } else {
                  await notifier.updateGuest(existing.id, payload);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. Vendor & Timeline Tab
// ─────────────────────────────────────────────────────────────────────────────

class _VendorTimelineTab extends ConsumerWidget {
  const _VendorTimelineTab({
    required this.vendors,
    required this.timelines,
    required this.weddingId,
  });

  final List<WeddingVendor> vendors;
  final List<WeddingTimelineEvent> timelines;
  final String weddingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Vendors ────────────────────────────────────────────────
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Daftar Vendor (${vendors.length})',
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Vendor'),
            onPressed: () =>
                _showVendorDialog(context, ref, weddingId: weddingId),
          ),
        ]),
        if (vendors.isEmpty)
          const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Belum ada vendor terdaftar.',
                  style: TextStyle(color: Colors.grey)))
        else
          ...vendors.map((v) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: const Icon(Icons.storefront, color: _kPink),
                  title: Text(v.name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle:
                      Text('${v.category} • ${_bookingLabel(v.bookingStatus)}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showVendorDialog(context, ref,
                            weddingId: weddingId, existing: v);
                      } else if (val == 'delete') {
                        ref
                            .read(weddingNotifierProvider.notifier)
                            .deleteVendor(v.id);
                      }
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
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(formatRupiah(v.quotedPrice),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13)),
                        if (v.depositAmount > 0)
                          Text('DP: ${formatRupiah(v.depositAmount)}',
                              style: const TextStyle(
                                  color: Colors.orange, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              )),

        const SizedBox(height: 24),

        // ── Timelines ──────────────────────────────────────────────
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Rundown & Timeline',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          TextButton.icon(
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Acara'),
            onPressed: () =>
                _showTimelineDialog(context, ref, weddingId: weddingId),
          ),
        ]),
        if (timelines.isEmpty)
          const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Belum ada jadwal acara.',
                  style: TextStyle(color: Colors.grey)))
        else
          ...timelines.map((t) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading:
                      const Icon(Icons.access_time, color: Colors.blueAccent),
                  title: Text(t.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${DateFormat("dd MMM yyyy").format(t.eventDate)}${t.startTime != null ? " • ${t.startTime}" : ""}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showTimelineDialog(context, ref,
                            weddingId: weddingId, existing: t);
                      } else if (val == 'delete') {
                        ref
                            .read(weddingNotifierProvider.notifier)
                            .deleteTimeline(t.id);
                      }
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
                    child: Text(t.category,
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey)),
                  ),
                ),
              )),
      ],
    );
  }

  String _bookingLabel(String s) {
    switch (s) {
      case 'booked':
        return 'Sudah Booking';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      case 'quoted':
        return 'Ada Penawaran';
      default:
        return 'Diskusi';
    }
  }

  void _showVendorDialog(BuildContext context, WidgetRef ref,
      {required String weddingId, WeddingVendor? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl =
        TextEditingController(text: existing?.category ?? 'Fotografi');
    final contactCtrl =
        TextEditingController(text: existing?.contactPerson ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.quotedPrice.toStringAsFixed(0) : '');
    final depositCtrl = TextEditingController(
        text: existing != null && existing.depositAmount > 0
            ? existing.depositAmount.toStringAsFixed(0)
            : '');
    String status = existing?.bookingStatus ?? 'in_discussion';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Vendor' : 'Edit Vendor'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Vendor')),
              const SizedBox(height: 8),
              TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Kategori (Dekor, MUA, dll)')),
              const SizedBox(height: 8),
              TextField(
                  controller: contactCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Nama Kontak (opsional)')),
              const SizedBox(height: 8),
              TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(labelText: 'No. HP (opsional)')),
              const SizedBox(height: 8),
              TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Harga Penawaran (Rp)')),
              const SizedBox(height: 8),
              TextField(
                  controller: depositCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Deposit / DP (Rp)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: 'Status Booking'),
                items: const [
                  DropdownMenuItem(
                      value: 'in_discussion', child: Text('Sedang Diskusi')),
                  DropdownMenuItem(
                      value: 'quoted', child: Text('Ada Penawaran')),
                  DropdownMenuItem(
                      value: 'booked', child: Text('Sudah Booking')),
                  DropdownMenuItem(value: 'completed', child: Text('Selesai')),
                  DropdownMenuItem(
                      value: 'cancelled', child: Text('Dibatalkan')),
                ],
                onChanged: (v) =>
                    setDialogState(() => status = v ?? 'in_discussion'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPink),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                double toNum(TextEditingController c) =>
                    double.tryParse(c.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                    0.0;

                final notifier = ref.read(weddingNotifierProvider.notifier);
                final payload = {
                  'wedding_id': weddingId,
                  'name': nameCtrl.text.trim(),
                  'category': catCtrl.text.trim(),
                  if (contactCtrl.text.isNotEmpty)
                    'contact_person': contactCtrl.text.trim(),
                  if (phoneCtrl.text.isNotEmpty) 'phone': phoneCtrl.text.trim(),
                  'quoted_price': toNum(priceCtrl),
                  'deposit_amount': toNum(depositCtrl),
                  'booking_status': status,
                };
                if (existing == null) {
                  await notifier.addVendor(payload);
                } else {
                  await notifier.updateVendor(existing.id, payload);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTimelineDialog(BuildContext context, WidgetRef ref,
      {required String weddingId, WeddingTimelineEvent? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final locationCtrl = TextEditingController(text: existing?.location ?? '');
    final startTimeCtrl =
        TextEditingController(text: existing?.startTime ?? '');
    final endTimeCtrl = TextEditingController(text: existing?.endTime ?? '');
    String category = existing?.category ?? 'ceremony';
    DateTime eventDate = existing?.eventDate ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
              existing == null ? 'Tambah Jadwal Acara' : 'Edit Jadwal Acara'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: titleCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nama Kegiatan / Sesi')),
              const SizedBox(height: 8),
              // Date picker tile
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: eventDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                  );
                  if (picked != null) {
                    setDialogState(() => eventDate = picked);
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(4)),
                  child: Row(children: [
                    const Icon(Icons.calendar_today, size: 18, color: _kPink),
                    const SizedBox(width: 8),
                    Text(DateFormat('dd MMMM yyyy').format(eventDate),
                        style: const TextStyle(fontSize: 14)),
                    const Spacer(),
                    const Icon(Icons.arrow_drop_down),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: startTimeCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Waktu Mulai (09:00)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: endTimeCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Waktu Selesai (10:00)'),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              TextField(
                  controller: locationCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Lokasi (opsional)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Jenis Acara'),
                items: const [
                  DropdownMenuItem(
                      value: 'ceremony', child: Text('Akad / Ijab Qabul')),
                  DropdownMenuItem(value: 'reception', child: Text('Resepsi')),
                  DropdownMenuItem(value: 'meeting', child: Text('Meeting')),
                  DropdownMenuItem(value: 'fitting', child: Text('Fitting')),
                  DropdownMenuItem(value: 'payment', child: Text('Pembayaran')),
                  DropdownMenuItem(
                      value: 'rehearsal', child: Text('Gladi Resik')),
                  DropdownMenuItem(
                      value: 'appointment', child: Text('Janji Temu')),
                  DropdownMenuItem(value: 'task', child: Text('Tugas')),
                ],
                onChanged: (v) =>
                    setDialogState(() => category = v ?? 'ceremony'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPink),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final notifier = ref.read(weddingNotifierProvider.notifier);
                final payload = {
                  'wedding_id': weddingId,
                  'title': titleCtrl.text.trim(),
                  'category': category,
                  'event_date': eventDate.toIso8601String(),
                  if (startTimeCtrl.text.isNotEmpty)
                    'start_time': startTimeCtrl.text.trim(),
                  if (endTimeCtrl.text.isNotEmpty)
                    'end_time': endTimeCtrl.text.trim(),
                  if (locationCtrl.text.isNotEmpty)
                    'location': locationCtrl.text.trim(),
                  'status': existing?.status ?? 'upcoming',
                };
                if (existing == null) {
                  await notifier.addTimeline(payload);
                } else {
                  await notifier.updateTimeline(existing.id, payload);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
