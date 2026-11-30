import 'dart:async';
import 'dart:io';

enum LockType { shared, exclusive }

class FileLockEntry {
  final String path;
  final LockType type;
  final String owner;
  final DateTime acquiredAt;
  final Duration timeout;
  int readerCount;

  FileLockEntry({
    required this.path,
    required this.type,
    required this.owner,
    required this.acquiredAt,
    this.timeout = const Duration(minutes: 10),
    this.readerCount = 1,
  });

  bool get isExpired => DateTime.now().difference(acquiredAt) > timeout;
}

/// Centralized In-Memory File Lock Manager for concurrent file operations.
/// Supports Shared Locks (Multiple Reads/Downloads) and Exclusive Locks (Write, Delete, Rename).
class FileLockService {
  static final FileLockService _instance = FileLockService._internal();
  factory FileLockService() => _instance;
  FileLockService._internal() {
    _startPruningTimer();
  }

  // Normalized path -> Lock Entry
  final Map<String, FileLockEntry> _locks = {};
  Timer? _pruneTimer;

  String _normalizePath(String path) {
    var p = path.replaceAll('\\', '/');
    while (p.contains('//')) {
      p = p.replaceAll('//', '/');
    }
    if (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    // Windows case insensitivity handling
    if (Platform.isWindows) {
      p = p.toLowerCase();
    }
    return p;
  }

  void _startPruningTimer() {
    _pruneTimer?.cancel();
    _pruneTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _pruneExpiredLocks();
    });
  }

  void _pruneExpiredLocks() {
    final now = DateTime.now();
    _locks.removeWhere((path, entry) {
      final expired = now.difference(entry.acquiredAt) > entry.timeout;
      if (expired) {
        print('⏰ FileLockService: Automatically pruned expired lock for $path');
      }
      return expired;
    });
  }

  /// Acquire a Shared Lock (for Reading/Downloading).
  /// Allowed if no lock exists, or if existing lock is also shared.
  /// Blocked if an Exclusive Lock (Write/Delete) exists.
  bool acquireSharedLock(
    String path, {
    String owner = 'anonymous',
    Duration timeout = const Duration(minutes: 10),
  }) {
    final normalized = _normalizePath(path);
    _pruneExpiredLocks();

    final existing = _locks[normalized];
    if (existing == null) {
      _locks[normalized] = FileLockEntry(
        path: normalized,
        type: LockType.shared,
        owner: owner,
        acquiredAt: DateTime.now(),
        timeout: timeout,
        readerCount: 1,
      );
      return true;
    }

    if (existing.type == LockType.shared) {
      existing.readerCount++;
      return true;
    }

    // Existing is Exclusive Lock -> Cannot acquire Shared Lock
    return false;
  }

  /// Release a Shared Lock. Decrements reader count, removes lock when count reaches 0.
  bool releaseSharedLock(String path) {
    final normalized = _normalizePath(path);
    final existing = _locks[normalized];
    if (existing == null || existing.type != LockType.shared) {
      return false;
    }

    existing.readerCount--;
    if (existing.readerCount <= 0) {
      _locks.remove(normalized);
    }
    return true;
  }

  /// Acquire an Exclusive Lock (for Uploading, Saving, Renaming, Deleting).
  /// Allowed only if NO locks (Shared or Exclusive) exist on this path.
  bool acquireExclusiveLock(
    String path, {
    String owner = 'anonymous',
    Duration timeout = const Duration(minutes: 10),
  }) {
    final normalized = _normalizePath(path);
    _pruneExpiredLocks();

    final existing = _locks[normalized];
    if (existing != null) {
      // Locked by someone else or another operation
      return false;
    }

    _locks[normalized] = FileLockEntry(
      path: normalized,
      type: LockType.exclusive,
      owner: owner,
      acquiredAt: DateTime.now(),
      timeout: timeout,
    );
    return true;
  }

  /// Release an Exclusive Lock.
  bool releaseExclusiveLock(String path) {
    final normalized = _normalizePath(path);
    final existing = _locks[normalized];
    if (existing == null || existing.type != LockType.exclusive) {
      return false;
    }

    _locks.remove(normalized);
    return true;
  }

  /// Check if a path is currently locked by any operation.
  bool isLocked(String path) {
    final normalized = _normalizePath(path);
    final existing = _locks[normalized];
    if (existing == null) return false;
    if (existing.isExpired) {
      _locks.remove(normalized);
      return false;
    }
    return true;
  }

  /// Check if path is exclusively locked.
  bool isExclusivelyLocked(String path) {
    final normalized = _normalizePath(path);
    final existing = _locks[normalized];
    if (existing == null) return false;
    if (existing.isExpired) {
      _locks.remove(normalized);
      return false;
    }
    return existing.type == LockType.exclusive;
  }

  /// Check if path is shared locked.
  bool isSharedLocked(String path) {
    final normalized = _normalizePath(path);
    final existing = _locks[normalized];
    if (existing == null) return false;
    if (existing.isExpired) {
      _locks.remove(normalized);
      return false;
    }
    return existing.type == LockType.shared;
  }

  /// Get current lock information for diagnostics
  FileLockEntry? getLockInfo(String path) {
    final normalized = _normalizePath(path);
    return _locks[normalized];
  }

  /// Clear all locks (e.g., on server shutdown)
  void clearAllLocks() {
    _locks.clear();
  }

  void dispose() {
    _pruneTimer?.cancel();
    _locks.clear();
  }
}
