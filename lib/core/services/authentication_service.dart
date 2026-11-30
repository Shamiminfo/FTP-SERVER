import 'package:flutter/services.dart';
import 'user_management_service.dart';
import 'password_security_service.dart';
import 'activity_log_service.dart';
import '../../features/user_management/services/custom_role_service_sqlite.dart';
import '../models/user_model.dart';

class AuthenticationService {
  static const MethodChannel _channel = MethodChannel('ftp_auth_channel');

  static final AuthenticationService _instance =
      AuthenticationService._internal();
  factory AuthenticationService() => _instance;
  AuthenticationService._internal();

  final UserManagementService _userService = UserManagementService();
  final CustomRoleServiceSQLite _roleService = CustomRoleServiceSQLite();
  final PasswordSecurityService _cryptoService = PasswordSecurityService();
  final ActivityLogService _logService = ActivityLogService();

  /// Initialize authentication service
  Future<void> initialize() async {
    await _userService.initialize();
    await _roleService.initialize();
    _setupMethodChannel();
  }

  /// Setup method channel for Android communication
  void _setupMethodChannel() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  /// Handle method calls from Android FTP server
  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'authenticateUser':
        return await _authenticateUser(call.arguments);
      case 'getUserPermissions':
        return await _getUserPermissions(call.arguments);
      case 'checkPathAccess':
        return await _checkPathAccess(call.arguments);
      case 'getUserRootPath':
        return await _getUserRootPath(call.arguments);
      case 'getUserLimits':
        return await _getUserLimits(call.arguments);
      case 'logActivity':
        if (call.arguments is Map) {
          final args = Map<String, dynamic>.from(call.arguments);
          await _logService.log(
            username: args['username'] ?? 'anonymous',
            action: args['action'] ?? 'unknown',
            filePath: args['filePath'],
            protocol: args['protocol'] ?? 'FTP',
            result: args['result'] ?? 'success',
            clientIp: args['clientIp'],
          );
        }
        return true;
      default:
        throw PlatformException(
          code: 'UNIMPLEMENTED',
          message: 'Method ${call.method} not implemented',
        );
    }
  }

  /// Authenticate user credentials
  Future<Map<String, dynamic>> _authenticateUser(dynamic arguments) async {
    try {
      final Map<String, dynamic> args = Map<String, dynamic>.from(arguments);
      final String username = args['username'] ?? '';
      final String password = args['password'] ?? '';

      print('Authenticating user: $username');

      // Find user by username
      final user = _userService.getUserByUsername(username);

      if (user == null) {
        print('User not found: $username');
        await _logService.log(
          username: username,
          action: 'failed_login',
          protocol: 'FTP',
          result: 'failed',
        );
        return {'success': false, 'error': 'User not found', 'user': null};
      }

      // Check if user is active
      if (!user.isActive) {
        print('User account is inactive: $username');
        await _logService.log(
          username: username,
          action: 'failed_login',
          protocol: 'FTP',
          result: 'denied',
        );
        return {'success': false, 'error': 'Account is inactive', 'user': null};
      }

      // Verify password with salted hash
      final isPasswordValid = _cryptoService.verifyPassword(
        password,
        user.password,
        user.passwordSalt,
      );

      if (!isPasswordValid) {
        print('Invalid password for user: $username');
        await _logService.log(
          username: username,
          action: 'failed_login',
          protocol: 'FTP',
          result: 'failed',
        );
        return {'success': false, 'error': 'Invalid password', 'user': null};
      }

      // Update last login
      final updatedUser = user.copyWith(lastLogin: DateTime.now());
      await _userService.updateUser(updatedUser);

      await _logService.log(
        username: username,
        action: 'login',
        protocol: 'FTP',
        result: 'success',
      );

      // Get permissions and role name
      List<String> allPermissions = user.permissions;
      String roleName = 'No Role';
      if (user.customRoleId != null) {
        final role = await _roleService.getRoleById(user.customRoleId!);
        if (role != null) {
          roleName = role.name;
        }
      }

      print('Using user permissions: ${allPermissions.length} permissions');

      print('User authenticated successfully: $username');

      return {
        'success': true,
        'error': null,
        'user': {
          'id': user.id,
          'username': user.username,
          'email': user.email,
          'role': roleName,
          'permissions': allPermissions,
          'rootPath': user.rootPath,
          'maxConnections': user.maxConnections,
          'maxFileSize': user.maxFileSize,
          'isActive': user.isActive,
        },
      };
    } catch (e) {
      print('Authentication error: $e');
      return {
        'success': false,
        'error': 'Authentication failed: ${e.toString()}',
        'user': null,
      };
    }
  }

  /// Get user permissions
  Future<Map<String, dynamic>> _getUserPermissions(dynamic arguments) async {
    try {
      final Map<String, dynamic> args = Map<String, dynamic>.from(arguments);
      final String username = args['username'] ?? '';

      final user = _userService.getUserByUsername(username);

      if (user == null) {
        return {'success': false, 'error': 'User not found', 'permissions': []};
      }

      // Get permissions from user
      String roleName = 'No Role';
      List<String> allPermissions = user.permissions;

      return {
        'success': true,
        'error': null,
        'permissions': allPermissions,
        'role': roleName,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to get permissions: ${e.toString()}',
        'permissions': [],
      };
    }
  }

  /// Check if user can access specific path
  Future<Map<String, dynamic>> _checkPathAccess(dynamic arguments) async {
    try {
      final Map<String, dynamic> args = Map<String, dynamic>.from(arguments);
      final String username = args['username'] ?? '';
      final String path = args['path'] ?? '';

      final user = _userService.getUserByUsername(username);

      if (user == null) {
        return {
          'success': false,
          'error': 'User not found',
          'canAccess': false,
        };
      }

      final canAccess = user.canAccessPath(path);

      return {
        'success': true,
        'error': null,
        'canAccess': canAccess,
        'userRootPath': user.rootPath,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to check path access: ${e.toString()}',
        'canAccess': false,
      };
    }
  }

  /// Get user's root path
  Future<Map<String, dynamic>> _getUserRootPath(dynamic arguments) async {
    try {
      final Map<String, dynamic> args = Map<String, dynamic>.from(arguments);
      final String username = args['username'] ?? '';

      final user = _userService.getUserByUsername(username);

      if (user == null) {
        return {
          'success': false,
          'error': 'User not found',
          'rootPath': '/storage/emulated/0',
        };
      }

      return {
        'success': true,
        'error': null,
        'rootPath': user.rootPath ?? '/storage/emulated/0',
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to get root path: ${e.toString()}',
        'rootPath': '/storage/emulated/0',
      };
    }
  }

  /// Get user limits (max connections, max file size)
  Future<Map<String, dynamic>> _getUserLimits(dynamic arguments) async {
    try {
      final Map<String, dynamic> args = Map<String, dynamic>.from(arguments);
      final String username = args['username'] ?? '';

      final user = _userService.getUserByUsername(username);

      if (user == null) {
        return {
          'success': false,
          'error': 'User not found',
          'maxConnections': 5,
          'maxFileSize': 100,
        };
      }

      return {
        'success': true,
        'error': null,
        'maxConnections': user.maxConnections,
        'maxFileSize': user.maxFileSize,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Failed to get user limits: ${e.toString()}',
        'maxConnections': 5,
        'maxFileSize': 100,
      };
    }
  }

  /// Check if user has specific permission
  Future<bool> hasPermission(String username, String permissionName) async {
    try {
      final user = _userService.getUserByUsername(username);
      if (user == null) return false;

      // Check if user has the permission
      return user.permissions.contains(permissionName);
    } catch (e) {
      print('Error checking permission: $e');
      return false;
    }
  }

  /// Get all users for management
  List<UserModel> getAllUsers() {
    return _userService.users;
  }

  /// Create new user
  Future<UserModel> createUser({
    required String username,
    required String password,
    required String email,
    String? customRoleId,
    String? rootPath,
    int? maxConnections,
    int? maxFileSize,
  }) async {
    return await _userService.createUser(
      username: username,
      password: password,
      email: email,
      customRoleId: customRoleId,
      rootPath: rootPath,
      maxConnections: maxConnections,
      maxFileSize: maxFileSize,
    );
  }

  /// Update user
  Future<UserModel> updateUser(UserModel user) async {
    return await _userService.updateUser(user);
  }

  /// Delete user
  Future<void> deleteUser(String userId) async {
    await _userService.deleteUser(userId);
  }

  /// Get user statistics
  Map<String, dynamic> getUserStats() {
    return _userService.getUserStats();
  }
}
