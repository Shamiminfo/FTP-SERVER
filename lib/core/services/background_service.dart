import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ftp_service.dart';

class BackgroundService {
  static const String _channelName = 'ftp_background_channel';
  static const MethodChannel _channel = MethodChannel(_channelName);

  static final BackgroundService _instance = BackgroundService._internal();
  factory BackgroundService() => _instance;
  BackgroundService._internal();

  bool _isInitialized = false;
  StreamController<Map<String, dynamic>>? _eventController;
  StreamSubscription? _serverStatusSubscription;

  Stream<Map<String, dynamic>> get events => _eventController!.stream;

  /// Initialize background service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize event controller
      _eventController = StreamController<Map<String, dynamic>>.broadcast();

      // Setup method channel
      _channel.setMethodCallHandler(_handleMethodCall);

      _isInitialized = true;
      print('Background service initialized (simplified mode)');
    } catch (e) {
      print('Error initializing background service: $e');
    }
  }

  /// Handle method calls from native side
  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onServerStatusChanged':
        _eventController?.add({
          'type': 'server_status',
          'data': call.arguments,
        });
        break;
      case 'onClientConnected':
        _eventController?.add({
          'type': 'client_connected',
          'data': call.arguments,
        });
        break;
      case 'onClientDisconnected':
        _eventController?.add({
          'type': 'client_disconnected',
          'data': call.arguments,
        });
        break;
      case 'onFileTransfer':
        _eventController?.add({
          'type': 'file_transfer',
          'data': call.arguments,
        });
        break;
      case 'onError':
        _eventController?.add({'type': 'error', 'data': call.arguments});
        break;
    }
  }

  /// Start background FTP server
  Future<bool> startBackgroundServer({
    required String ipAddress,
    int port = 2121,
    String? username,
    String? password,
    String? rootPath,
  }) async {
    try {
      // Save server configuration
      await _saveServerConfig({
        'ipAddress': ipAddress,
        'port': port,
        'username': username ?? 'admin',
        'password': password ?? 'admin',
        'rootPath': rootPath ?? '/storage/emulated/0',
      });

      // Start server immediately
      final ftpService = FtpService();
      final result = await ftpService.startServer(
        ipAddress: ipAddress,
        port: port,
        username: username,
        password: password,
        rootPath: rootPath,
      );

      final success = result['success'] == true;
      if (success) {
        // Start periodic check for server monitoring
        _startPeriodicCheck();

        _eventController?.add({
          'type': 'server_started',
          'data': {
            'ipAddress': ipAddress,
            'port': port,
            'timestamp': DateTime.now().toIso8601String(),
          },
        });
      }

      return success;
    } catch (e) {
      print('Error starting background server: $e');
      _eventController?.add({
        'type': 'error',
        'data': {'message': e.toString()},
      });
      return false;
    }
  }

  /// Stop background FTP server
  Future<bool> stopBackgroundServer() async {
    try {
      // Stop periodic check
      _stopPeriodicCheck();

      // Stop server
      final ftpService = FtpService();
      final result = await ftpService.stopServer();
      final success = result['success'] == true;

      if (success) {
        _eventController?.add({
          'type': 'server_stopped',
          'data': {'timestamp': DateTime.now().toIso8601String()},
        });
      }

      return success;
    } catch (e) {
      print('Error stopping background server: $e');
      _eventController?.add({
        'type': 'error',
        'data': {'message': e.toString()},
      });
      return false;
    }
  }

  /// Check if server is running in background
  Future<bool> isServerRunning() async {
    try {
      final ftpService = FtpService();
      return await ftpService.isServerRunning();
    } catch (e) {
      print('Error checking server status: $e');
      return false;
    }
  }

  /// Get server status
  Future<Map<String, dynamic>> getServerStatus() async {
    try {
      final ftpService = FtpService();
      return await ftpService.getServerStatus();
    } catch (e) {
      print('Error getting server status: $e');
      return {'isRunning': false, 'error': e.toString()};
    }
  }

  /// Save server configuration
  Future<void> _saveServerConfig(Map<String, dynamic> config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ftp_server_config', jsonEncode(config));
    } catch (e) {
      print('Error saving server config: $e');
    }
  }

  /// Load server configuration
  Future<Map<String, dynamic>?> getServerConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = prefs.getString('ftp_server_config');
      if (configJson != null) {
        return jsonDecode(configJson);
      }
    } catch (e) {
      print('Error loading server config: $e');
    }
    return null;
  }

  /// Start monitoring server status
  void startMonitoring() {
    _serverStatusSubscription?.cancel();
    _serverStatusSubscription = Stream.periodic(Duration(seconds: 30)).listen((
      _,
    ) async {
      try {
        final status = await getServerStatus();
        _eventController?.add({'type': 'status_update', 'data': status});
      } catch (e) {
        print('Error monitoring server: $e');
      }
    });
  }

  /// Stop monitoring server status
  void stopMonitoring() {
    _serverStatusSubscription?.cancel();
    _serverStatusSubscription = null;
  }

  /// Start periodic check for server status
  void _startPeriodicCheck() {
    _serverStatusSubscription?.cancel();
    _serverStatusSubscription = Stream.periodic(Duration(minutes: 15)).listen((
      _,
    ) async {
      try {
        final ftpService = FtpService();
        final isRunning = await ftpService.isServerRunning();

        if (!isRunning) {
          // Try to restart server
          final config = await getServerConfig();
          if (config != null) {
            print('🔄 Attempting to restart FTP server...');
            final restartResult = await ftpService.startServer(
              ipAddress: config['ipAddress'],
              port: config['port'],
              username: config['username'],
              password: config['password'],
              rootPath: config['rootPath'],
            );
            if (restartResult['success'] == true) {
              print('✅ FTP server restarted successfully');
            } else {
              print(
                '❌ Failed to restart FTP server: ${restartResult['error']}',
              );
            }
          }
        }
      } catch (e) {
        print('Error in periodic check: $e');
      }
    });
  }

  /// Stop periodic check
  void _stopPeriodicCheck() {
    _serverStatusSubscription?.cancel();
    _serverStatusSubscription = null;
  }

  /// Schedule one-time background task (simplified)
  Future<void> scheduleOneTimeTask(String taskName, Duration delay) async {
    try {
      print('📅 Scheduled task: $taskName (delay: ${delay.inSeconds}s)');
      // In a real implementation, this would use Workmanager
      // For now, we'll just log the task
    } catch (e) {
      print('Error scheduling one-time task: $e');
    }
  }

  /// Schedule periodic background task (simplified)
  Future<void> schedulePeriodicTask(String taskName, Duration frequency) async {
    try {
      print(
        '📅 Scheduled periodic task: $taskName (frequency: ${frequency.inMinutes}m)',
      );
      // In a real implementation, this would use Workmanager
      // For now, we'll just log the task
    } catch (e) {
      print('Error scheduling periodic task: $e');
    }
  }

  /// Cancel all background tasks (simplified)
  Future<void> cancelAllTasks() async {
    try {
      print('📅 Cancelled all background tasks');
      // In a real implementation, this would use Workmanager
      // For now, we'll just log the action
    } catch (e) {
      print('Error cancelling tasks: $e');
    }
  }

  /// Dispose resources
  void dispose() {
    stopMonitoring();
    _stopPeriodicCheck();
    _eventController?.close();
    _eventController = null;
  }
}
