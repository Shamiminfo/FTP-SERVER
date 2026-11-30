import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  static DatabaseHelper get instance => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'ftp_server.db');
    print('🗄️ Initializing SQLite database at: $path');
    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    print('🏗️ Creating database tables...');

    // Create roles table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS roles(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        description TEXT NOT NULL,
        permissions TEXT NOT NULL,
        color TEXT NOT NULL,
        priority INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT
      )
    ''');
    print('✅ Roles table created');

    // Create users table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users(
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL UNIQUE,
        email TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        password_salt TEXT,
        role_id TEXT,
        permissions TEXT NOT NULL,
        root_path TEXT,
        max_connections INTEGER NOT NULL DEFAULT 5,
        max_file_size INTEGER NOT NULL DEFAULT 100,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        last_login TEXT,
        FOREIGN KEY (role_id) REFERENCES roles (id)
      )
    ''');
    print('✅ Users table created');

    // Create activity_logs table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_logs(
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL,
        action TEXT NOT NULL,
        file_path TEXT,
        protocol TEXT NOT NULL,
        result TEXT NOT NULL,
        client_ip TEXT,
        timestamp TEXT NOT NULL
      )
    ''');
    print('✅ Activity logs table created');

    // Create app_settings table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    print('✅ App settings table created');

    // Create indexes for fast querying
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_roles_name ON roles(name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_roles_is_active ON roles(is_active)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_username ON users(username)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_role_id ON users(role_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_activity_logs_timestamp ON activity_logs(timestamp DESC)',
    );
    print('✅ Database indexes created');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    print('🔄 Upgrading database from version $oldVersion to $newVersion...');

    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_settings(
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
    }

    if (oldVersion < 3) {
      // Ensure activity_logs table exists
      await db.execute('''
        CREATE TABLE IF NOT EXISTS activity_logs(
          id TEXT PRIMARY KEY,
          username TEXT NOT NULL,
          action TEXT NOT NULL,
          file_path TEXT,
          protocol TEXT NOT NULL,
          result TEXT NOT NULL,
          client_ip TEXT,
          timestamp TEXT NOT NULL
        )
      ''');

      // Check and add missing columns to users if needed
      final userCols = await db.rawQuery('PRAGMA table_info(users)');
      final existingColNames = userCols.map((c) => c['name'] as String).toSet();

      if (!existingColNames.contains('password_salt')) {
        await db.execute('ALTER TABLE users ADD COLUMN password_salt TEXT');
      }
      if (!existingColNames.contains('permissions')) {
        await db.execute(
          "ALTER TABLE users ADD COLUMN permissions TEXT NOT NULL DEFAULT '[]'",
        );
      }
      if (!existingColNames.contains('root_path')) {
        await db.execute('ALTER TABLE users ADD COLUMN root_path TEXT');
      }
      if (!existingColNames.contains('max_connections')) {
        await db.execute(
          'ALTER TABLE users ADD COLUMN max_connections INTEGER NOT NULL DEFAULT 5',
        );
      }
      if (!existingColNames.contains('max_file_size')) {
        await db.execute(
          'ALTER TABLE users ADD COLUMN max_file_size INTEGER NOT NULL DEFAULT 100',
        );
      }
      if (!existingColNames.contains('last_login')) {
        await db.execute('ALTER TABLE users ADD COLUMN last_login TEXT');
      }
    }

    print('✅ Database upgrade completed');
  }

  // --- Role Operations ---

  Future<int> insertRole(Map<String, dynamic> role) async {
    final db = await database;
    return await db.insert(
      'roles',
      role,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAllRoles() async {
    final db = await database;
    return await db.query('roles', orderBy: 'priority DESC, created_at DESC');
  }

  Future<List<Map<String, dynamic>>> getActiveRoles() async {
    final db = await database;
    return await db.query(
      'roles',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'priority DESC, created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getRoleById(String id) async {
    final db = await database;
    final result = await db.query('roles', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<Map<String, dynamic>?> getRoleByName(String name) async {
    final db = await database;
    final result = await db.query(
      'roles',
      where: 'LOWER(name) = ?',
      whereArgs: [name.toLowerCase()],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateRole(Map<String, dynamic> role) async {
    final db = await database;
    return await db.update(
      'roles',
      role,
      where: 'id = ?',
      whereArgs: [role['id']],
    );
  }

  Future<int> deleteRole(String id) async {
    final db = await database;
    return await db.delete('roles', where: 'id = ?', whereArgs: [id]);
  }

  // --- User Operations ---

  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await database;
    return await db.insert(
      'users',
      user,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await database;
    return await db.query('users', orderBy: 'created_at DESC');
  }

  Future<List<Map<String, dynamic>>> getActiveUsers() async {
    final db = await database;
    return await db.query(
      'users',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getUserById(String id) async {
    final db = await database;
    final result = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<Map<String, dynamic>?> getUserByUsername(String username) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateUser(Map<String, dynamic> user) async {
    final db = await database;
    return await db.update(
      'users',
      user,
      where: 'id = ?',
      whereArgs: [user['id']],
    );
  }

  Future<int> deleteUser(String id) async {
    final db = await database;
    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  /// Check if role is assigned to any active user
  Future<bool> isRoleInUse(String roleId) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'role_id = ? AND is_active = 1',
      whereArgs: [roleId],
    );
    return result.isNotEmpty;
  }

  /// Count users using this role
  Future<int> getRoleUsageCount(String roleId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM users WHERE role_id = ? AND is_active = 1',
      [roleId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Get list of users with a specific role
  Future<List<Map<String, dynamic>>> getUsersByRoleId(String roleId) async {
    final db = await database;
    return await db.query('users', where: 'role_id = ?', whereArgs: [roleId]);
  }

  // --- Activity Log Operations ---

  Future<int> insertActivityLog(Map<String, dynamic> log) async {
    final db = await database;
    return await db.insert('activity_logs', log);
  }

  Future<List<Map<String, dynamic>>> getActivityLogs({
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await database;
    return await db.query(
      'activity_logs',
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );
  }

  Future<List<Map<String, dynamic>>> getFilteredActivityLogs({
    String? protocol,
    String? action,
    String? result,
    String? username,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 200,
    int offset = 0,
  }) async {
    final db = await database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (protocol != null && protocol.isNotEmpty && protocol != 'ALL') {
      whereClauses.add('protocol = ?');
      whereArgs.add(protocol);
    }
    if (action != null && action.isNotEmpty && action != 'ALL') {
      whereClauses.add('action = ?');
      whereArgs.add(action);
    }
    if (result != null && result.isNotEmpty && result != 'ALL') {
      whereClauses.add('result = ?');
      whereArgs.add(result);
    }
    if (username != null && username.isNotEmpty) {
      whereClauses.add('username LIKE ?');
      whereArgs.add('%$username%');
    }
    if (startDate != null) {
      whereClauses.add('timestamp >= ?');
      whereArgs.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      whereClauses.add('timestamp <= ?');
      whereArgs.add(endDate.toIso8601String());
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    return await db.query(
      'activity_logs',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );
  }

  Future<int> pruneOldActivityLogs(int daysRetention) async {
    final db = await database;
    final cutoffDate = DateTime.now()
        .subtract(Duration(days: daysRetention))
        .toIso8601String();
    return await db.delete(
      'activity_logs',
      where: 'timestamp < ?',
      whereArgs: [cutoffDate],
    );
  }

  Future<int> clearActivityLogs() async {
    final db = await database;
    return await db.delete('activity_logs');
  }

  Future<int> getActivityLogsCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM activity_logs',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // --- App Settings Operations ---

  Future<String?> getSetting(String key) async {
    final db = await database;
    final result = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (result.isNotEmpty) {
      return result.first['value'] as String?;
    }
    return null;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
