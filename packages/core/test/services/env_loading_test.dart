import 'dart:io';

import 'package:env_guard/env_guard.dart';
import 'package:test/test.dart';

Directory _envDir(String contents) {
  final dir = Directory.systemTemp.createTempSync('env_loading_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  File('${dir.path}/.env').writeAsStringSync(contents);
  return dir;
}

final class _ProcessValue implements Enumerable<String> {
  @override
  final String value;

  const _ProcessValue(this.value);
}

void main() {
  group('environment loading', () {
    test('keeps "=" and ":" that appear inside a value', () {
      final dir = _envDir(
        'TOKEN=abc.def=ghi==\n'
        'REDIS_URL=redis://localhost:6379\n',
      );
      final env = Env();

      env.define(
        {'TOKEN': env.string(), 'REDIS_URL': env.string()},
        root: dir,
        includeDartEnv: false,
      );

      expect(env.get<String>('TOKEN'), 'abc.def=ghi==');
      expect(env.get<String>('REDIS_URL'), 'redis://localhost:6379');
    });

    test('a variable set in the process and in the .env file resolves to '
        'the process value', () {
      final processVariable = Platform.environment.entries.firstWhere(
        (entry) =>
            RegExp(r'^\w+$').hasMatch(entry.key) &&
            entry.key != 'DART_ENV' &&
            entry.value.isNotEmpty &&
            !entry.value.contains('{'),
      );
      final dir = _envDir('${processVariable.key}=from-file\n');
      final env = Env();

      env.define({processVariable.key: env.string()}, root: dir);

      expect(env.get<String>(processVariable.key), processVariable.value);
    });

    test('a schema variable missing from the .env file is read from the '
        'process environment', () {
      final processVariable = Platform.environment.entries.firstWhere(
        (entry) =>
            RegExp(r'^\w+$').hasMatch(entry.key) &&
            entry.key != 'DART_ENV' &&
            entry.value.isNotEmpty &&
            !entry.value.contains('{'),
      );
      final dir = _envDir('UNRELATED=1\n');
      final env = Env();

      env.define({processVariable.key: env.string()}, root: dir);

      expect(env.get<String>(processVariable.key), processVariable.value);
    });

    test('a second definition keeps the process values that the first one '
        'validated', () {
      final processVariable = Platform.environment.entries.firstWhere(
        (entry) => entry.key != 'DART_ENV' && entry.value.isNotEmpty,
      );
      final dir = _envDir('OTHER=1\n');
      final expected = _ProcessValue(processVariable.value);
      final schema = Env();
      final env = Env()
        ..define({
          processVariable.key: schema.enumerable([expected]),
        }, root: dir)
        ..define({'OTHER': schema.string()}, root: dir);

      expect(env.get<Object>(processVariable.key), same(expected));
    });
  });
}
