/// Merepresentasikan satu kategori transaksi dari API.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
  });

  final String id;
  final String name;
  final String type; // "income" atau "expense"
  final String icon; // nama icon dari API (string)

  factory Category.fromJson(Map<String, dynamic> json) {
    final rawName = json['name'] as String? ?? '';
    return Category(
      id: json['id'] as String? ?? '',
      name: rawName.isNotEmpty ? rawName : 'Lainnya',
      type: json['type'] as String? ?? 'expense',
      icon: json['icon'] as String? ?? 'tag',
    );
  }

  bool get isIncome => type == 'income';
}
