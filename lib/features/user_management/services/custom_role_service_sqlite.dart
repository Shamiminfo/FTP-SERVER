import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/custom_role_model.dart';
import '../../../core/database/database_helper.dart';

class CustomRoleServiceSQLite extends ChangeNotifier {
  static final CustomRoleServiceSQLite _instance =
      CustomRoleServiceSQLite._internal();
  factory CustomRoleServiceSQLite() => _instance;
  CustomRoleServiceSQLite._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<CustomRole> _roles = [];
  bool _isInitialized = false;
  static const String _rolesKey = 'custom_roles';

  static bool _isInitializing = false;

  List<CustomRole> get allRoles => List.unmodifiable(_roles);
  List<CustomRole> get activeRoles =>
      _roles.where((role) => role.isActive).toList();

  Future<void> initialize() async {
    if (_isInitialized || _isInitializing) return;
    _isInitializing = true;

    try {
      print('🔄 Initializing CustomRoleService (SQLite)...');
      await _loadRolesFromDatabase();

      // If database has no roles, check for SharedPreferences migration
      if (_roles.isEmpty) {
        await _migrateFromSharedPreferences();
      }

      // If still empty, create default roles
      if (_roles.isEmpty) {
        await _createDefaultRoles();
      }

      _isInitialized = true;
      print('✅ CustomRoleService initialized with ${_roles.length} roles');
    } catch (e) {
      print('❌ Error initializing CustomRoleService: $e');
      _isInitialized = true;
    } finally {
      _isInitializing = false;
    }
  }

  /// Load roles from SQLite database
  Future<void> _loadRolesFromDatabase() async {
    try {
      final roleMaps = await _dbHelper.getAllRoles();
      _roles = roleMaps.map((map) => CustomRole.fromMap(map)).toList();
      notifyListeners();
    } catch (e) {
      print('Error loading roles from database: $e');
      _roles = [];
    }
  }

  /// One-time migration from SharedPreferences to SQLite
  Future<void> _migrateFromSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rolesJson = prefs.getStringList(_rolesKey);
      if (rolesJson != null && rolesJson.isNotEmpty) {
        print(
          '📦 Migrating ${rolesJson.length} roles from SharedPreferences to SQLite...',
        );
        for (final item in rolesJson) {
          final role = CustomRole.fromJson(jsonDecode(item));
          await _dbHelper.insertRole(role.toMap());
        }
        await _loadRolesFromDatabase();
        print('✅ Migration of roles to SQLite completed');
      }
    } catch (e) {
      print('Error during role migration: $e');
    }
  }

  /// Create default roles if none exist
  Future<void> _createDefaultRoles() async {
    for (final template in RoleTemplate.defaultTemplates) {
      final role = CustomRole(
        id: template.name.toLowerCase().replaceAll(' ', '_'),
        name: template.name,
        description: template.description,
        permissions: template.permissions,
        color: template.color,
        priority: template.priority,
        createdAt: DateTime.now(),
        isActive: true,
      );
      await _dbHelper.insertRole(role.toMap());
    }
    await _loadRolesFromDatabase();
  }

  /// Create a new role
  Future<CustomRole> createRole({
    required String name,
    required String description,
    required List<String> permissions,
    String? color,
    int? priority,
    bool skipInitialize = false,
  }) async {
    if (!skipInitialize) {
      await initialize();
    }

    if (_roles.any((r) => r.name.toLowerCase() == name.toLowerCase())) {
      throw Exception('Role name already exists');
    }

    final newRole = CustomRole(
      id: 'role_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
      permissions: permissions,
      color: color ?? '#2196F3',
      priority: priority ?? 50,
      createdAt: DateTime.now(),
      isActive: true,
    );

    await _dbHelper.insertRole(newRole.toMap());
    _roles.insert(0, newRole);
    _roles.sort((a, b) => b.priority.compareTo(a.priority));
    notifyListeners();

    print('✅ Created new role in SQLite: $name');
    return newRole;
  }

  /// Update an existing role
  Future<CustomRole> updateRole(CustomRole role) async {
    final updatedRole = role.copyWith(updatedAt: DateTime.now());
    await _dbHelper.updateRole(updatedRole.toMap());

    final index = _roles.indexWhere((r) => r.id == role.id);
    if (index != -1) {
      _roles[index] = updatedRole;
      _roles.sort((a, b) => b.priority.compareTo(a.priority));
      notifyListeners();
    }

    return updatedRole;
  }

  /// Delete a role with dependency checking
  Future<void> deleteRole(String roleId) async {
    final canDelete = await canDeleteRole(roleId);
    if (!canDelete) {
      final count = await getRoleUsageCount(roleId);
      throw Exception('Cannot delete role: it is assigned to $count user(s)');
    }

    await _dbHelper.deleteRole(roleId);
    _roles.removeWhere((r) => r.id == roleId);
    notifyListeners();
    print('✅ Deleted role from SQLite: $roleId');
  }

  /// Get role by ID
  Future<CustomRole?> getRoleById(String id) async {
    if (!_isInitialized) await initialize();
    try {
      final role = _roles.firstWhere((r) => r.id == id);
      return role;
    } catch (_) {
      final map = await _dbHelper.getRoleById(id);
      if (map != null) return CustomRole.fromMap(map);
      return null;
    }
  }

  /// Get role by Name
  CustomRole? getRoleByName(String name) {
    try {
      return _roles.firstWhere(
        (r) => r.name.toLowerCase() == name.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Check if role can be safely deleted (not Super Admin and not in use by any user)
  Future<bool> canDeleteRole(String roleId) async {
    if (!_isInitialized) await initialize();

    final role = _roles.where((r) => r.id == roleId).firstOrNull;
    if (role != null &&
        (role.name == 'Super Admin' ||
            role.id == 'super_admin_001' ||
            role.id == 'super_admin')) {
      return false;
    }

    final inUse = await _dbHelper.isRoleInUse(roleId);
    return !inUse;
  }

  /// Get number of users using this role
  Future<int> getRoleUsageCount(String roleId) async {
    return await _dbHelper.getRoleUsageCount(roleId);
  }

  /// Restore default roles
  Future<void> restoreDefaultRoles() async {
    await _createDefaultRoles();
    notifyListeners();
  }
}
