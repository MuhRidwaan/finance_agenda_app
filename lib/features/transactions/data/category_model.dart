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
    return Category(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      icon: json['icon'] as String? ?? 'tag',
    );
  }

  bool get isIncome => type == 'income';
}
