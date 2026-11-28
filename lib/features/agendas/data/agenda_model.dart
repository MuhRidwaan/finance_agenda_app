class AgendaMember {
  const AgendaMember({
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.role,
  });

  final String userId;
  final String userName;
  final String userEmail;
  final String role;

  factory AgendaMember.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>?;
    return AgendaMember(
      userId: json['user_id'] as String? ?? '',
      userName: userMap?['name'] as String? ?? 'Pengguna',
      userEmail:
          userMap?['email'] as String? ?? (json['created_by'] as String? ?? ''),
      role: json['role'] as String? ?? 'member',
    );
  }
}

/// Merepresentasikan satu agenda dari API.
/// [startDate] dan [endDate] bersifat nullable — agenda "baru rencana"
/// boleh belum memiliki jadwal pasti.
class Agenda {
  const Agenda({
    required this.id,
    required this.title,
    required this.description,
    this.startDate,
    this.endDate,
    this.status = 'pending',
    this.ownerId,
    this.members = const [],
  });

  final String id;
  final String title;
  final String description;
  final DateTime? startDate; // nullable — rencana tanpa jadwal
  final DateTime? endDate; // nullable — rencana tanpa jadwal
  final String status;
  final String? ownerId;
  final List<AgendaMember> members;

  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  /// True jika agenda ini masih berstatus rencana (belum dijadwalkan)
  bool get isUnscheduled => startDate == null && endDate == null;

  factory Agenda.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? [];
    final membersList = rawMembers
        .map((e) => AgendaMember.fromJson(e as Map<String, dynamic>))
        .toList();

    final rawStart = json['start_date'] as String?;
    final rawEnd = json['end_date'] as String?;

    return Agenda(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      startDate: (rawStart != null && rawStart.isNotEmpty)
          ? DateTime.parse(rawStart).toLocal()
          : null,
      endDate: (rawEnd != null && rawEnd.isNotEmpty)
          ? DateTime.parse(rawEnd).toLocal()
          : null,
      status: json['status'] as String? ?? 'pending',
      ownerId: json['user_id'] as String?,
      members: membersList,
    );
  }
}
