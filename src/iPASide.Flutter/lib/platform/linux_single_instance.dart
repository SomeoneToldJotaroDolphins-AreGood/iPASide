import 'dart:io';

import 'app_paths.dart';
import 'single_instance.dart';

/// Advisory file-lock single-instance guard for Linux (and other POSIX hosts).
///
/// Uses an exclusive `flock`-style lock on `${AppPaths.root}/ipaside.lock`.
/// Unlike a PID file, the OS kernel automatically drops the lock even on
/// `SIGKILL` or crash, so a stale lock can never block the next launch.
class LinuxSingleInstanceGuard implements SingleInstanceGuard {
  LinuxSingleInstanceGuard({String? lockFilePath})
      : _lockFilePath = lockFilePath ??
            '${AppPaths.instance.root}${Platform.pathSeparator}ipaside.lock';

  final String _lockFilePath;
  RandomAccessFile? _handle;
  bool _attempted = false;
  bool _isFirstInstance = false;

  @override
  bool tryAcquire() {
    if (_attempted) return _isFirstInstance;
    _attempted = true;

    try {
      final File file = File(_lockFilePath);
      file.parent.createSync(recursive: true);
      final RandomAccessFile raf = file.openSync(mode: FileMode.write);
      try {
        raf.lockSync(FileLock.exclusive);
      } on FileSystemException {
        raf.closeSync();
        _isFirstInstance = false;
        return false;
      }
      _handle = raf;
      _isFirstInstance = true;
      return true;
    } catch (_) {
      // Never block app startup if the lock file itself cannot be created.
      _isFirstInstance = true;
      return true;
    }
  }

  @override
  void dispose() {
    final RandomAccessFile? raf = _handle;
    if (raf == null) return;
    _handle = null;
    try {
      raf.unlockSync();
    } catch (_) {
      // OS releases the lock on close regardless.
    }
    try {
      raf.closeSync();
    } catch (_) {}
  }
}
