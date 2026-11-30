import 'package:flutter_test/flutter_test.dart';
import 'package:ftp_09_14_20225/core/models/activity_log_model.dart';

void main() {
  group('ActivityLogModel Tests', () {
    test('ActivityLogModel should serialize to and from Map accurately', () {
      final now = DateTime.now();
      final log = ActivityLogModel(
        username: 'alice',
        action: 'upload',
        filePath: '/storage/emulated/0/DCIM/photo.jpg',
        protocol: 'FTPS',
        result: 'success',
        clientIp: '192.168.1.55',
        timestamp: now,
      );

      final map = log.toMap();
      expect(map['username'], 'alice');
      expect(map['action'], 'upload');
      expect(map['file_path'], '/storage/emulated/0/DCIM/photo.jpg');
      expect(map['protocol'], 'FTPS');
      expect(map['result'], 'success');
      expect(map['client_ip'], '192.168.1.55');

      final fromMap = ActivityLogModel.fromMap(map);
      expect(fromMap.username, 'alice');
      expect(fromMap.action, 'upload');
      expect(fromMap.filePath, '/storage/emulated/0/DCIM/photo.jpg');
      expect(fromMap.protocol, 'FTPS');
      expect(fromMap.result, 'success');
      expect(fromMap.clientIp, '192.168.1.55');
    });
  });
}
