import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

class PasswordSecurityService {
  static final PasswordSecurityService _instance =
      PasswordSecurityService._internal();
  factory PasswordSecurityService() => _instance;
  PasswordSecurityService._internal();

  static const String pbkdf2Prefix = 'pbkdf2_sha256';
  static const int defaultIterations = 100000;
  static const int derivedKeyLengthBytes = 32;

  /// Generate a cryptographically random salt string
  String generateSalt([int length = 16]) {
    final random = Random.secure();
    final values = List<int>.generate(length, (i) => random.nextInt(256));
    return base64UrlEncode(values);
  }

  /// Hash password using PBKDF2-HMAC-SHA256 (RFC 2898) with algorithm metadata.
  /// Stored format: `pbkdf2_sha256$<iterations>$<hex_derived_key>`
  String hashPassword(
    String password,
    String salt, {
    int iterations = defaultIterations,
  }) {
    final keyBytes = _pbkdf2HmacSha256(
      utf8.encode(password),
      utf8.encode(salt),
      iterations,
      derivedKeyLengthBytes,
    );
    return '$pbkdf2Prefix\$$iterations\$${_bytesToHex(keyBytes)}';
  }

  /// Hash password and return both hash and salt
  Map<String, String> hashNewPassword(String password) {
    final salt = generateSalt();
    final hash = hashPassword(password, salt);
    return {'hash': hash, 'salt': salt};
  }

  /// Returns true if the stored hash uses a legacy format and should be upgraded.
  bool needsRehash(String storedHash, String? storedSalt) {
    if (storedSalt == null || storedSalt.isEmpty) return true;
    return !storedHash.startsWith('$pbkdf2Prefix\$');
  }

  /// Verify password against stored hash and salt.
  /// Supports PBKDF2-HMAC-SHA256, legacy salted SHA-256, and legacy plaintext fallback.
  bool verifyPassword(String password, String storedHash, String? storedSalt) {
    if (storedSalt == null || storedSalt.isEmpty) {
      // Legacy plain-text fallback for pre-migration records
      return _constantTimeEquals(
        utf8.encode(password),
        utf8.encode(storedHash),
      );
    }

    if (storedHash.startsWith('$pbkdf2Prefix\$')) {
      final parts = storedHash.split('\$');
      if (parts.length != 3) return false;
      final iterations = int.tryParse(parts[1]);
      if (iterations == null || iterations <= 0) return false;
      final expected = hashPassword(
        password,
        storedSalt,
        iterations: iterations,
      );
      return _constantTimeEquals(
        utf8.encode(expected),
        utf8.encode(storedHash),
      );
    }

    // Legacy single-round salted SHA-256 verification (for transparent migration)
    final legacyBytes = utf8.encode('$storedSalt$password');
    final legacyHash = sha256.convert(legacyBytes).toString();
    return _constantTimeEquals(
      utf8.encode(legacyHash),
      utf8.encode(storedHash),
    );
  }

  Uint8List _pbkdf2HmacSha256(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    final hmac = Hmac(sha256, password);
    const hashLen = 32;
    final numBlocks = (keyLength / hashLen).ceil();
    final output = BytesBuilder();

    for (var blockIndex = 1; blockIndex <= numBlocks; blockIndex++) {
      final blockInput = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..[salt.length] = (blockIndex >> 24) & 0xff
        ..[salt.length + 1] = (blockIndex >> 16) & 0xff
        ..[salt.length + 2] = (blockIndex >> 8) & 0xff
        ..[salt.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      output.add(t);
    }

    return Uint8List.fromList(output.toBytes().sublist(0, keyLength));
  }

  String _bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
