import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import 'category_model.dart';

class CategoryRepository {
  const CategoryRepository({required this.dio});

  final Dio dio;

  /// GET /api/categories — ambil semua kategori milik user + sistem.
  Future<List<Category>> fetchCategories() async {
    final response = await dio.get('/api/categories');
    final data = (response.data['data'] as List<dynamic>);
    return data
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(dio: ref.watch(dioProvider));
});

/// FutureProvider — otomatis fetch kategori saat pertama kali diakses.
final categoriesProvider = FutureProvider<List<Category>>((ref) {
  return ref.watch(categoryRepositoryProvider).fetchCategories();
});
