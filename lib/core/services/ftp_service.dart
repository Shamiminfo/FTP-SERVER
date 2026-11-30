import 'package:flutter/services.dart';

class FtpService {
  static const MethodChannel _channel = MethodChannel('ftp_server_channel');

  static final FtpService _instance = FtpService._internal();
  factory FtpService() => _instance;
  FtpService._internal();

  /// Start FTP server
  Future<Map<String, dynamic>> startServer({
    String? ipAddress,
    int port = 21,
    String? username,
    String? password,
    String? rootPath,
    bool isFtps = false,
  }) async {
    try {
      final result = await _channel.invokeMethod('startFtpServer', {
        'ipAddress': ipAddress ?? '0.0.0.0',
        'port': port,
        'username': username ?? 'anonymous',
        'password': password ?? '',
        'rootPath': rootPath ?? '/storage/emulated/0',
        'isFtps': isFtps,
      });

      if (result == true) {
        return {
          'success': true,
          'address': ipAddress ?? '0.0.0.0',
          'port': port,
        };
      } else {
        return {'success': false, 'error': 'Failed to start server'};
      }
    } on PlatformException catch (e) {
      print('Error starting FTP server: ${e.message}');
      return {
        'success': false,
        'error': e.message ?? 'Failed to start FTP server',
      };
    }
  }

  /// Stop FTP server
  Future<Map<String, dynamic>> stopServer() async {
    try {
      final result = await _channel.invokeMethod('stopFtpServer');
      return {
        'success': result == true,
        'error': result == true ? null : 'Failed to stop server',
      };
    } on PlatformException catch (e) {
      print('Error stopping FTP server: ${e.message}');
      return {
        'success': false,
        'error': e.message ?? 'Failed to stop FTP server',
      };
    }
  }

  /// Check if FTP server is running
  Future<bool> isServerRunning() async {
    try {
      final result = await _channel.invokeMethod('isFtpServerRunning');
      return result == true;
    } on PlatformException catch (e) {
      print('Error checking FTP server status: ${e.message}');
      return false;
    }
  }

  /// Get server status information
  Future<Map<String, dynamic>> getServerStatus() async {
    try {
      final result = await _channel.invokeMethod('getFtpServerStatus');
      return Map<String, dynamic>.from(result ?? {});
    } on PlatformException catch (e) {
      print('Error getting FTP server status: ${e.message}');
      return {'isRunning': false, 'clientCount': 0, 'error': e.message};
    }
  }

  /// Get active connections count
  Future<int> getActiveConnections() async {
    try {
      final result = await _channel.invokeMethod('getActiveConnections');
      return result ?? 0;
    } on PlatformException catch (e) {
      print('Error getting active connections: ${e.message}');
      return 0;
    }
  }

  /// Get server logs
  Future<List<String>> getServerLogs() async {
    try {
      final result = await _channel.invokeMethod('getFtpServerLogs');
      return List<String>.from(result ?? []);
    } on PlatformException catch (e) {
      print('Error getting server logs: ${e.message}');
      return [];
    }
  }

  /// Configure server settings
  Future<bool> configureServer({
    int? port,
    String? username,
    String? password,
    String? rootPath,
    bool? allowAnonymous,
    int? maxConnections,
  }) async {
    try {
      final result = await _channel.invokeMethod('configureFtpServer', {
        'port': port,
        'username': username,
        'password': password,
        'rootPath': rootPath,
        'allowAnonymous': allowAnonymous,
        'maxConnections': maxConnections,
      });
      return result == true;
    } on PlatformException catch (e) {
      print('Error configuring FTP server: ${e.message}');
      throw Exception('Failed to configure FTP server: ${e.message}');
    }
  }

  /// Set file filtering enabled/disabled
  Future<bool> setFilteringEnabled(bool enabled) async {
    try {
      final result = await _channel.invokeMethod('setFilteringEnabled', {
        'enabled': enabled,
      });
      return result == true;
    } on PlatformException catch (e) {
      print('Error setting filtering: ${e.message}');
      throw Exception('Failed to set filtering: ${e.message}');
    }
  }

  /// Get current filtering status
  Future<bool> isFilteringEnabled() async {
    try {
      final result = await _channel.invokeMethod('isFilteringEnabled');
      return result == true;
    } on PlatformException catch (e) {
      print('Error getting filtering status: ${e.message}');
      return false;
    }
  }

  /// Get server information
  Future<Map<String, dynamic>> getServerInfo() async {
    try {
      final status = await getServerStatus();
      final isRunning = await isServerRunning();
      final connections = await getActiveConnections();

      return {
        'isRunning': isRunning,
        'status': status,
        'connections': connections,
        'address': '0.0.0.0', // Default address
        'port': 21, // Default port
      };
    } catch (e) {
      return {
        'isRunning': false,
        'status': {},
        'connections': 0,
        'address': '0.0.0.0',
        'port': 21,
        'error': e.toString(),
      };
    }
  }

  /// Clear server logs
  Future<void> clearServerLogs() async {
    try {
      await _channel.invokeMethod('clearFtpServerLogs');
    } on PlatformException catch (e) {
      print('Error clearing server logs: ${e.message}');
      throw Exception('Failed to clear server logs: ${e.message}');
    }
  }
}
