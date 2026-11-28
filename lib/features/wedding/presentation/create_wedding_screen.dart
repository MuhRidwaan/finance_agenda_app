import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/wedding_provider.dart';

class CreateWeddingScreen extends ConsumerStatefulWidget {
  const CreateWeddingScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<CreateWeddingScreen> createState() =>
      _CreateWeddingScreenState();
}

class _CreateWeddingScreenState extends ConsumerState<CreateWeddingScreen> {
  late TextEditingController titleController;
  late TextEditingController brideNameController;
  late TextEditingController groomNameController;
  late TextEditingController venueNameController;
  late TextEditingController totalBudgetController;
  late TextEditingController notesController;
  late DateTime selectedDate;
  bool seedTemplate = false; // Changed to false

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController();
    brideNameController = TextEditingController();
    groomNameController = TextEditingController();
    venueNameController = TextEditingController();
    totalBudgetController = TextEditingController();
    notesController = TextEditingController();
    selectedDate = DateTime.now().add(const Duration(days: 90));
  }

  @override
  void dispose() {
    titleController.dispose();
    brideNameController.dispose();
    groomNameController.dispose();
    venueNameController.dispose();
    totalBudgetController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 1095)), // 3 years
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> _createWedding() async {
    if (titleController.text.isEmpty ||
        brideNameController.text.isEmpty ||
        groomNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap isi semua field yang diperlukan')),
      );
      return;
    }

    try {
      await ref.read(weddingNotifierProvider.notifier).createWedding(
            title: titleController.text,
            brideName: brideNameController.text,
            groomName: groomNameController.text,
            weddingDate: selectedDate,
            venueName: venueNameController.text.isEmpty
                ? null
                : venueNameController.text,
            totalBudget: double.tryParse(totalBudgetController.text) ?? 0.0,
            notes: notesController.text.isEmpty ? null : notesController.text,
            seedTemplate: seedTemplate,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wedding berhasil dibuat!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref
        .watch(weddingNotifierProvider)
        .maybeWhen(loading: () => true, orElse: () => false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Wedding Planner'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            const Text('Nama Project',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                hintText: 'Misal: Pernikahan Aku & Kamu',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Bride Name
            const Text('Nama Pengantin Perempuan',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: brideNameController,
              decoration: InputDecoration(
                hintText: 'Nama pengantin perempuan',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Groom Name
            const Text('Nama Pengantin Laki-laki',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: groomNameController,
              decoration: InputDecoration(
                hintText: 'Nama pengantin laki-laki',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Wedding Date
            const Text('Tanggal Pernikahan',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _selectDate(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const Icon(Icons.calendar_today),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Venue Name
            const Text('Nama Venue (Opsional)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: venueNameController,
              decoration: InputDecoration(
                hintText: 'Misal: Grand Ballroom Hotel',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Total Budget
            const Text('Total Budget (Opsional)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: totalBudgetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Misal: 500000000',
                prefixText: 'Rp ',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            const Text('Catatan (Opsional)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Catatan tambahan tentang pernikahan',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 16),

            // Seed Template Checkbox
            CheckboxListTile(
              value: seedTemplate,
              onChanged: (value) {
                setState(() {
                  seedTemplate = value ?? true;
                });
              },
              title: const Text('Buat template checklist default'),
              subtitle: const Text('10 checklist tugas akan dibuat otomatis'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 24),

            // Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : _createWedding,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blue,
                  disabledBackgroundColor: Colors.grey,
                ),
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Buat Wedding Planner',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
