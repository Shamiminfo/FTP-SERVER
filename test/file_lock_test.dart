import 'package:flutter_test/flutter_test.dart';
import 'package:ftp_09_14_20225/core/services/file_lock_service.dart';

void main() {
  group('FileLockService Tests', () {
    late FileLockService lockService;

    setUp(() {
      lockService = FileLockService();
      lockService.clearAllLocks();
    });

    tearDown(() {
      lockService.clearAllLocks();
    });

    test('should allow multiple shared locks on the same file', () {
      const path = '/storage/emulated/0/document.pdf';

      final user1Acquired = lockService.acquireSharedLock(path, owner: 'user1');
      expect(user1Acquired, isTrue);

      final user2Acquired = lockService.acquireSharedLock(path, owner: 'user2');
      expect(user2Acquired, isTrue);

      expect(lockService.isLocked(path), isTrue);
      expect(lockService.isSharedLocked(path), isTrue);
      expect(lockService.isExclusivelyLocked(path), isFalse);

      final lockInfo = lockService.getLockInfo(path);
      expect(lockInfo?.readerCount, equals(2));

      // Releasing 1 shared lock leaves the lock active for user2
      lockService.releaseSharedLock(path);
      expect(lockService.isLocked(path), isTrue);
      expect(lockService.getLockInfo(path)?.readerCount, equals(1));

      // Releasing last shared lock removes the lock completely
      lockService.releaseSharedLock(path);
      expect(lockService.isLocked(path), isFalse);
    });

    test('should block exclusive lock when shared lock is held', () {
      const path = '/storage/emulated/0/video.mp4';

      final readAcquired = lockService.acquireSharedLock(
        path,
        owner: 'downloader',
      );
      expect(readAcquired, isTrue);

      // Attempt to delete/write while downloading
      final deleteAcquired = lockService.acquireExclusiveLock(
        path,
        owner: 'deleter',
      );
      expect(deleteAcquired, isFalse);

      // Once downloader finishes, exclusive lock can be acquired
      lockService.releaseSharedLock(path);
      final deleteAfterAcquired = lockService.acquireExclusiveLock(
        path,
        owner: 'deleter',
      );
      expect(deleteAfterAcquired, isTrue);
      expect(lockService.isExclusivelyLocked(path), isTrue);
    });

    test(
      'should block shared and exclusive locks when exclusive lock is held',
      () {
        const path = '/storage/emulated/0/upload.iso';

        final writeAcquired = lockService.acquireExclusiveLock(
          path,
          owner: 'uploader',
        );
        expect(writeAcquired, isTrue);

        // Attempt second upload
        final secondWriteAcquired = lockService.acquireExclusiveLock(
          path,
          owner: 'uploader2',
        );
        expect(secondWriteAcquired, isFalse);

        // Attempt download while upload in progress
        final readAcquired = lockService.acquireSharedLock(
          path,
          owner: 'reader',
        );
        expect(readAcquired, isFalse);

        // Release exclusive lock
        lockService.releaseExclusiveLock(path);
        expect(lockService.isLocked(path), isFalse);

        // Now reader can read
        final readAfterAcquired = lockService.acquireSharedLock(
          path,
          owner: 'reader',
        );
        expect(readAfterAcquired, isTrue);
      },
    );

    test('should correctly normalize paths across slashes and casing', () {
      final p1 = '/storage/emulated/0/Test/file.txt';
      final p2 = '/storage/emulated/0/test/file.txt';

      expect(lockService.acquireExclusiveLock(p1, owner: 'u1'), isTrue);
      // Normalized matching should prevent locking p2
      expect(lockService.acquireExclusiveLock(p2, owner: 'u2'), isFalse);
    });
  });
}
