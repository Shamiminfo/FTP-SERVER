import 'package:flutter/services.dart';

class SecurityService {
  static const MethodChannel _channel = MethodChannel('ftp_auth_channel');

  static final SecurityService _instance = SecurityService._internal();
  factory SecurityService() => _instance;
  SecurityService._internal();

  /// Update live configuration of an active user without disconnecting them
  Future<bool> updateLiveUserConfig({
    required String username,
    required List<String> permissions,
    required String rootPath,
    required int maxConnections,
    required int maxFileSize,
  }) async {
    try {
      final result = await _channel.invokeMethod('updateLiveUserConfig', {
        'username': username,
        'permissions': permissions,
        'rootPath': rootPath,
        'maxConnections': maxConnections,
        'maxFileSize': maxFileSize,
      });

      if (result == true) {
        print(
          '🔒 SECURITY: Successfully updated live config for user: $username',
        );
        return true;
      } else {
        print('❌ SECURITY: Failed to update live config for user: $username');
        return false;
      }
    } on PlatformException catch (e) {
      print(
        '❌ SECURITY ERROR: Failed to update live config for user $username: ${e.message}',
      );
      return false;
    }
  }

  /// Force disconnect a specific user from FTP server
  /// This will disconnect all active sessions for the user
  Future<bool> forceDisconnectUser(String username) async {
    try {
      final result = await _channel.invokeMethod('forceDisconnectUser', {
        'username': username,
      });

      if (result == true) {
        print('🔒 SECURITY: Successfully force disconnected user: $username');
        return true;
      } else {
        print('❌ SECURITY: Failed to force disconnect user: $username');
        return false;
      }
    } on PlatformException catch (e) {
      print(
        '❌ SECURITY ERROR: Failed to force disconnect user $username: ${e.message}',
      );
      return false;
    }
  }

  /// Force disconnect all sessions from a specific IP address
  /// This is useful for blocking suspicious IPs
  Future<bool> forceDisconnectByIP(String ipAddress) async {
    try {
      final result = await _channel.invokeMethod('forceDisconnectByIP', {
        'ipAddress': ipAddress,
      });

      if (result == true) {
        print('🔒 SECURITY: Successfully force disconnected IP: $ipAddress');
        return true;
      } else {
        print('❌ SECURITY: Failed to force disconnect IP: $ipAddress');
        return false;
      }
    } on PlatformException catch (e) {
      print(
        '❌ SECURITY ERROR: Failed to force disconnect IP $ipAddress: ${e.message}',
      );
      return false;
    }
  }

  /// Get list of currently connected users with their details
  Future<List<Map<String, dynamic>>> getConnectedUsers() async {
    try {
      final result = await _channel.invokeMethod('getConnectedUsers');

      if (result is List) {
        List<Map<String, dynamic>> connectedUsers = [];
        for (var user in result) {
          if (user is Map) {
            connectedUsers.add(Map<String, dynamic>.from(user));
          }
        }
        return connectedUsers;
      } else {
        print('❌ SECURITY: Invalid response format for connected users');
        return [];
      }
    } on PlatformException catch (e) {
      print('❌ SECURITY ERROR: Failed to get connected users: ${e.message}');
      return [];
    }
  }

  /// Get connected users count
  Future<int> getConnectedUsersCount() async {
    try {
      final users = await getConnectedUsers();
      return users.length;
    } catch (e) {
      print('❌ SECURITY ERROR: Failed to get connected users count: $e');
      return 0;
    }
  }

  /// Check if a specific user is currently connected
  Future<bool> isUserConnected(String username) async {
    try {
      final users = await getConnectedUsers();
      return users.any((user) => user['username'] == username);
    } catch (e) {
      print('❌ SECURITY ERROR: Failed to check user connection status: $e');
      return false;
    }
  }

  /// Get user connection details
  Future<Map<String, dynamic>?> getUserConnectionDetails(
    String username,
  ) async {
    try {
      final users = await getConnectedUsers();
      return users.firstWhere(
        (user) => user['username'] == username,
        orElse: () => {},
      );
    } catch (e) {
      print('❌ SECURITY ERROR: Failed to get user connection details: $e');
      return null;
    }
  }

  /// Disconnect user when password is changed
  /// This is called automatically when admin changes user password
  Future<bool> disconnectUserOnPasswordChange(String username) async {
    try {
      print(
        '🔒 SECURITY: Password changed for user $username - disconnecting all sessions',
      );
      return await forceDisconnectUser(username);
    } catch (e) {
      print(
        '❌ SECURITY ERROR: Failed to disconnect user on password change: $e',
      );
      return false;
    }
  }

  /// Get security summary
  Future<Map<String, dynamic>> getSecuritySummary() async {
    try {
      final users = await getConnectedUsers();
      final totalConnections = users.length;
      final uniqueUsers = users.map((u) => u['username']).toSet().length;
      final uniqueIPs = users.map((u) => u['ipAddress']).toSet().length;

      return {
        'totalConnections': totalConnections,
        'uniqueUsers': uniqueUsers,
        'uniqueIPs': uniqueIPs,
        'connectedUsers': users,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
    } catch (e) {
      print('❌ SECURITY ERROR: Failed to get security summary: $e');
      return {
        'totalConnections': 0,
        'uniqueUsers': 0,
        'uniqueIPs': 0,
        'connectedUsers': [],
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
    }
  }
}
