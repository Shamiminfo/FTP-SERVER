import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ftp_09_14_20225/core/services/password_security_service.dart';
import 'package:ftp_09_14_20225/features/user_management/screens/setup/initial_admin_setup_screen.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';

void main() {
  group('PasswordSecurityService Tests', () {
    final service = PasswordSecurityService();

    test('should hash and verify passwords using PBKDF2-HMAC-SHA256', () {
      const password = 'SecretPassword123!';
      final hashData = service.hashNewPassword(password);

      expect(hashData['hash'], startsWith('pbkdf2_sha256\$100000\$'));
      expect(hashData['salt'], isNotEmpty);
      expect(service.needsRehash(hashData['hash']!, hashData['salt']), isFalse);

      // Verify correct password
      final isValid = service.verifyPassword(
        password,
        hashData['hash']!,
        hashData['salt']!,
      );
      expect(isValid, isTrue);

      // Verify incorrect password
      final isWrongValid = service.verifyPassword(
        'WrongPassword',
        hashData['hash']!,
        hashData['salt']!,
      );
      expect(isWrongValid, isFalse);
    });

    test('should generate unique salts and hashes for identical passwords', () {
      const password = 'SamePassword123!';
      final first = service.hashNewPassword(password);
      final second = service.hashNewPassword(password);

      expect(first['salt'], isNot(equals(second['salt'])));
      expect(first['hash'], isNot(equals(second['hash'])));
    });

    test('should verify legacy SHA-256 hashes and flag them for rehash', () {
      const password = 'LegacyShaPassword';
      const salt = 'legacySaltValue';
      final legacySha256 = sha256
          .convert(utf8.encode('$salt$password'))
          .toString();

      expect(service.verifyPassword(password, legacySha256, salt), isTrue);
      expect(service.verifyPassword('wrong', legacySha256, salt), isFalse);
      expect(service.needsRehash(legacySha256, salt), isTrue);
    });

    test(
      'should support backward compatible plain-text passwords and flag rehash',
      () {
        const plainPassword = 'legacyAdminPassword';

        final isValid = service.verifyPassword(
          plainPassword,
          plainPassword,
          null,
        );
        expect(isValid, isTrue);
        expect(service.needsRehash(plainPassword, null), isTrue);

        final isWrong = service.verifyPassword(
          'incorrect',
          plainPassword,
          null,
        );
        expect(isWrong, isFalse);
      },
    );
  });

  group('InitialAdminSetupScreen Tests', () {
    testWidgets('should validate required fields on first-run setup', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: InitialAdminSetupScreen(onSetupComplete: () {}),
        ),
      );

      expect(find.text('Create Administrator Account'), findsOneWidget);

      final submitBtn = find.text('Create Account & Continue');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Username must be at least 3 characters'),
        findsOneWidget,
      );
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
    });
  });
}
