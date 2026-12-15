import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral_cache/providers/redis.dart';
import 'package:test/test.dart';

RedisProvider _fromEnvFile(String contents) {
  final dir = Directory.systemTemp.createTempSync('redis_env_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  File('${dir.path}/.env').writeAsStringSync(contents);

  return IOOverrides.runZoned(
    () => RedisProvider.fromEnvironment(Env()),
    getCurrentDirectory: () => dir,
  );
}

void main() {
  group('RedisProvider.fromEnvironment', () {
    test('accepts an environment without REDIS_PASSWORD', () {
      final provider = _fromEnvFile('REDIS_HOST=localhost\nREDIS_PORT=6379\n');

      expect(provider.settings.host, 'localhost');
      expect(provider.settings.port, 6379);
      expect(provider.settings.hasPassword, isFalse);
    });

    test('uses REDIS_PASSWORD when it is set', () {
      final provider = _fromEnvFile(
        'REDIS_HOST=localhost\nREDIS_PORT=6379\nREDIS_PASSWORD=secret\n',
      );

      expect(provider.settings.hasPassword, isTrue);
    });

    test('still requires REDIS_HOST and REDIS_PORT', () {
      expect(() => _fromEnvFile('REDIS_PASSWORD=secret\n'), throwsA(anything));
    });
  });
}
