import 'package:flutter/material.dart';
import '../services/permission_service.dart';
import '../services/network_info_service.dart';
import '../services/ftp_service.dart';
import '../services/background_service.dart';
import '../services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../generated/l10n/app_localizations.dart';
import '../services/web_server_service.dart';
import '../services/user_management_service.dart';

class ServerProvider extends ChangeNotifier {
  Future<AppLocalizations> _getL10n() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language_code') ?? 'en';
    return lookupAppLocalizations(Locale(langCode));
  }

  bool _isServerRunning = false;
  bool _isLoading = false;
  DateTime? _serverStartTime;
  String? _serverIpAddress;
  String? _wifiName;
  bool _isNetworkConnected = false;
  int _activeConnections = 0;
  List<String> _serverLogs = [];
  bool _isFilteringEnabled = false; // Default: filtering OFF (show all files)
  bool _isSecureMode =
      false; // Standard Mode (FTP+HTTP) vs Secure Mode (FTPS+HTTPS)

  ServerProvider() {
    refreshNetworkInfo();
  }

  bool get isServerRunning => _isServerRunning;
  bool get isLoading => _isLoading;
  DateTime? get serverStartTime => _serverStartTime;
  String? get serverIpAddress => _serverIpAddress;
  String? get wifiName => _wifiName;
  bool get isNetworkConnected => _isNetworkConnected;
  int get activeConnections => _activeConnections;
  List<String> get serverLogs => _serverLogs;
  bool get isFilteringEnabled => _isFilteringEnabled;
  bool get isSecureMode => _isSecureMode;
  int get ftpPort => 2121;
  int get webPort => _isSecureMode ? 8443 : 8080;
  String get ftpUrl =>
      '${_isSecureMode ? "ftps" : "ftp"}://${_serverIpAddress ?? "0.0.0.0"}:$ftpPort';
  String get webUrl =>
      '${_isSecureMode ? "https" : "http"}://${_serverIpAddress ?? "0.0.0.0"}:$webPort';
  int get totalActiveConnections =>
      _activeConnections + WebServerService().activeConnectionCount;

  /// Refresh network info without starting server
  Future<void> refreshNetworkInfo() async {
    try {
      final networkService = NetworkInfoService();
      await networkService.initialize();
      _isNetworkConnected = networkService.isConnected;
      _serverIpAddress = await networkService.getIpAddress();
      _wifiName = await networkService.getWifiName();
      notifyListeners();
    } catch (e) {
      print('Error refreshing network info: $e');
    }
  }

  /// Switch between Standard Mode (FTP+HTTP) and Secure Mode (FTPS+HTTPS)
  /// Returns false if active connections exist and caller hasn't confirmed
  Future<bool> switchMode(bool secure, {bool confirmed = false}) async {
    if (_isSecureMode == secure) return true;
    if (_isServerRunning && !confirmed && totalActiveConnections > 0) {
      return false; // Requires confirmation dialog
    }
    if (_isServerRunning) {
      await stopServer();
      _isSecureMode = secure;
      await startServer();
    } else {
      _isSecureMode = secure;
      notifyListeners();
    }
    return true;
  }

  Future<void> startServer() async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Run heavy operations in background to prevent UI blocking
      await _performServerStartOperations();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow; // Re-throw the exception to be handled by the UI
    }
  }

  /// Perform server start operations in background
  Future<void> _performServerStartOperations() async {
    // Use compute for heavy operations to prevent UI blocking
    await Future.microtask(() async {
      try {
        // Initialize network service
        await NetworkInfoService().initialize();

        // Check network connectivity
        final networkService = NetworkInfoService();
        if (!networkService.isConnected) {
          throw Exception((await _getL10n()).noNetworkConnection);
        }

        // Check storage permission only (network permissions are auto-granted)
        final permissions = await PermissionService().checkAllPermissions();

        // If storage permission is not granted, throw error
        if (!permissions['storage']!) {
          throw Exception((await _getL10n()).storagePermissionRequiredFtp);
        }

        // Get network information
        _serverIpAddress = await networkService.getIpAddress();
        _wifiName = await networkService.getWifiName();
        _isNetworkConnected = networkService.isConnected;

        // Update UI with progress
        _serverLogs = [(await _getL10n()).gettingNetworkInfo];
        notifyListeners();

        if (_serverIpAddress == null) {
          throw Exception((await _getL10n()).ipAddressNotFound);
        }

        // Update UI with progress
        _serverLogs = [(await _getL10n()).startingFtpServer];
        notifyListeners();

        // Start real FTP/FTPS server
        final ftpService = FtpService();
        final activeUsername =
            UserManagementService().currentUser?.username ?? '';
        final result = await ftpService.startServer(
          ipAddress: _serverIpAddress!,
          port: ftpPort, // Use non-privileged port
          username: activeUsername,
          password: '',
          rootPath: '/storage/emulated/0',
          isFtps: _isSecureMode,
        );

        final serverStarted = result['success'] == true;
        if (!serverStarted) {
          throw Exception((await _getL10n()).serverStartFailedPortInUse);
        }

        // Start Web Server (HTTP or HTTPS)
        try {
          await WebServerService().startServer(
            ipAddress: _serverIpAddress!,
            port: webPort,
            secure: _isSecureMode,
          );
        } catch (we) {
          print('Web server start error: $we');
        }

        _isServerRunning = true;
        _serverStartTime = DateTime.now();
        _activeConnections = 0;
        _serverLogs = [
          (await _getL10n()).serverPairStarted(
            _isSecureMode ? 'FTPS & HTTPS (Secure)' : 'FTP & HTTP (Standard)',
          ),
        ];
        _isLoading = false;
        notifyListeners();

        // Show notification in background
        NotificationService().showServerStartedNotification(
          ipAddress: _serverIpAddress!,
          port: 2121,
        );

        // Start background monitoring in background
        BackgroundService().startBackgroundServer(
          ipAddress: _serverIpAddress!,
          port: 2121,
        );

        // Start monitoring server status
        _startServerMonitoring();
      } catch (e) {
        _isLoading = false;
        notifyListeners();
        rethrow;
      }
    });
  }

  Future<void> stopServer() async {
    if (_isLoading) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Run stop operations in background to prevent UI blocking
      await _performServerStopOperations();
    } catch (e) {
      print('Error stopping FTP server: $e');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  /// Perform server stop operations in background
  Future<void> _performServerStopOperations() async {
    // Use microtask for better performance
    await Future.microtask(() async {
      try {
        // Stop real FTP server
        final ftpService = FtpService();
        final result = await ftpService.stopServer();
        final serverStopped = result['success'] == true;

        if (!serverStopped) {
          print('Warning: Failed to stop FTP server properly');
        }

        // Stop Web Server
        try {
          await WebServerService().stopServer();
        } catch (we) {
          print('Web server stop error: $we');
        }

        _isServerRunning = false;
        _serverStartTime = null;
        _activeConnections = 0;
        _serverLogs = [(await _getL10n()).serverPairStopped];
        _isLoading = false;
        await refreshNetworkInfo();
        notifyListeners();

        // Show notification in background
        NotificationService().showServerStoppedNotification();

        // Stop background monitoring in background
        BackgroundService().stopBackgroundServer();
      } catch (e) {
        _isLoading = false;
        notifyListeners();
        rethrow;
      }
    });
  }

  Future<void> toggleServer() async {
    if (_isServerRunning) {
      await stopServer();
    } else {
      await startServer();
    }
  }

  /// Start monitoring server status with optimized performance
  void _startServerMonitoring() {
    if (!_isServerRunning) return;

    // Monitor server status every 10 seconds (reduced frequency for better performance)
    Future.delayed(const Duration(seconds: 10), () {
      if (_isServerRunning) {
        _updateServerStatusOptimized();
        _startServerMonitoring(); // Continue monitoring
      }
    });
  }

  /// Update server status with optimized performance
  Future<void> _updateServerStatusOptimized() async {
    try {
      // Run status update in background to prevent UI blocking
      await Future.microtask(() async {
        final ftpService = FtpService();
        final connections = await ftpService.getActiveConnections();
        final logs = await ftpService.getServerLogs();

        _activeConnections = connections;
        _serverLogs = logs;

        // Check if server is still running
        final isRunning = await ftpService.isServerRunning();
        if (!isRunning && _isServerRunning) {
          // Server stopped unexpectedly
          _isServerRunning = false;
          _serverStartTime = null;
          _activeConnections = 0;
          _serverLogs.add('FTP Server stopped unexpectedly');
        }

        notifyListeners();
      });
    } catch (e) {
      print('Error updating server status: $e');
    }
  }

  /// Refresh server status manually with optimized performance
  Future<void> refreshServerStatus() async {
    if (_isServerRunning) {
      await _updateServerStatusOptimized();
    }
  }

  /// Toggle file filtering
  Future<void> toggleFiltering() async {
    if (!_isServerRunning) {
      throw Exception('সার্ভার চলমান নেই। দয়া করে প্রথমে সার্ভার শুরু করুন।');
    }

    try {
      final ftpService = FtpService();
      _isFilteringEnabled = !_isFilteringEnabled;
      await ftpService.setFilteringEnabled(_isFilteringEnabled);

      _serverLogs.add(
        'File filtering ${_isFilteringEnabled ? 'enabled' : 'disabled'}',
      );
      notifyListeners();
    } catch (e) {
      // Revert the change if failed
      _isFilteringEnabled = !_isFilteringEnabled;
      notifyListeners();
      throw Exception('ফিল্টারিং সেটিং পরিবর্তন করতে ব্যর্থ: $e');
    }
  }

  /// Set file filtering
  Future<void> setFilteringEnabled(bool enabled) async {
    if (!_isServerRunning) {
      throw Exception('সার্ভার চলমান নেই। দয়া করে প্রথমে সার্ভার শুরু করুন।');
    }

    if (_isFilteringEnabled == enabled) return;

    try {
      final ftpService = FtpService();
      _isFilteringEnabled = enabled;
      await ftpService.setFilteringEnabled(enabled);

      _serverLogs.add('File filtering ${enabled ? 'enabled' : 'disabled'}');
      notifyListeners();
    } catch (e) {
      // Revert the change if failed
      _isFilteringEnabled = !enabled;
      notifyListeners();
      throw Exception('ফিল্টারিং সেটিং পরিবর্তন করতে ব্যর্থ: $e');
    }
  }
}
