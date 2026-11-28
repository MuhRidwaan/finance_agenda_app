import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._internal();
  static final AppDatabase instance = AppDatabase._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'finagenda_offline.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Tabel Transaksi Lokal
    await db.execute('''
      CREATE TABLE local_transactions (
        id TEXT PRIMARY KEY,
        category_id TEXT,
        category_name TEXT,
        category_type TEXT,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        updated_at TEXT NOT NULL
      )
    ''');

    // 2. Tabel Agenda Lokal
    await db.execute('''
      CREATE TABLE local_agendas (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        date TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        updated_at TEXT NOT NULL
      )
    ''');

    // 3. Tabel Kategori Cache
    await db.execute('''
      CREATE TABLE local_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon TEXT
      )
    ''');

    // 4. Tabel Pending Sync Queue (Antrean perubahan offline)
    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL, -- 'transaction' | 'agenda'
        action TEXT NOT NULL,      -- 'CREATE' | 'UPDATE' | 'DELETE'
        payload TEXT NOT NULL,     -- JSON string data
        created_at TEXT NOT NULL
      )
    ''');

    // 5. Tabel Pengaturan / Flag Aplikasi (is_offline_mode, last_synced_at)
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // Set default value for offline_mode flag
    await db.insert('app_settings', {'key': 'is_offline_mode', 'value': 'false'});
    await db.insert('app_settings', {'key': 'last_synced_at', 'value': ''});
  }

  Future<int> getPendingQueueCount() async {
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) as count FROM sync_queue');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  // Helper getters & setters for App Settings
  Future<bool> isOfflineMode() async {
    final db = await database;
    final res = await db.query('app_settings', where: 'key = ?', whereArgs: ['is_offline_mode']);
    if (res.isNotEmpty) {
      return res.first['value'] == 'true';
    }
    return false;
  }

  Future<void> setOfflineMode(bool enabled) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': 'is_offline_mode', 'value': enabled.toString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String> getLastSyncedAt() async {
    final db = await database;
    final res = await db.query('app_settings', where: 'key = ?', whereArgs: ['last_synced_at']);
    if (res.isNotEmpty) {
      return res.first['value'] as String;
    }
    return '';
  }

  Future<void> setLastSyncedAt(String timestamp) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': 'last_synced_at', 'value': timestamp},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearAllLocalData() async {
    final db = await database;
    await db.delete('local_transactions');
    await db.delete('local_agendas');
    await db.delete('local_categories');
    await db.delete('sync_queue');
  }
}
