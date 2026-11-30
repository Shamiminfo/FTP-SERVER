import 'package:uuid/uuid.dart';

class ActivityLogModel {
  final String id;
  final String username;
  final String action;
  final String? filePath;
  final String protocol; // 'FTP', 'FTPS', 'HTTP', 'HTTPS'
  final String result; // 'success', 'failed', 'denied'
  final String? clientIp;
  final DateTime timestamp;

  ActivityLogModel({
    String? id,
    required this.username,
    required this.action,
    this.filePath,
    required this.protocol,
    required this.result,
    this.clientIp,
    DateTime? timestamp,
  }) : id = id ?? const Uuid().v4(),
       timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'action': action,
      'file_path': filePath,
      'protocol': protocol,
      'result': result,
      'client_ip': clientIp,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ActivityLogModel.fromMap(Map<String, dynamic> map) {
    return ActivityLogModel(
      id: map['id']?.toString() ?? '',
      username: map['username']?.toString() ?? 'anonymous',
      action: map['action']?.toString() ?? 'unknown',
      filePath: map['file_path']?.toString(),
      protocol: map['protocol']?.toString() ?? 'FTP',
      result: map['result']?.toString() ?? 'success',
      clientIp: map['client_ip']?.toString(),
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
