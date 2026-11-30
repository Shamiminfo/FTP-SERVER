import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  /// Check if storage permission is granted
  Future<bool> isStoragePermissionGranted() async {
    if (await Permission.manageExternalStorage.isGranted) {
      return true;
    }

    // For Android 11+ (API 30+)
    if (await Permission.storage.isGranted) {
      return true;
    }

    return false;
  }

  /// Request storage permissions
  Future<bool> requestStoragePermission() async {
    // For Android 11+ (API 30+) - Request manage external storage
    if (await Permission.manageExternalStorage.isDenied) {
      final status = await Permission.manageExternalStorage.request();
      if (status.isGranted) return true;
    }

    // For Android 10 and below - Request storage permission
    if (await Permission.storage.isDenied) {
      final status = await Permission.storage.request();
      if (status.isGranted) return true;
    }

    return false;
  }

  /// Check if network permission is granted
  Future<bool> isNetworkPermissionGranted() async {
    // Network permissions (INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE)
    // are automatically granted by Android, no need to check
    return true;
  }

  /// Request network permissions
  Future<bool> requestNetworkPermission() async {
    // Network permissions are automatically granted, no need to request
    return true;
  }

  /// Check if battery optimization exemption is granted
  Future<bool> isBatteryOptimizationIgnored() async {
    return await Permission.ignoreBatteryOptimizations.isGranted;
  }

  /// Request battery optimization exemption (prevents background killer on OEM devices)
  Future<bool> requestIgnoreBatteryOptimization() async {
    final status = await Permission.ignoreBatteryOptimizations.request();
    return status.isGranted;
  }

  /// Check all required permissions
  Future<Map<String, bool>> checkAllPermissions() async {
    return {
      'storage': await isStoragePermissionGranted(),
      'network': await isNetworkPermissionGranted(),
      'battery': await isBatteryOptimizationIgnored(),
    };
  }

  /// Request all required permissions
  Future<Map<String, bool>> requestAllPermissions() async {
    final results = <String, bool>{};

    results['storage'] = await requestStoragePermission();
    results['network'] = await requestNetworkPermission();
    results['battery'] = await requestIgnoreBatteryOptimization();

    return results;
  }

  /// Open app settings if permissions are permanently denied
  Future<void> openSystemSettings() async {
    await openAppSettings();
  }

  /// Get permission status message
  String getPermissionStatusMessage(Map<String, bool> permissions) {
    if (permissions['storage'] == true && permissions['network'] == true) {
      return 'All permissions granted';
    }

    final missing = <String>[];
    if (permissions['storage'] != true) missing.add('Storage');
    if (permissions['network'] != true) missing.add('Network');

    return 'Missing permissions: ${missing.join(', ')}';
  }
}
