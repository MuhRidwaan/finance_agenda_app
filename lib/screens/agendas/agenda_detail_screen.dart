import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../features/agendas/data/agenda_model.dart';
import '../../features/agendas/providers/agenda_provider.dart';
import '../../main.dart' show kBorderRadius;
import 'agendas_screen.dart';

class AgendaDetailScreen extends ConsumerWidget {
  const AgendaDetailScreen({super.key, required this.agenda});

  final Agenda agenda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(agendaNotifierProvider);
    // Refresh item from state if updated
    final currentAgenda = state.agendas.firstWhere(
      (a) => a.id == agenda.id,
      orElse: () => agenda,
    );

    final now = DateTime.now();
    final start = currentAgenda.startDate;
    final end = currentAgenda.endDate;

    final isOngoing =
        start != null && end != null && start.isBefore(now) && end.isAfter(now);
    final isPast = end != null && end.isBefore(now);
    final isUnscheduled = currentAgenda.isUnscheduled;

    Color statusColor;
    String statusLabel;
    IconData statusIcon;
    if (currentAgenda.isCompleted) {
      statusColor = Colors.green;
      statusLabel = 'Terlaksana';
      statusIcon = Icons.check_circle_outline;
    } else if (currentAgenda.isCancelled) {
      statusColor = Colors.red;
      statusLabel = 'Dibatalkan';
      statusIcon = Icons.cancel_outlined;
    } else if (isUnscheduled) {
      statusColor = Colors.orange;
      statusLabel = 'Rencana';
      statusIcon = Icons.lightbulb_outline;
    } else if (isOngoing) {
      statusColor = const Color(0xFF00897B);
      statusLabel = 'Berlangsung';
      statusIcon = Icons.play_circle_fill_outlined;
    } else if (isPast) {
      statusColor = Colors.grey;
      statusLabel = 'Lewat';
      statusIcon = Icons.history_outlined;
    } else {
      statusColor = Colors.blueAccent;
      statusLabel = 'Akan Datang';
      statusIcon = Icons.event_outlined;
    }

    final duration =
        (start != null && end != null) ? end.difference(start) : null;
    final durationText = duration != null ? _formatDuration(duration) : '-';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Agenda'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Agenda',
            onPressed: () =>
                showAgendaFormSheet(context, ref, existing: currentAgenda),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            tooltip: 'Hapus Agenda',
            onPressed: () => confirmDeleteAgenda(
              context,
              ref,
              currentAgenda,
              onSuccess: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Status Banner ─────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(kBorderRadius),
                border: Border.all(color: statusColor.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, color: Colors.white, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              statusLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Durasi: $durationText',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    currentAgenda.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  if (currentAgenda.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      currentAgenda.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade800,
                            height: 1.4,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Waktu & Jadwal ────────────────────────────────────────────────
            Text(
              'Jadwal & Waktu',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kBorderRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: isUnscheduled
                    ? Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.event_busy_outlined,
                                color: Colors.orange, size: 20),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text(
                              'Agenda ini belum memiliki jadwal.\nTap Edit untuk menambahkan tanggal.',
                              style: TextStyle(
                                  color: Colors.orange,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          _buildTimeTile(
                            context,
                            icon: Icons.calendar_today,
                            iconColor: Colors.blueAccent,
                            title: 'Waktu Mulai',
                            subtitle: start != null ? _fmtDt(start) : '-',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1),
                          ),
                          _buildTimeTile(
                            context,
                            icon: Icons.event_available,
                            iconColor: Colors.teal,
                            title: 'Waktu Selesai',
                            subtitle: end != null ? _fmtDt(end) : '-',
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Anggota Agenda ────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Anggota Agenda (${currentAgenda.members.isEmpty ? 1 : currentAgenda.members.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      showInviteAgendaSheet(context, ref, currentAgenda.id),
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                  label: const Text('Undang'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kBorderRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: currentAgenda.members.isEmpty
                    ? ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(
                            Icons.person,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        title: const Text('Pembuat Agenda (Owner)'),
                        subtitle: const Text('Anda adalah pemilik agenda ini'),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Owner',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: currentAgenda.members.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final member = currentAgenda.members[index];
                          final isOwner = member.role == 'owner';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: isOwner
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : Colors.blue.shade50,
                              child: Icon(
                                Icons.person,
                                color: isOwner
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.blue.shade700,
                              ),
                            ),
                            title: Text(member.userName.isNotEmpty
                                ? member.userName
                                : 'Anggota Agenda'),
                            subtitle: Text(member.userEmail.isNotEmpty
                                ? member.userEmail
                                : member.userId),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isOwner
                                    ? Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.12)
                                    : Colors.blue.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isOwner ? 'Owner' : 'Anggota',
                                style: TextStyle(
                                  color: isOwner
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.blue.shade700,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Action Buttons ───────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        showInviteAgendaSheet(context, ref, currentAgenda.id),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(kBorderRadius),
                      ),
                    ),
                    icon: const Icon(Icons.group_add_outlined),
                    label: const Text('Undang Anggota'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => showAgendaFormSheet(context, ref,
                        existing: currentAgenda),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(kBorderRadius),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit Agenda'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) {
      final hours = d.inHours % 24;
      return hours > 0 ? '${d.inDays} hari $hours jam' : '${d.inDays} hari';
    }
    if (d.inHours > 0) {
      final mins = d.inMinutes % 60;
      return mins > 0 ? '${d.inHours} jam $mins mnt' : '${d.inHours} jam';
    }
    return '${d.inMinutes} menit';
  }

  String _fmtDt(DateTime dt) =>
      '${formatTanggal(dt)} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
