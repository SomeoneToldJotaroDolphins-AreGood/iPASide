import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ipaside/platform/linux_background_refresh_scheduler.dart';
import 'package:ipaside/platform/linux_file_dialog.dart';
import 'package:ipaside/platform/linux_single_instance.dart';
import 'package:ipaside/platform/url_launcher.dart';
import 'package:ipaside/platform/windows_file_dialog.dart';

void main() {
  group('LinuxFileDialog', () {
    test('builds zenity single and multi-file open arguments', () {
      const List<FileDialogFilter> filters = <FileDialogFilter>[
        FileDialogFilter(label: 'iOS apps', spec: '*.ipa'),
        FileDialogFilter(label: 'All files', spec: '*.*'),
      ];

      expect(
        LinuxFileDialog.zenityOpenArgs(
          title: 'Choose an app',
          filters: filters,
        ),
        <String>[
          '--file-selection',
          '--title=Choose an app',
          '--file-filter=iOS apps | *.ipa',
          '--file-filter=All files | *',
        ],
      );

      expect(
        LinuxFileDialog.zenityOpenArgs(
          title: 'Pick apps',
          filters: filters,
          allowMultiple: true,
        ),
        containsAllInOrder(<String>[
          '--file-selection',
          '--title=Pick apps',
          '--multiple',
          '--separator=\n',
        ]),
      );
    });

    test('parses zenity single and newline-separated outputs', () {
      expect(
        LinuxFileDialog.parseZenityOutput(
          '/home/user/Test.ipa\n',
          allowMultiple: false,
        ),
        <String>['/home/user/Test.ipa'],
      );
      expect(
        LinuxFileDialog.parseZenityOutput(
          '/tmp/one.ipa\n/tmp/two.ipa\n\n',
          allowMultiple: true,
        ),
        <String>['/tmp/one.ipa', '/tmp/two.ipa'],
      );
      expect(
        LinuxFileDialog.parseZenityOutput('', allowMultiple: false),
        isEmpty,
      );
    });

    test('dispatches to zenity first, falling back to kdialog', () async {
      final List<(String, List<String>)> calls = <(String, List<String>)>[];
      final List<String> paths = await LinuxFileDialog.open(
        title: 'Choose IPA',
        filters: const <FileDialogFilter>[
          FileDialogFilter(label: 'IPA', spec: '*.ipa'),
        ],
        findExecutable: (String name) => name == 'kdialog' ? '/usr/bin/kdialog' : null,
        runProcess: (String exe, List<String> args) async {
          calls.add((exe, args));
          return ProcessResult(1, 0, '/tmp/app.ipa\n', '');
        },
      );

      expect(paths, <String>['/tmp/app.ipa']);
      expect(calls.single.$1, 'kdialog');
      expect(calls.single.$2.first, '--getopenfilename');
    });

    test('openFolder returns null when cancelled or no dialog tool exists', () async {
      final String? missingTool = await LinuxFileDialog.openFolder(
        title: 'Export',
        findExecutable: (_) => null,
      );
      expect(missingTool, isNull);

      final String? cancelled = await LinuxFileDialog.openFolder(
        title: 'Export',
        findExecutable: (String name) => name == 'zenity' ? '/usr/bin/zenity' : null,
        runProcess: (_, _) async => ProcessResult(1, 1, '', ''),
      );
      expect(cancelled, isNull);
    });
  });

  group('LinuxSingleInstanceGuard', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('ipaside_lock_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('acquires OS lock, blocks another process until disposed', () {
      final String lockPath = '${tempDir.path}/ipaside.lock';
      final LinuxSingleInstanceGuard first =
          LinuxSingleInstanceGuard(lockFilePath: lockPath);

      expect(first.tryAcquire(), isTrue);
      // Re-calling tryAcquire is idempotent for the owner.
      expect(first.tryAcquire(), isTrue);

      // POSIX fcntl(F_SETLK) locks are per-process, so test contention from
      // a child process attempting an exclusive non-blocking lock.
      final ProcessResult blocked = Process.runSync(
        'python3',
        <String>[
          '-c',
          'import fcntl, sys\n'
              'f = open(sys.argv[1], "a+")\n'
              'try:\n'
              '  fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB)\n'
              'except BlockingIOError:\n'
              '  sys.exit(2)\n'
              'sys.exit(0)\n',
          lockPath,
        ],
      );
      expect(blocked.exitCode, 2);

      first.dispose();

      final ProcessResult released = Process.runSync(
        'python3',
        <String>[
          '-c',
          'import fcntl, sys\n'
              'f = open(sys.argv[1], "a+")\n'
              'fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB)\n'
              'sys.exit(0)\n',
          lockPath,
        ],
      );
      expect(released.exitCode, 0);
    });
  });

  group('LinuxBackgroundRefreshScheduler', () {
    late Directory unitDir;

    setUp(() {
      unitDir = Directory.systemTemp.createTempSync('ipaside_systemd_test_');
    });

    tearDown(() {
      if (unitDir.existsSync()) unitDir.deleteSync(recursive: true);
    });

    test('writes service and timer units and enables via systemctl', () async {
      final List<List<String>> calls = <List<String>>[];
      final LinuxBackgroundRefreshScheduler scheduler =
          LinuxBackgroundRefreshScheduler(
        unitDirectory: unitDir.path,
        executablePath: '/opt/iPASide/iPASide.AppImage',
        hasSystemctl: () => true,
        runProcess: (String exe, List<String> args) async {
          expect(exe, 'systemctl');
          calls.add(args);
          return ProcessResult(1, 0, '', '');
        },
      );

      expect(scheduler.isSupported, Platform.isLinux);
      await scheduler.setEnabled(true);

      final File service = File(
        '${unitDir.path}/${LinuxBackgroundRefreshScheduler.serviceName}',
      );
      final File timer = File(
        '${unitDir.path}/${LinuxBackgroundRefreshScheduler.timerName}',
      );
      expect(service.existsSync(), isTrue);
      expect(timer.existsSync(), isTrue);
      expect(
        service.readAsStringSync(),
        contains('ExecStart="/opt/iPASide/iPASide.AppImage" --auto-refresh'),
      );
      expect(timer.readAsStringSync(), contains('Persistent=true'));
      expect(calls, <List<String>>[
        <String>['--user', 'daemon-reload'],
        <String>[
          '--user',
          'enable',
          '--now',
          LinuxBackgroundRefreshScheduler.timerName,
        ],
      ]);

      await scheduler.setEnabled(false);
      expect(service.existsSync(), isFalse);
      expect(timer.existsSync(), isFalse);
    });
  });

  group('url_launcher', () {
    test('rejects non-http schemes before spawning any process', () async {
      bool invoked = false;
      expect(
        await launchWebUrl(
          'file:///etc/passwd',
          launchDetached: (_, _) async => invoked = true,
        ),
        isFalse,
      );
      expect(
        await launchWebUrl(
          'javascript:alert(1)',
          launchDetached: (_, _) async => invoked = true,
        ),
        isFalse,
      );
      expect(invoked, isFalse);
    });

    test('routes https URLs to host launcher', () async {
      late String capturedExe;
      late List<String> capturedArgs;
      final bool ok = await launchWebUrl(
        'https://github.com/SomeoneToldJotaroDolphins-AreGood/iPASide',
        launchDetached: (String exe, List<String> args) async {
          capturedExe = exe;
          capturedArgs = args;
        },
      );

      expect(ok, isTrue);
      if (Platform.isLinux) {
        expect(capturedExe, 'xdg-open');
        expect(
          capturedArgs,
          <String>['https://github.com/SomeoneToldJotaroDolphins-AreGood/iPASide'],
        );
      }
    });
  });
}
