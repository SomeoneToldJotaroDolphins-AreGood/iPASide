import 'dart:io';

import 'package:flutter/foundation.dart';

import 'background_refresh_scheduler.dart';

/// Process runner signature for unit-testing systemd interactions.
typedef SystemctlRunner = Future<ProcessResult> Function(
  String executable,
  List<String> arguments,
);

/// Executable probe signature.
typedef SystemctlDetector = bool Function();

/// Manages a per-user systemd timer (`ipaside-autorefresh.timer`) that runs
/// `iPASide --auto-refresh` daily around midday, catching up missed runs when
/// the machine was off (`Persistent=true`).
class LinuxBackgroundRefreshScheduler implements BackgroundRefreshScheduler {
  LinuxBackgroundRefreshScheduler({
    String? unitDirectory,
    this.executablePath,
    SystemctlRunner? runProcess,
    SystemctlDetector? hasSystemctl,
  })  : _unitDirectory = unitDirectory ?? _defaultUnitDir(),
        _runProcess = runProcess ?? _defaultRunProcess,
        _hasSystemctl = hasSystemctl ?? _defaultHasSystemctl;

  static const String serviceName = 'ipaside-autorefresh.service';
  static const String timerName = 'ipaside-autorefresh.timer';

  final String _unitDirectory;
  final String? executablePath;
  final SystemctlRunner _runProcess;
  final SystemctlDetector _hasSystemctl;

  static String _defaultUnitDir() {
    final String? xdgConfig = Platform.environment['XDG_CONFIG_HOME'];
    if (xdgConfig != null && xdgConfig.trim().isNotEmpty) {
      return '$xdgConfig/systemd/user';
    }
    final String home = Platform.environment['HOME'] ?? '';
    return '$home/.config/systemd/user';
  }

  static Future<ProcessResult> _defaultRunProcess(
    String executable,
    List<String> arguments,
  ) =>
      Process.run(executable, arguments);

  static bool _defaultHasSystemctl() {
    final String pathEnv = Platform.environment['PATH'] ?? '';
    for (final String dir in pathEnv.split(':')) {
      if (dir.isEmpty) continue;
      if (File('$dir/systemctl').existsSync()) return true;
    }
    return false;
  }

  File get _serviceFile => File('$_unitDirectory/$serviceName');
  File get _timerFile => File('$_unitDirectory/$timerName');

  String get _resolvedExecutable =>
      executablePath ??
      Platform.environment['APPIMAGE'] ??
      Platform.resolvedExecutable;

  @override
  bool get isSupported => Platform.isLinux && _hasSystemctl();

  @override
  Future<bool> isEnabled() async {
    try {
      final ProcessResult result = await _runProcess('systemctl', <String>[
        '--user',
        'is-enabled',
        timerName,
      ]);
      return result.exitCode == 0;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    if (!enabled) {
      await _runProcess('systemctl', <String>[
        '--user',
        'disable',
        '--now',
        timerName,
      ]);
      for (final File unit in <File>[_timerFile, _serviceFile]) {
        try {
          if (unit.existsSync()) unit.deleteSync();
        } on FileSystemException {
          // Best effort cleanup.
        }
      }
      await _runProcess('systemctl', <String>['--user', 'daemon-reload']);
      return;
    }

    final Directory dir = Directory(_unitDirectory);
    await dir.create(recursive: true);
    await _serviceFile.writeAsString(serviceUnit(_resolvedExecutable));
    await _timerFile.writeAsString(timerUnit());

    await _runChecked(<String>['--user', 'daemon-reload']);
    await _runChecked(<String>['--user', 'enable', '--now', timerName]);
  }

  Future<void> _runChecked(List<String> args) async {
    final ProcessResult result = await _runProcess('systemctl', args);
    if (result.exitCode != 0) {
      final String err = result.stderr is String
          ? (result.stderr as String).trim()
          : '';
      throw BackgroundRefreshException(
        'systemctl failed${err.isEmpty ? '' : ': $err'}',
      );
    }
  }

  @visibleForTesting
  static String serviceUnit(String executable) {
    final String escaped = executable
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"');
    return '''[Unit]
Description=iPASide daily background app refresh

[Service]
Type=oneshot
ExecStart="$escaped" --auto-refresh
''';
  }

  @visibleForTesting
  static String timerUnit() => '''[Unit]
Description=Run iPASide auto-refresh daily

[Timer]
OnCalendar=*-*-* 12:00:00
Persistent=true

[Install]
WantedBy=timers.target
''';
}
