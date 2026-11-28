import 'dart:io';

import 'package:flutter/foundation.dart';

import 'windows_file_dialog.dart';

/// Function signature for invoking an external dialog process.
typedef DialogProcessRunner = Future<ProcessResult> Function(
  String executable,
  List<String> arguments,
);

/// Function signature for locating an executable on `PATH`.
typedef ExecutableFinder = String? Function(String name);

/// Native Linux open/save/folder dialogs backed by `zenity` (GNOME/GTK) with a
/// `kdialog` (KDE Plasma) fallback.
abstract final class LinuxFileDialog {
  static Future<ProcessResult> _defaultRunner(
    String executable,
    List<String> arguments,
  ) =>
      Process.run(executable, arguments);

  static String? _defaultWhich(String name) {
    final String pathEnv = Platform.environment['PATH'] ?? '';
    for (final String dir in pathEnv.split(':')) {
      if (dir.isEmpty) continue;
      final File candidate = File('$dir/$name');
      if (candidate.existsSync()) return candidate.path;
    }
    return null;
  }

  /// Shows a Linux file-open dialog and returns selected paths (empty on cancel).
  static Future<List<String>> open({
    required String title,
    required List<FileDialogFilter> filters,
    bool allowMultiple = false,
    DialogProcessRunner? runProcess,
    ExecutableFinder? findExecutable,
  }) async {
    final ExecutableFinder which = findExecutable ?? _defaultWhich;
    final DialogProcessRunner run = runProcess ?? _defaultRunner;

    if (which('zenity') != null) {
      final ProcessResult result = await run(
        'zenity',
        zenityOpenArgs(
          title: title,
          filters: filters,
          allowMultiple: allowMultiple,
        ),
      );
      if (result.exitCode != 0) return const <String>[];
      return parseZenityOutput(result.stdout.toString(), allowMultiple: allowMultiple);
    }

    if (which('kdialog') != null) {
      final ProcessResult result = await run(
        'kdialog',
        kdialogOpenArgs(
          title: title,
          filters: filters,
          allowMultiple: allowMultiple,
        ),
      );
      if (result.exitCode != 0) return const <String>[];
      return parseKdialogOutput(result.stdout.toString(), allowMultiple: allowMultiple);
    }

    debugPrint('[file dialog] neither zenity nor kdialog found on PATH');
    return const <String>[];
  }

  /// Shows a Linux directory picker and returns the chosen path (null on cancel).
  static Future<String?> openFolder({
    required String title,
    DialogProcessRunner? runProcess,
    ExecutableFinder? findExecutable,
  }) async {
    final ExecutableFinder which = findExecutable ?? _defaultWhich;
    final DialogProcessRunner run = runProcess ?? _defaultRunner;

    if (which('zenity') != null) {
      final ProcessResult result = await run(
        'zenity',
        <String>['--file-selection', '--directory', '--title=$title'],
      );
      if (result.exitCode != 0) return null;
      final String out = result.stdout.toString().trim();
      return out.isEmpty ? null : out;
    }

    if (which('kdialog') != null) {
      final ProcessResult result = await run(
        'kdialog',
        <String>['--getexistingdirectory', Platform.environment['HOME'] ?? '/', '--title', title],
      );
      if (result.exitCode != 0) return null;
      final String out = result.stdout.toString().trim();
      return out.isEmpty ? null : out;
    }

    debugPrint('[file dialog] neither zenity nor kdialog found on PATH');
    return null;
  }

  /// Shows a Linux save-file dialog and returns the chosen path (null on cancel).
  static Future<String?> save({
    required String title,
    required List<FileDialogFilter> filters,
    String? fileName,
    String? defaultExtension,
    DialogProcessRunner? runProcess,
    ExecutableFinder? findExecutable,
  }) async {
    final ExecutableFinder which = findExecutable ?? _defaultWhich;
    final DialogProcessRunner run = runProcess ?? _defaultRunner;

    if (which('zenity') != null) {
      final ProcessResult result = await run(
        'zenity',
        zenitySaveArgs(
          title: title,
          filters: filters,
          fileName: fileName,
        ),
      );
      if (result.exitCode != 0) return null;
      final String raw = result.stdout.toString().trim();
      return _appendDefaultExtension(raw, defaultExtension);
    }

    if (which('kdialog') != null) {
      final ProcessResult result = await run(
        'kdialog',
        kdialogSaveArgs(
          title: title,
          filters: filters,
          fileName: fileName,
        ),
      );
      if (result.exitCode != 0) return null;
      final String raw = result.stdout.toString().trim();
      return _appendDefaultExtension(raw, defaultExtension);
    }

    debugPrint('[file dialog] neither zenity nor kdialog found on PATH');
    return null;
  }

  @visibleForTesting
  static List<String> zenityOpenArgs({
    required String title,
    required List<FileDialogFilter> filters,
    bool allowMultiple = false,
  }) {
    final List<String> args = <String>[
      '--file-selection',
      '--title=$title',
    ];
    if (allowMultiple) {
      args.addAll(<String>['--multiple', '--separator=\n']);
    }
    for (final FileDialogFilter filter in filters) {
      args.add('--file-filter=${_zenityFilter(filter)}');
    }
    return args;
  }

  @visibleForTesting
  static List<String> zenitySaveArgs({
    required String title,
    required List<FileDialogFilter> filters,
    String? fileName,
  }) {
    final List<String> args = <String>[
      '--file-selection',
      '--save',
      '--confirm-overwrite',
      '--title=$title',
    ];
    if (fileName != null && fileName.isNotEmpty) {
      args.add('--filename=$fileName');
    }
    for (final FileDialogFilter filter in filters) {
      args.add('--file-filter=${_zenityFilter(filter)}');
    }
    return args;
  }

  @visibleForTesting
  static List<String> kdialogOpenArgs({
    required String title,
    required List<FileDialogFilter> filters,
    bool allowMultiple = false,
  }) {
    final List<String> args = <String>['--getopenfilename'];
    if (allowMultiple) {
      args.addAll(<String>['--multiple', '--separate-output']);
    }
    args.addAll(<String>[
      Platform.environment['HOME'] ?? '/',
      _kdialogFilters(filters),
      '--title',
      title,
    ]);
    return args;
  }

  @visibleForTesting
  static List<String> kdialogSaveArgs({
    required String title,
    required List<FileDialogFilter> filters,
    String? fileName,
  }) {
    final String start = (fileName != null && fileName.isNotEmpty)
        ? '${Platform.environment['HOME'] ?? ''}/$fileName'
        : (Platform.environment['HOME'] ?? '/');
    return <String>[
      '--getsavefilename',
      start,
      _kdialogFilters(filters),
      '--title',
      title,
    ];
  }

  @visibleForTesting
  static List<String> parseZenityOutput(
    String stdout, {
    required bool allowMultiple,
  }) {
    final String trimmed = stdout.trim();
    if (trimmed.isEmpty) return const <String>[];
    if (!allowMultiple) return <String>[trimmed];
    return trimmed
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList();
  }

  @visibleForTesting
  static List<String> parseKdialogOutput(
    String stdout, {
    required bool allowMultiple,
  }) =>
      parseZenityOutput(stdout, allowMultiple: allowMultiple);

  static String _zenityFilter(FileDialogFilter filter) {
    final String patterns = filter.spec
        .split(';')
        .map((String s) => s.trim() == '*.*' ? '*' : s.trim())
        .where((String s) => s.isNotEmpty)
        .join(' ');
    return '${filter.label} | $patterns';
  }

  static String _kdialogFilters(List<FileDialogFilter> filters) => filters
      .map((FileDialogFilter f) {
        final String patterns = f.spec
            .split(';')
            .map((String s) => s.trim() == '*.*' ? '*' : s.trim())
            .where((String s) => s.isNotEmpty)
            .join(' ');
        return '${f.label} ($patterns)';
      })
      .join('\n');

  static String? _appendDefaultExtension(String path, String? defaultExtension) {
    if (path.isEmpty) return null;
    if (defaultExtension == null || defaultExtension.isEmpty) return path;
    final String fileName = path.split('/').last;
    if (fileName.contains('.')) return path;
    return '$path.$defaultExtension';
  }
}
