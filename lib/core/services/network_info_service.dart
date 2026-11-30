import 'dart:io';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkInfoService {
  static final NetworkInfoService _instance = NetworkInfoService._internal();
  factory NetworkInfoService() => _instance;
  NetworkInfoService._internal();

  final NetworkInfo _networkInfo = NetworkInfo();
  final Connectivity _connectivity = Connectivity();

  String? _currentIpAddress;
  String? _currentWifiName;
  List<ConnectivityResult> _currentConnectionType = [ConnectivityResult.none];

  // Getters
  String? get currentIpAddress => _currentIpAddress;
  String? get currentWifiName => _currentWifiName;
  List<ConnectivityResult> get currentConnectionType => _currentConnectionType;

  bool get isConnected =>
      !_currentConnectionType.contains(ConnectivityResult.none);
  bool get isWifiConnected =>
      _currentConnectionType.contains(ConnectivityResult.wifi);
  bool get isMobileConnected =>
      _currentConnectionType.contains(ConnectivityResult.mobile);

  /// Initialize network monitoring
  Future<void> initialize() async {
    await _updateNetworkInfo();
    await _startNetworkMonitoring();
  }

  /// Get current IP address
  Future<String?> getIpAddress() async {
    try {
      // Try to get WiFi IP first
      final wifiIp = await _networkInfo.getWifiIP();
      if (wifiIp != null && wifiIp.isNotEmpty && wifiIp != '0.0.0.0') {
        _currentIpAddress = wifiIp;
        return wifiIp;
      }

      // Fallback to other methods
      final ip = await _getLocalIpAddress();
      if (ip != null && ip.isNotEmpty) {
        _currentIpAddress = ip;
        return ip;
      }

      return null;
    } catch (e) {
      print('Error getting IP address: $e');
      return null;
    }
  }

  /// Get WiFi name
  Future<String?> getWifiName() async {
    try {
      final wifiName = await _networkInfo.getWifiName();
      _currentWifiName = wifiName;
      return wifiName;
    } catch (e) {
      print('Error getting WiFi name: $e');
      return null;
    }
  }

  /// Get connection type
  Future<List<ConnectivityResult>> getConnectionType() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _currentConnectionType = result;
      return result;
    } catch (e) {
      print('Error checking connectivity: $e');
      return [ConnectivityResult.none];
    }
  }

  /// Get local IP address using platform-specific method
  Future<String?> _getLocalIpAddress() async {
    try {
      final interfaces = await NetworkInterface.list();

      // Priority 1: Private LAN / Wi-Fi / Hotspot IPv4 subnets
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
            final ip = addr.address;
            if (ip.startsWith('192.168.') ||
                ip.startsWith('10.') ||
                ip.startsWith('172.')) {
              return ip;
            }
          }
        }
      }

      // Priority 2: Any non-loopback IPv4 address
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
            return addr.address;
          }
        }
      }

      return null;
    } catch (e) {
      print('Error getting local IP: $e');
      return null;
    }
  }

  /// Update network information
  Future<void> _updateNetworkInfo() async {
    await Future.wait([getIpAddress(), getWifiName(), getConnectionType()]);
  }

  /// Start monitoring network changes
  Future<void> _startNetworkMonitoring() async {
    _connectivity.onConnectivityChanged.listen((
      List<ConnectivityResult> result,
    ) {
      _currentConnectionType = result;
      _updateNetworkInfo();
    });
  }

  /// Get formatted network status
  String getNetworkStatusText() {
    if (_currentConnectionType.contains(ConnectivityResult.wifi)) {
      return 'WiFi Connected';
    } else if (_currentConnectionType.contains(ConnectivityResult.mobile)) {
      return 'Mobile Data';
    } else if (_currentConnectionType.contains(ConnectivityResult.ethernet)) {
      return 'Ethernet';
    } else if (_currentConnectionType.contains(ConnectivityResult.vpn)) {
      return 'VPN';
    } else if (_currentConnectionType.contains(ConnectivityResult.bluetooth)) {
      return 'Bluetooth';
    } else if (_currentConnectionType.contains(ConnectivityResult.other)) {
      return 'Other';
    } else {
      return 'No Connection';
    }
  }

  /// Get connection quality indicator
  String getConnectionQuality() {
    if (!isConnected) return 'No Connection';
    if (isWifiConnected) return 'Excellent';
    if (isMobileConnected) return 'Good';
    return 'Unknown';
  }

  /// Check if device is on same network as another IP
  bool isOnSameNetwork(String otherIp) {
    if (_currentIpAddress == null || otherIp.isEmpty) return false;

    try {
      final currentParts = _currentIpAddress!.split('.');
      final otherParts = otherIp.split('.');

      if (currentParts.length != 4 || otherParts.length != 4) return false;

      // Check if first 3 octets are same (same subnet)
      return currentParts[0] == otherParts[0] &&
          currentParts[1] == otherParts[1] &&
          currentParts[2] == otherParts[2];
    } catch (e) {
      return false;
    }
  }

  /// Get FTP server URL
  String getFtpServerUrl({int port = 21}) {
    if (_currentIpAddress == null) return 'Not Available';
    return 'ftp://$_currentIpAddress:$port';
  }

  /// Get HTTP server URL (for iOS fallback)
  String getHttpServerUrl({int port = 8080}) {
    if (_currentIpAddress == null) return 'Not Available';
    return 'http://$_currentIpAddress:$port';
  }
}
