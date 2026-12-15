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

    test('reads REDIS_DB and REDIS_KEY_PREFIX', () {
      final provider = _fromEnvFile(
        'REDIS_HOST=localhost\nREDIS_PORT=6379\nREDIS_DB=3\nREDIS_KEY_PREFIX=bot:\n',
      );

      expect(provider.settings.db, 3);
      expect(provider.settings.keyPrefix, 'bot:');
    });

    test('defaults to db 0 and the mineral: prefix', () {
      final provider = _fromEnvFile('REDIS_HOST=localhost\nREDIS_PORT=6379\n');

      expect(provider.settings.db, 0);
      expect(provider.settings.keyPrefix, 'mineral:');
    });

    test('still requires REDIS_HOST and REDIS_PORT', () {
      expect(() => _fromEnvFile('REDIS_PASSWORD=secret\n'), throwsA(anything));
    });
  });
}
