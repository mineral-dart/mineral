import 'dart:io';
import 'dart:isolate';

/// Reads the version of the package from its own `pubspec.yaml`.
///
/// Returns `unknown` in a bot compiled with `dart compile exe`, which ships
/// without its packages.
String readMineralVersion() {
  final library = Isolate.resolvePackageUriSync(
    Uri.parse('package:mineral/api.dart'),
  );
  if (library == null) {
    return 'unknown';
  }

  try {
    final pubspec = File.fromUri(
      library.resolve('../pubspec.yaml'),
    ).readAsStringSync();
    final version = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(pubspec);
    return version?.group(1) ?? 'unknown';
  } on FileSystemException {
    return 'unknown';
  }
}
