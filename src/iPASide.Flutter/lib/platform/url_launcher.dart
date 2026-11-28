import 'dart:io';

/// Launches an external HTTP/HTTPS URL using the host OS default browser.
///
/// Rejects any non-`http`/`https` scheme so untrusted URLs cannot steer the
/// shell launcher toward local executables or custom schemes.
Future<bool> launchWebUrl(
  String url, {
  Future<void> Function(String executable, List<String> arguments)?
      launchDetached,
}) async {
  final Uri? parsed = Uri.tryParse(url.trim());
  if (parsed == null ||
      !parsed.hasScheme ||
      !(parsed.isScheme('https') || parsed.isScheme('http'))) {
    return false;
  }

  final (String exe, List<String> args) = commandForUrl(parsed.toString());
  final Future<void> Function(String, List<String>) runner =
      launchDetached ?? _defaultLaunch;
  try {
    await runner(exe, args);
    return true;
  } on Object {
    return false;
  }
}

/// Returns the `(executable, arguments)` pair that opens [url] on this OS.
(String, List<String>) commandForUrl(String url) {
  if (Platform.isWindows) {
    return ('cmd', <String>['/c', 'start', '', url]);
  }
  if (Platform.isMacOS) {
    return ('open', <String>[url]);
  }
  return ('xdg-open', <String>[url]);
}

Future<void> _defaultLaunch(String executable, List<String> arguments) async {
  await Process.start(
    executable,
    arguments,
    mode: ProcessStartMode.detached,
  );
}
