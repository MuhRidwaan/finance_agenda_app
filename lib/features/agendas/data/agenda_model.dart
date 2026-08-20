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
      userEmail: userMap?['email'] as String? ?? (json['created_by'] as String? ?? ''),
      role: json['role'] as String? ?? 'member',
    );
  }
}

/// Merepresentasikan satu agenda dari API.
class Agenda {
  const Agenda({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    this.status = 'pending',
    this.ownerId,
    this.members = const [],
  });

  final String id;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final String status;
  final String? ownerId;
  final List<AgendaMember> members;

  bool get isCompleted => status == 'completed';

  factory Agenda.fromJson(Map<String, dynamic> json) {
    var rawMembers = json['members'] as List<dynamic>? ?? [];
    List<AgendaMember> membersList =
        rawMembers.map((e) => AgendaMember.fromJson(e as Map<String, dynamic>)).toList();

    return Agenda(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      startDate: DateTime.parse(json['start_date'] as String).toLocal(),
      endDate: DateTime.parse(json['end_date'] as String).toLocal(),
      status: json['status'] as String? ?? 'pending',
      ownerId: json['user_id'] as String?,
      members: membersList,
    );
  }
}
