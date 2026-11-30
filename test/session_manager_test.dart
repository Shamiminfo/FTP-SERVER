import 'package:flutter_test/flutter_test.dart';
import 'package:ftp_09_14_20225/core/models/user_model.dart';
import 'package:ftp_09_14_20225/core/services/session_manager_service.dart';

void main() {
  group('SessionManagerService Tests', () {
    late SessionManagerService sessionManager;
    final testUser = UserModel(
      id: 'user_1',
      username: 'john_doe',
      email: 'john@example.com',
      password: 'hashed_password',
      permissions: ['Read', 'Write'],
      maxConnections: 5,
      maxFileSize: 100,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    setUp(() {
      sessionManager = SessionManagerService();
      sessionManager.clearAllSessions();
    });

    test('should create, validate, and count user sessions', () {
      expect(sessionManager.activeSessionCount, equals(0));

      final session1 = sessionManager.createSession(
        user: testUser,
        clientIp: '192.168.1.100',
        userAgent: 'Mozilla/5.0',
      );

      expect(session1.token, isNotEmpty);
      expect(sessionManager.activeSessionCount, equals(1));
      expect(sessionManager.getUserActiveSessionCount('john_doe'), equals(1));

      // Validate session
      final validatedUser = sessionManager.validateSession(session1.token);
      expect(validatedUser, isNotNull);
      expect(validatedUser?.username, equals('john_doe'));

      // Create a second session from another device/IP
      final session2 = sessionManager.createSession(
        user: testUser,
        clientIp: '192.168.1.105',
        userAgent: 'Mobile Client',
      );
      expect(sessionManager.getUserActiveSessionCount('john_doe'), equals(2));
      expect(sessionManager.activeSessionCount, equals(2));

      // Revoke single session
      final revoked = sessionManager.revokeSession(session1.token);
      expect(revoked, isTrue);
      expect(sessionManager.getUserActiveSessionCount('john_doe'), equals(1));
      expect(sessionManager.validateSession(session1.token), isNull);
      expect(sessionManager.validateSession(session2.token), isNotNull);

      // Revoke all remaining sessions for user
      final revokedCount = sessionManager.revokeAllUserSessions('john_doe');
      expect(revokedCount, equals(1));
      expect(sessionManager.getUserActiveSessionCount('john_doe'), equals(0));
      expect(sessionManager.activeSessionCount, equals(0));
    });

    test('should reject expired sessions', () {
      final session = sessionManager.createSession(
        user: testUser,
        clientIp: '127.0.0.1',
        sessionDuration: const Duration(milliseconds: 1),
      );

      // Wait for session to expire
      return Future.delayed(const Duration(milliseconds: 10), () {
        final validated = sessionManager.validateSession(session.token);
        expect(validated, isNull);
      });
    });

    test('should update cached user model across all user sessions', () {
      final session = sessionManager.createSession(
        user: testUser,
        clientIp: '127.0.0.1',
      );

      expect(session.user.permissions.contains('Delete'), isFalse);

      final updatedUser = testUser.copyWith(
        permissions: ['Read', 'Write', 'Delete'],
      );
      sessionManager.updateUserInSessions(updatedUser);

      final validated = sessionManager.validateSession(session.token);
      expect(validated?.permissions.contains('Delete'), isTrue);
    });
  });
}
