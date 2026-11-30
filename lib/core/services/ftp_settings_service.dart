import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ftp_settings_model.dart';

class FtpSettingsService {
  static const String _settingsKey = 'ftp_settings';

  static final FtpSettingsService _instance = FtpSettingsService._internal();
  factory FtpSettingsService() => _instance;
  FtpSettingsService._internal();

  FtpSettingsModel? _settings;
  FtpSettingsModel get settings => _settings ?? FtpSettingsModel();

  /// Initialize FTP settings service
  Future<void> initialize() async {
    await _loadSettings();
  }

  /// Load settings from storage
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString(_settingsKey);

      if (settingsJson != null) {
        _settings = FtpSettingsModel.fromJson(jsonDecode(settingsJson));
      } else {
        _settings = FtpSettingsModel(); // Default settings
      }
    } catch (e) {
      print('Error loading FTP settings: $e');
      _settings = FtpSettingsModel(); // Fallback to default
    }
  }

  /// Save settings to storage
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(_settings!.toJson()));
    } catch (e) {
      print('Error saving FTP settings: $e');
    }
  }

  /// Update settings
  Future<void> updateSettings(FtpSettingsModel newSettings) async {
    _settings = newSettings;
    await _saveSettings();
  }

  /// Update settings from Map
  Future<void> updateSettingsFromMap(Map<String, dynamic> settingsMap) async {
    if (_settings == null) await _loadSettings();

    final updatedSettings = _settings!.copyWith(
      port: settingsMap['port'],
      rootPath: settingsMap['rootPath'],
      maxConnections: settingsMap['maxConnections'],
      connectionTimeout: settingsMap['connectionTimeout'],
      enablePassiveMode: settingsMap['enablePassiveMode'],
      enableActiveMode: settingsMap['enableActiveMode'],
      enableAuthentication: settingsMap['enableAuthentication'],
      enableBruteForceProtection: settingsMap['enableBruteForceProtection'],
      maxFailedAttempts: settingsMap['maxFailedAttempts'],
      lockoutDuration: settingsMap['lockoutDuration'],
      enableFileFiltering: settingsMap['enableFileFiltering'],
      allowAnonymousAccess: settingsMap['allowAnonymousAccess'],
      enableLogging: settingsMap['enableLogging'],
      logLevel: settingsMap['logLevel'],
      maxLogFiles: settingsMap['maxLogFiles'],
      maxLogSize: settingsMap['maxLogSize'],
    );

    await updateSettings(updatedSettings);
  }

  /// Get settings as Map
  Future<Map<String, dynamic>> getSettings() async {
    if (_settings == null) await _loadSettings();
    return _settings!.toJson();
  }

  /// Reset to default settings
  Future<void> resetToDefault() async {
    _settings = FtpSettingsModel();
    await _saveSettings();
  }

  /// Update specific setting
  Future<void> updateSetting(String key, dynamic value) async {
    if (_settings == null) await _loadSettings();

    final updatedSettings = _settings!.copyWith(
      // Server Configuration
      port: key == 'port' ? value : null,
      rootPath: key == 'rootPath' ? value : null,
      maxConnections: key == 'maxConnections' ? value : null,
      connectionTimeout: key == 'connectionTimeout' ? value : null,
      enablePassiveMode: key == 'enablePassiveMode' ? value : null,
      enableActiveMode: key == 'enableActiveMode' ? value : null,

      // Security Settings
      enableAuthentication: key == 'enableAuthentication' ? value : null,
      enableBruteForceProtection: key == 'enableBruteForceProtection'
          ? value
          : null,
      maxFailedAttempts: key == 'maxFailedAttempts' ? value : null,
      lockoutDuration: key == 'lockoutDuration' ? value : null,
      enableFileFiltering: key == 'enableFileFiltering' ? value : null,
      allowAnonymousAccess: key == 'allowAnonymousAccess' ? value : null,

      // Logging Settings
      enableLogging: key == 'enableLogging' ? value : null,
      logLevel: key == 'logLevel' ? value : null,
      maxLogFiles: key == 'maxLogFiles' ? value : null,
      maxLogSize: key == 'maxLogSize' ? value : null,

      // Advanced Settings
      enableSSL: key == 'enableSSL' ? value : null,
      sslCertificatePath: key == 'sslCertificatePath' ? value : null,
      sslPrivateKeyPath: key == 'sslPrivateKeyPath' ? value : null,
      enableCompression: key == 'enableCompression' ? value : null,
      enableEncryption: key == 'enableEncryption' ? value : null,
      encryptionKey: key == 'encryptionKey' ? value : null,
    );

    await updateSettings(updatedSettings);
  }

  /// Reset to default settings
  Future<void> resetToDefaults() async {
    _settings = FtpSettingsModel();
    await _saveSettings();
  }

  /// Get setting value by key
  dynamic getSetting(String key) {
    switch (key) {
      // Server Configuration
      case 'port':
        return settings.port;
      case 'rootPath':
        return settings.rootPath;
      case 'maxConnections':
        return settings.maxConnections;
      case 'connectionTimeout':
        return settings.connectionTimeout;
      case 'enablePassiveMode':
        return settings.enablePassiveMode;
      case 'enableActiveMode':
        return settings.enableActiveMode;

      // Security Settings
      case 'enableAuthentication':
        return settings.enableAuthentication;
      case 'enableBruteForceProtection':
        return settings.enableBruteForceProtection;
      case 'maxFailedAttempts':
        return settings.maxFailedAttempts;
      case 'lockoutDuration':
        return settings.lockoutDuration;
      case 'enableFileFiltering':
        return settings.enableFileFiltering;
      case 'allowAnonymousAccess':
        return settings.allowAnonymousAccess;

      // File Transfer Settings

      // Logging Settings
      case 'enableLogging':
        return settings.enableLogging;
      case 'logLevel':
        return settings.logLevel;
      case 'maxLogFiles':
        return settings.maxLogFiles;
      case 'maxLogSize':
        return settings.maxLogSize;

      // Advanced Settings
      case 'enableSSL':
        return settings.enableSSL;
      case 'sslCertificatePath':
        return settings.sslCertificatePath;
      case 'sslPrivateKeyPath':
        return settings.sslPrivateKeyPath;
      case 'enableCompression':
        return settings.enableCompression;
      case 'enableEncryption':
        return settings.enableEncryption;
      case 'encryptionKey':
        return settings.encryptionKey;

      default:
        return null;
    }
  }

  /// Validate settings
  List<String> validateSettings(FtpSettingsModel settings) {
    List<String> errors = [];

    // Port validation
    if (settings.port < 1 || settings.port > 65535) {
      errors.add('Port must be between 1 and 65535');
    }

    // Max connections validation
    if (settings.maxConnections < 1 || settings.maxConnections > 100) {
      errors.add('Max connections must be between 1 and 100');
    }

    // Connection timeout validation
    if (settings.connectionTimeout < 5 || settings.connectionTimeout > 300) {
      errors.add('Connection timeout must be between 5 and 300 seconds');
    }

    return errors;
  }
}
