import 'dart:io';

import 'package:mineral/src/domains/client/mineral_version.dart';
import 'package:test/test.dart';

void main() {
  test('the version sent to Discord is the version of the package', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();

    expect(pubspec, contains('version: ${readMineralVersion()}'));
  });
}
