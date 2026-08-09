/// Merepresentasikan satu agenda dari API.
class Agenda {
  const Agenda({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    this.ownerId,
  });

  final String id;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final String? ownerId;

  factory Agenda.fromJson(Map<String, dynamic> json) {
    return Agenda(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      startDate: DateTime.parse(json['start_date'] as String).toLocal(),
      endDate: DateTime.parse(json['end_date'] as String).toLocal(),
      ownerId: json['user_id'] as String?,
    );
  }
}
