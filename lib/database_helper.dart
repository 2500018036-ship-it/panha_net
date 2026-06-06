import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('panhanet_v2.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL,
        password TEXT NOT NULL,
        jabatan TEXT,
        shift TEXT,
        display_name TEXT,
        tanggal_lahir TEXT,
        alamat TEXT,
        photo_path TEXT
      )
    ''');

    await db.insert('users', {
      'username': 'admin',
      'password': 'admin123',
      'jabatan': 'IT Web Developer',
      'shift': 'Pagi',
      'display_name': 'admin',
      'tanggal_lahir': '',
      'alamat': '',
      'photo_path': '',
    });
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE users ADD COLUMN display_name TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE users ADD COLUMN tanggal_lahir TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE users ADD COLUMN alamat TEXT');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE users ADD COLUMN photo_path TEXT');
      } catch (_) {}
    }
  }

  Future<bool> updatePassword(
    String username,
    String oldPassword,
    String newPassword,
  ) async {
    final db = await instance.database;

    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, oldPassword],
    );

    if (result.isNotEmpty) {
      await db.update(
        'users',
        {'password': newPassword},
        where: 'username = ?',
        whereArgs: [username],
      );
      return true;
    }
    return false;
  }

  Future<Map<String, dynamic>?> login(String user, String pass) async {
    final db = await instance.database;
    final results = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [user, pass],
    );

    if (results.isNotEmpty) {
      return results.first;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getProfile(String username) async {
    final db = await instance.database;
    final results = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<bool> updateDisplayName(String username, String displayName) async {
    if (displayName.trim().isEmpty) return false;
    final db = await instance.database;
    final count = await db.update(
      'users',
      {'display_name': displayName.trim()},
      where: 'username = ?',
      whereArgs: [username],
    );
    return count > 0;
  }

  Future<bool> updateBiodata(
    String username, {
    required String tanggalLahir,
    required String alamat,
  }) async {
    final db = await instance.database;
    final count = await db.update(
      'users',
      {'tanggal_lahir': tanggalLahir.trim(), 'alamat': alamat.trim()},
      where: 'username = ?',
      whereArgs: [username],
    );
    return count > 0;
  }

  Future<bool> updatePhotoPath(String username, String path) async {
    final db = await instance.database;
    final count = await db.update(
      'users',
      {'photo_path': path},
      where: 'username = ?',
      whereArgs: [username],
    );
    return count > 0;
  }
}
