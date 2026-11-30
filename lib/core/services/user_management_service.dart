import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../database/database_helper.dart';
import 'security_service.dart';
import 'password_security_service.dart';
import 'session_manager_service.dart';
import '../../features/user_management/services/custom_role_service_sqlite.dart';

class UserManagementService {
  static const String _usersKey = 'ftp_users';
  static const String _currentUserKey = 'current_user';

  static final UserManagementService _instance =
      UserManagementService._internal();
  factory UserManagementService() => _instance;
  UserManagementService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();
  final CustomRoleServiceSQLite _roleService = CustomRoleServiceSQLite();
  final PasswordSecurityService _cryptoService = PasswordSecurityService();

  List<UserModel> _users = [];
  UserModel? _currentUser;
  bool _isInitialized = false;

  List<UserModel> get users => List.unmodifiable(_users);
  UserModel? get currentUser => _currentUser;
  bool get needsInitialAdminSetup => _users.isEmpty;

  /// Initialize user management service with SQLite
  Future<void> initialize() async {
    if (_isInitialized) return;

    await _roleService.initialize();
    await _loadUsersFromDatabase();

    // Check for one-time migration from SharedPreferences to SQLite
    if (_users.isEmpty) {
      await _migrateFromSharedPreferences();
    }

    if (_users.isNotEmpty) {
      await _loadCurrentUser();
    }
    _isInitialized = true;
  }

  /// Load users from SQLite
  Future<void> _loadUsersFromDatabase() async {
    try {
      final userMaps = await _dbHelper.getAllUsers();
      _users = userMaps.map((map) => UserModel.fromMap(map)).toList();
    } catch (e) {
      print('Error loading users from SQLite: $e');
      _users = [];
    }
  }

  /// One-time migration from SharedPreferences
  Future<void> _migrateFromSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final usersJson = prefs.getStringList(_usersKey);

      if (usersJson != null && usersJson.isNotEmpty) {
        print(
          '📦 Migrating ${usersJson.length} users from SharedPreferences to SQLite...',
        );
        for (final item in usersJson) {
          final oldUser = UserModel.fromJson(jsonDecode(item));
          // Hash password if plain text
          final hashData = _cryptoService.hashNewPassword(oldUser.password);
          final migratedUser = oldUser.copyWith(
            password: hashData['hash'],
            passwordSalt: hashData['salt'],
          );
          await _dbHelper.insertUser(migratedUser.toMap());
        }
        await _loadUsersFromDatabase();
        print('✅ Migration of users to SQLite completed');
      }
    } catch (e) {
      print('Error migrating users: $e');
    }
  }

  /// Load current active app user
  Future<void> _loadCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = prefs.getString(_currentUserKey);

      if (currentUserId != null) {
        _currentUser = getUserById(currentUserId);
      }
      if (_currentUser == null && _users.isNotEmpty) {
        _currentUser = _users.first;
      }
    } catch (e) {
      print('Error loading current user: $e');
      _currentUser = _users.isNotEmpty ? _users.first : null;
    }
  }

  /// Save current app user reference
  Future<void> _saveCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_currentUser != null) {
        await prefs.setString(_currentUserKey, _currentUser!.id);
      } else {
        await prefs.remove(_currentUserKey);
      }
    } catch (e) {
      print('Error saving current user: $e');
    }
  }

  /// Create the initial administrator account during first-run setup.
  Future<UserModel> createInitialAdmin({
    required String username,
    required String password,
    String? email,
  }) async {
    final trimmedUsername = username.trim();
    if (trimmedUsername.length < 3) {
      throw ArgumentError('Username must be at least 3 characters');
    }
    if (password.length < 6) {
      throw ArgumentError('Password must be at least 6 characters');
    }

    await _roleService.initialize();
    final superAdminRole =
        await _roleService.getRoleById('super_admin_001') ??
        await _roleService.getRoleById('super_admin') ??
        _roleService.allRoles.firstOrNull;

    final roleId = superAdminRole?.id ?? 'super_admin_001';
    final rolePerms =
        superAdminRole?.permissions ??
        [
          'View Directory',
          'Download',
          'Upload',
          'Create Folder',
          'Rename',
          'Delete',
        ];

    final hashData = _cryptoService.hashNewPassword(password);
    final resolvedEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim()
        : '$trimmedUsername@ftp.local';

    final adminUser = UserModel(
      id: 'admin_${DateTime.now().millisecondsSinceEpoch}',
      username: trimmedUsername,
      password: hashData['hash']!,
      passwordSalt: hashData['salt'],
      email: resolvedEmail,
      customRoleId: roleId,
      permissions: rolePerms,
      createdAt: DateTime.now(),
      isActive: true,
      rootPath: '/storage/emulated/0',
      maxConnections: 10,
      maxFileSize: 1000, // 1GB
    );

    await _dbHelper.insertUser(adminUser.toMap());
    _users.add(adminUser);
    _currentUser = adminUser;
    await _saveCurrentUser();
    return adminUser;
  }

  /// Authenticate user credentials with salted hash validation
  Future<UserModel?> authenticate(String username, String password) async {
    try {
      final user = _users
          .where(
            (u) =>
                u.username.toLowerCase() == username.toLowerCase() &&
                u.isActive,
          )
          .firstOrNull;
      if (user == null) {
        print('Authentication failed: User $username not found or inactive');
        return null;
      }

      final isValid = _cryptoService.verifyPassword(
        password,
        user.password,
        user.passwordSalt,
      );

      if (!isValid) {
        print('Authentication failed: Invalid password for user $username');
        return null;
      }

      // Upgrade legacy plain-text or single-round SHA-256 hashes to PBKDF2-HMAC-SHA256
      UserModel updatedUser = user;
      if (_cryptoService.needsRehash(user.password, user.passwordSalt)) {
        final hashData = _cryptoService.hashNewPassword(password);
        updatedUser = user.copyWith(
          password: hashData['hash'],
          passwordSalt: hashData['salt'],
          lastLogin: DateTime.now(),
        );
      } else {
        updatedUser = user.copyWith(lastLogin: DateTime.now());
      }

      await updateUser(updatedUser);
      _currentUser = updatedUser;
      await _saveCurrentUser();
      return updatedUser;
    } catch (e) {
      print('Authentication error: $e');
      return null;
    }
  }

  /// Logout current user
  Future<void> logout() async {
    _currentUser = null;
    await _saveCurrentUser();
  }

  /// Create new user with salted hash and SQLite persistence
  Future<UserModel> createUser({
    required String username,
    required String password,
    required String email,
    String? customRoleId,
    String? rootPath,
    int? maxConnections,
    int? maxFileSize,
    List<String>? permissions,
  }) async {
    final trimmedUsername = username.trim();
    final trimmedEmail = email.trim();

    // Check username uniqueness
    if (_users.any(
      (u) => u.username.toLowerCase() == trimmedUsername.toLowerCase(),
    )) {
      throw Exception('Username already exists');
    }

    // Check email uniqueness if email provided
    if (trimmedEmail.isNotEmpty &&
        _users.any(
          (u) => u.email.toLowerCase() == trimmedEmail.toLowerCase(),
        )) {
      throw Exception('Email already exists');
    }

    // Determine permissions from role if not explicitly passed
    List<String> userPermissions = permissions ?? [];
    if (userPermissions.isEmpty && customRoleId != null) {
      final role = await _roleService.getRoleById(customRoleId);
      if (role != null) {
        userPermissions = List.from(role.permissions);
      }
    }

    // Hash the password securely
    final hashData = _cryptoService.hashNewPassword(password);

    final newUser = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      username: trimmedUsername,
      password: hashData['hash']!,
      passwordSalt: hashData['salt'],
      email: trimmedEmail,
      customRoleId: customRoleId,
      permissions: userPermissions,
      createdAt: DateTime.now(),
      isActive: true,
      rootPath: rootPath ?? '/storage/emulated/0',
      maxConnections: maxConnections ?? 5,
      maxFileSize: maxFileSize ?? 100,
    );

    await _dbHelper.insertUser(newUser.toMap());
    _users.insert(0, newUser);

    print('✅ User ${newUser.username} created in SQLite');
    return newUser;
  }

  /// Update user in SQLite and push live changes to active connections
  Future<UserModel> updateUser(UserModel user) async {
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index == -1) {
      throw Exception('User not found');
    }

    final oldUser = _users[index];
    UserModel userToSave = user;

    // Check if password changed and needs re-hashing
    bool passwordChanged = false;
    if (user.password != oldUser.password &&
        user.password != oldUser.passwordSalt) {
      passwordChanged = true;
      final hashData = _cryptoService.hashNewPassword(user.password);
      userToSave = user.copyWith(
        password: hashData['hash'],
        passwordSalt: hashData['salt'],
        updatedAt: DateTime.now(),
      );
    } else {
      userToSave = user.copyWith(updatedAt: DateTime.now());
    }

    await _dbHelper.updateUser(userToSave.toMap());
    _users[index] = userToSave;

    if (_currentUser?.id == user.id) {
      _currentUser = userToSave;
      await _saveCurrentUser();
    }

    // Zero-Stale Permission: sync with active web sessions
    final sessionManager = SessionManagerService();
    if (passwordChanged) {
      // If password changed, immediately revoke all existing web sessions
      sessionManager.revokeAllUserSessions(userToSave.username);
    } else {
      sessionManager.updateUserInSessions(userToSave);
    }

    // Push live config update to active FTP sessions
    try {
      await SecurityService().updateLiveUserConfig(
        username: userToSave.username,
        permissions: userToSave.permissions,
        rootPath: userToSave.rootPath ?? '/storage/emulated/0',
        maxConnections: userToSave.maxConnections,
        maxFileSize: userToSave.maxFileSize,
      );
    } catch (e) {
      print('Failed to push live update to FTP server: $e');
    }

    return userToSave;
  }

  /// Check if user can be deleted safely (not current app user, not currently connected to FTP or Web)
  Future<Map<String, dynamic>> canDeleteUser(String userId) async {
    final user = getUserById(userId);
    if (user == null) {
      return {'canDelete': false, 'reason': 'User not found'};
    }

    if (userId == _currentUser?.id) {
      return {
        'canDelete': false,
        'reason': 'Cannot delete current logged in administrator',
      };
    }

    // Multi-protocol active session check
    try {
      final webSessions = SessionManagerService().getUserActiveSessionCount(
        user.username,
      );
      if (webSessions > 0) {
        return {
          'canDelete': false,
          'reason':
              'User has $webSessions active Web session(s). Please disconnect them before deleting.',
        };
      }

      final isFtpConnected = await SecurityService().isUserConnected(
        user.username,
      );
      if (isFtpConnected) {
        return {
          'canDelete': false,
          'reason':
              'User has active FTP session(s). Please disconnect them before deleting.',
        };
      }
    } catch (e) {
      print('Active session check warning: $e');
    }

    return {'canDelete': true, 'reason': null};
  }

  /// Get active session count for user across all protocols (FTP + Web)
  Future<int> getUserUsageCount(String userId) async {
    final user = getUserById(userId);
    if (user == null) return 0;

    int totalCount = 0;
    try {
      // 1. Web Sessions
      totalCount += SessionManagerService().getUserActiveSessionCount(
        user.username,
      );

      // 2. FTP Sessions
      final connectedUsers = await SecurityService().getConnectedUsers();
      totalCount += connectedUsers
          .where((u) => u['username'] == user.username)
          .length;
    } catch (_) {}

    return totalCount;
  }

  /// Delete user from SQLite and revoke all active sessions
  Future<void> deleteUser(String userId) async {
    final check = await canDeleteUser(userId);
    if (!check['canDelete']) {
      throw Exception(check['reason']);
    }

    final user = getUserById(userId);
    if (user != null) {
      // Force disconnect FTP sessions
      await SecurityService().forceDisconnectUser(user.username);
      // Revoke all Web sessions
      SessionManagerService().revokeAllUserSessions(user.username);
    }

    await _dbHelper.deleteUser(userId);
    _users.removeWhere((u) => u.id == userId);
    print('✅ Deleted user $userId from SQLite');
  }

  UserModel? getUserById(String userId) {
    try {
      return _users.firstWhere((u) => u.id == userId);
    } catch (_) {
      return null;
    }
  }

  UserModel? getUserByUsername(String username) {
    try {
      return _users.firstWhere(
        (u) => u.username.toLowerCase() == username.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  bool hasPermission(String permission) {
    return _currentUser?.hasPermission(permission) ?? false;
  }

  bool canAccessPath(String path) {
    return _currentUser?.canAccessPath(path) ?? false;
  }

  String getUserRootPath() {
    return _currentUser?.rootPath ?? '/storage/emulated/0';
  }

  int getUserMaxConnections() {
    return _currentUser?.maxConnections ?? 5;
  }

  int getUserMaxFileSize() {
    return _currentUser?.maxFileSize ?? 100;
  }

  /// Change password with old password verification
  Future<void> changePassword(
    String userId,
    String oldPassword,
    String newPassword,
  ) async {
    final user = getUserById(userId);
    if (user == null) throw Exception('User not found');

    final isValid = _cryptoService.verifyPassword(
      oldPassword,
      user.password,
      user.passwordSalt,
    );
    if (!isValid) throw Exception('Current password is incorrect');

    final hashData = _cryptoService.hashNewPassword(newPassword);
    final updated = user.copyWith(
      password: hashData['hash'],
      passwordSalt: hashData['salt'],
      updatedAt: DateTime.now(),
    );

    await updateUser(updated);
    await SecurityService().disconnectUserOnPasswordChange(user.username);
  }

  /// Reset password (admin operation)
  Future<void> resetPassword(String userId, String newPassword) async {
    final user = getUserById(userId);
    if (user == null) throw Exception('User not found');

    final hashData = _cryptoService.hashNewPassword(newPassword);
    final updated = user.copyWith(
      password: hashData['hash'],
      passwordSalt: hashData['salt'],
      updatedAt: DateTime.now(),
    );

    await updateUser(updated);
    await SecurityService().disconnectUserOnPasswordChange(user.username);
  }

  /// Toggle user active status
  Future<void> toggleUserStatus(String userId) async {
    final user = getUserById(userId);
    if (user == null) throw Exception('User not found');

    if (user.id == _currentUser?.id) {
      throw Exception('Cannot deactivate current user');
    }

    final updated = user.copyWith(isActive: !user.isActive);
    await updateUser(updated);

    if (!updated.isActive) {
      await SecurityService().forceDisconnectUser(user.username);
    }
  }

  /// Get user statistics
  Map<String, dynamic> getUserStats() {
    final totalUsers = _users.length;
    final activeUsers = _users.where((u) => u.isActive).length;
    final usersWithRoles = _users.where((u) => u.customRoleId != null).length;
    final usersWithoutRoles = _users
        .where((u) => u.customRoleId == null)
        .length;

    return {
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'usersWithRoles': usersWithRoles,
      'usersWithoutRoles': usersWithoutRoles,
    };
  }
}
