import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk menyimpan & membaca data cache API secara offline di HP.
class LocalCacheService {
  LocalCacheService(this._prefs);

  final SharedPreferences _prefs;

  static const String _prefix = 'app_cache_';

  /// Menyimpan data JSON ke memori lokal HP (SharedPreferences).
  Future<void> saveCache(String key, dynamic data) async {
    try {
      final cacheMap = {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': data,
      };
      await _prefs.setString('$_prefix$key', jsonEncode(cacheMap));
    } catch (_) {}
  }

  /// Membaca data JSON cache dari memori HP.
  dynamic getCache(String key) {
    try {
      final raw = _prefs.getString('$_prefix$key');
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded['data'];
    } catch (_) {
      return null;
    }
  }

  /// Menghapus cache tertentu.
  Future<void> removeCache(String key) async {
    await _prefs.remove('$_prefix$key');
  }

  /// Menghapus seluruh cache saat user Logout.
  Future<void> clearAllCache() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}

/// SharedPreferences instance provider (diinisialisasi saat main startup)
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in ProviderScope');
});

/// LocalCacheService Provider
final localCacheServiceProvider = Provider<LocalCacheService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalCacheService(prefs);
});
