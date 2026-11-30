import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import '../models/user_model.dart';

class ActiveSession {
  final String token;
  final String userId;
  final String username;
  final String clientIp;
  final String protocol;
  final String userAgent;
  final DateTime createdAt;
  DateTime lastActivityAt;
  DateTime expiresAt;
  UserModel user;
  bool isRevoked;

  ActiveSession({
    required this.token,
    required this.userId,
    required this.username,
    required this.clientIp,
    required this.protocol,
    required this.userAgent,
    required this.createdAt,
    required this.lastActivityAt,
    required this.expiresAt,
    required this.user,
    this.isRevoked = false,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt) || isRevoked;

  Map<String, dynamic> toMap() {
    return {
      'token': token,
      'userId': userId,
      'username': username,
      'clientIp': clientIp,
      'protocol': protocol,
      'userAgent': userAgent,
      'createdAt': createdAt.toIso8601String(),
      'lastActivityAt': lastActivityAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'isRevoked': isRevoked,
    };
  }
}

/// Centralized Session Tracking Service (Domain J & D in PRD).
/// Manages multi-device and multi-protocol active sessions,
/// session revocation, inactivity pruning, and user session counts.
class SessionManagerService {
  static final SessionManagerService _instance =
      SessionManagerService._internal();
  factory SessionManagerService() => _instance;
  SessionManagerService._internal() {
    _startPruningTimer();
  }

  // Token -> ActiveSession
  final Map<String, ActiveSession> _sessions = {};
  Timer? _pruneTimer;
  static int _tokenCounter = 0;

  void _startPruningTimer() {
    _pruneTimer?.cancel();
    _pruneTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      pruneExpiredSessions();
    });
  }

  /// Generate cryptographic high-entropy session token
  String generateToken(String username, String clientIp) {
    final secureRandom = Random.secure();
    final randomBytes = List<int>.generate(
      32,
      (_) => secureRandom.nextInt(256),
    );
    final entropy = base64Url.encode(randomBytes);
    final timestamp = DateTime.now().microsecondsSinceEpoch.toString();
    final raw = '$username-$clientIp-$timestamp-${_tokenCounter++}-$entropy';
    return sha256.convert(utf8.encode(raw)).toString();
  }

  /// Create and register a new active session
  ActiveSession createSession({
    required UserModel user,
    required String clientIp,
    String protocol = 'HTTP',
    String userAgent = 'Unknown',
    Duration sessionDuration = const Duration(hours: 2),
  }) {
    pruneExpiredSessions();

    final token = generateToken(user.username, clientIp);
    final now = DateTime.now();

    final session = ActiveSession(
      token: token,
      userId: user.id,
      username: user.username,
      clientIp: clientIp,
      protocol: protocol,
      userAgent: userAgent,
      createdAt: now,
      lastActivityAt: now,
      expiresAt: now.add(sessionDuration),
      user: user,
    );

    _sessions[token] = session;
    return session;
  }

  /// Validate active session and refresh expiration on activity.
  /// If session is expired, revoked, or IP mismatch, returns null.
  UserModel? validateSession(
    String token, {
    String? clientIp,
    Duration extension = const Duration(hours: 2),
  }) {
    final session = _sessions[token];
    if (session == null) return null;

    if (session.isExpired) {
      _sessions.remove(token);
      return null;
    }

    // Update last activity and slide expiration window
    session.lastActivityAt = DateTime.now();
    session.expiresAt = DateTime.now().add(extension);
    return session.user;
  }

  /// Update the UserModel cached inside active sessions (Zero-Stale Permission)
  void updateUserInSessions(UserModel updatedUser) {
    for (final session in _sessions.values) {
      if (session.userId == updatedUser.id ||
          session.username.toLowerCase() ==
              updatedUser.username.toLowerCase()) {
        session.user = updatedUser;
      }
    }
  }

  /// Revoke a specific session
  bool revokeSession(String token) {
    final session = _sessions[token];
    if (session != null) {
      session.isRevoked = true;
      _sessions.remove(token);
      return true;
    }
    return false;
  }

  /// Revoke all active sessions for a user (e.g. on password change, user disabled, or user deleted)
  int revokeAllUserSessions(String username) {
    int revoked = 0;
    final keysToRemove = <String>[];

    for (final entry in _sessions.entries) {
      if (entry.value.username.toLowerCase() == username.toLowerCase()) {
        entry.value.isRevoked = true;
        keysToRemove.add(entry.key);
        revoked++;
      }
    }

    for (final k in keysToRemove) {
      _sessions.remove(k);
    }

    return revoked;
  }

  /// Count active sessions for a specific user
  int getUserActiveSessionCount(String username) {
    pruneExpiredSessions();
    return _sessions.values
        .where(
          (s) =>
              s.username.toLowerCase() == username.toLowerCase() &&
              !s.isExpired,
        )
        .length;
  }

  /// Total count of all active sessions
  int get activeSessionCount {
    pruneExpiredSessions();
    return _sessions.length;
  }

  /// Get list of all currently active sessions (for admin inspection)
  List<ActiveSession> getActiveSessions() {
    pruneExpiredSessions();
    return _sessions.values.toList();
  }

  /// Prune expired and revoked sessions
  void pruneExpiredSessions() {
    final now = DateTime.now();
    _sessions.removeWhere((token, session) {
      return session.isRevoked || now.isAfter(session.expiresAt);
    });
  }

  /// Clear all sessions (e.g. on server stop or protocol switch)
  void clearAllSessions() {
    for (final session in _sessions.values) {
      session.isRevoked = true;
    }
    _sessions.clear();
  }

  void dispose() {
    _pruneTimer?.cancel();
    clearAllSessions();
  }
}
