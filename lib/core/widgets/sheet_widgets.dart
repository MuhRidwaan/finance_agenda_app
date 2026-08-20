import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';

// ---------------------------------------------------------------------------
// Provider Kontak Riwayat
// ---------------------------------------------------------------------------

class ContactItem {
  const ContactItem({required this.id, required this.name, required this.email});
  final String id;
  final String name;
  final String email;

  factory ContactItem.fromJson(Map<String, dynamic> json) {
    return ContactItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Pengguna',
      email: json['email'] as String? ?? '',
    );
  }
}

final recentContactsProvider = FutureProvider<List<ContactItem>>((ref) async {
  try {
    final dio = ref.watch(dioProvider);
    final response = await dio.get('/api/contacts');
    final data = response.data['data'];
    if (data == null) return [];
    return (data as List<dynamic>)
        .map((e) => ContactItem.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

// ---------------------------------------------------------------------------
// Shared bottom-sheet widgets used by Savings and Agendas screens.
// ---------------------------------------------------------------------------

/// Wrapper standar untuk semua BottomSheet — handle bar + padding + judul.
class SheetWrapper extends StatelessWidget {
  const SheetWrapper({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.grey),
            ),
          ],
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

/// Input field standar dengan border radius 14.
TextFormField sheetField({
  required TextEditingController controller,
  required String label,
  required IconData icon,
  TextInputType keyboardType = TextInputType.text,
  int maxLines = 1,
  String? Function(String?)? validator,
}) {
  return TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      filled: true,
    ),
    validator: validator,
  );
}

/// Tombol submit standar dengan loading indicator.
class SheetSubmitButton extends StatelessWidget {
  const SheetSubmitButton({
    super.key,
    required this.isSubmitting,
    required this.label,
    required this.onPressed,
  });

  final bool isSubmitting;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isSubmitting ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: isSubmitting
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: Colors.white),
            )
          : Text(label, style: const TextStyle(fontSize: 16)),
    );
  }
}

/// Sheet untuk mengundang anggota via email — dengan dukungan Kontak Riwayat.
class InviteMemberSheet extends ConsumerStatefulWidget {
  const InviteMemberSheet({super.key, required this.onInvite});

  final Future<bool> Function(String email) onInvite;

  @override
  ConsumerState<InviteMemberSheet> createState() => _InviteMemberSheetState();
}

class _InviteMemberSheetState extends ConsumerState<InviteMemberSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final ok = await widget.onInvite(_emailCtrl.text.trim());
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Anggota berhasil diundang!'),
        backgroundColor: Color(0xFF00897B),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal mengundang. Pastikan email terdaftar.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactsAsync = ref.watch(recentContactsProvider);

    return SheetWrapper(
      title: 'Undang Anggota',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sheetField(
              controller: _emailCtrl,
              label: 'Email Anggota',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Email tidak boleh kosong';
                }
                final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                if (!emailRegex.hasMatch(v.trim())) {
                  return 'Format email tidak valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // ── Recent Contacts Selection ─────────────────────────────
            contactsAsync.when(
              data: (contacts) {
                if (contacts.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pilih dari kontak pernah diundang:',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: contacts.map((c) {
                        return ActionChip(
                          avatar: CircleAvatar(
                            backgroundColor: Colors.teal.shade100,
                            child: Text(
                              c.name.isNotEmpty ? c.name[0].toUpperCase() : 'U',
                              style: const TextStyle(fontSize: 10, color: Colors.teal),
                            ),
                          ),
                          label: Text('${c.name} (${c.email})'),
                          onPressed: () {
                            setState(() {
                              _emailCtrl.text = c.email;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            Text(
              'Masukkan email akun yang sudah terdaftar di aplikasi ini.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            SheetSubmitButton(
              isSubmitting: _isSubmitting,
              label: 'Undang',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
