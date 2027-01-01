import 'dart:async';
import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_cache/src/providers/redis/redis_commands.dart';
import 'package:mineral_cache/src/providers/redis/redis_env_keys.dart';
import 'package:mineral_cache/src/providers/redis/redis_session.dart';
import 'package:mineral_cache/src/providers/redis/redis_settings.dart';
import 'package:mineral_cache/src/providers/redis/redis_transport.dart';

/// Keeps the storage of the bot in Redis: its scheduled tasks and the settings
/// of its guilds survive the loss of the container.
///
/// The entries are the fields of one hash, `storage:` followed by the key
/// prefix, which the clearing of the cache never deletes. They have no
/// expiration.
///
/// The connection is opened again when it is lost.
/// ```dart
/// ClientBuilder()
///   .setCache(RedisProvider.fromEnvironment)
///   .setStorage(RedisStorage.fromEnvironment)
/// ```
final class RedisStorage implements StorageContract {
  final RedisSession _session;

  /// Where and how the storage connects.
  RedisSettings get settings => _session.settings;

  /// [keyPrefix] can be the prefix of the cache. Give each bot its own when
  /// several bots share a database, or they share their scheduled tasks.
  ///
  /// Throws an [ArgumentError] when [keyPrefix] is empty or [db] is negative,
  /// and when a cache with the same [keyPrefix] would delete the storage.
  RedisStorage({
    required String host,
    required int port,
    String? password,
    bool tls = false,
    int db = 0,
    String keyPrefix = 'mineral:',
    RedisTransport Function() transport = SocketRedisTransport.new,
  }) : _session = RedisSession(
         RedisSettings(
           host,
           port,
           hasPassword: password != null,
           tls: tls,
           db: db,
           keyPrefix: keyPrefix,
         ),
         password: password,
         transport: transport,
       ) {
    if (keyPrefix.isEmpty) {
      throw ArgumentError.value(keyPrefix, 'keyPrefix', 'must not be empty');
    }
    if (_key.startsWith(keyPrefix)) {
      throw ArgumentError.value(
        keyPrefix,
        'keyPrefix',
        'must not be the start of "storage:"',
      );
    }
    if (db < 0) {
      throw ArgumentError.value(db, 'db', 'must not be negative');
    }
  }

  /// Reads the variables listed in [RedisEnv], the same as the cache. A
  /// [keyPrefix] replaces the one of the environment.
  factory RedisStorage.fromEnvironment(Env env, {String? keyPrefix}) {
    RedisEnv.define(env);

    return RedisStorage(
      tls: env.get<bool?>(RedisEnv.redisTls) ?? false,
      host: env.get(RedisEnv.redisHost),
      port: env.get<int>(RedisEnv.redisPort),
      password: env.get<String?>(RedisEnv.redisPassword),
      db: env.get<int?>(RedisEnv.redisDb) ?? 0,
      keyPrefix:
          keyPrefix ?? env.get<String?>(RedisEnv.redisKeyPrefix) ?? 'mineral:',
    );
  }

  String get _key => 'storage:${settings.keyPrefix}';

  @override
  Future<void> init() => _session.open();

  @override
  Future<Map<String, dynamic>?> read(String key) async =>
      switch (await _session.send(['HGET', _key, key])) {
        final String value => _decode(value),
        _ => null,
      };

  @override
  Future<Map<String, Map<String, dynamic>>> readAll(String prefix) async {
    final entries = <String, Map<String, dynamic>>{};
    var cursor = '0';
    do {
      final page =
          await _session.send([
                'HSCAN',
                _key,
                cursor,
                'MATCH',
                '${escapeGlob(prefix)}*',
                'COUNT',
                100,
              ])
              as List;
      cursor = '${page[0]}';
      final fields = page[1] as List;
      for (var i = 0; i < fields.length; i += 2) {
        entries['${fields[i]}'] = _decode(fields[i + 1] as String);
      }
    } while (cursor != '0');
    return entries;
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) =>
      _session.send(['HSET', _key, key, jsonEncode(value)]);

  @override
  Future<void> delete(String key) => _session.send(['HDEL', _key, key]);

  @override
  Future<void> deleteAll(String prefix) async {
    final keys = (await readAll(prefix)).keys;
    if (keys.isNotEmpty) {
      await _session.send(['HDEL', _key, ...keys]);
    }
  }

  @override
  Future<void> dispose() => _session.close();

  Map<String, dynamic> _decode(String value) =>
      jsonDecode(value) as Map<String, dynamic>;
}
