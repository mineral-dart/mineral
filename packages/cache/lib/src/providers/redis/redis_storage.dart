import 'dart:async';
import 'dart:convert';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_cache/src/providers/redis/redis_commands.dart';
import 'package:mineral_cache/src/providers/redis/redis_env_keys.dart';
import 'package:mineral_cache/src/providers/redis/redis_settings.dart';
import 'package:mineral_cache/src/providers/redis/redis_transport.dart';
import 'package:redis/redis.dart' show RedisError;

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
  static const Duration _timeout = Duration(seconds: 10);

  /// Where and how the storage connects.
  final RedisSettings settings;

  final String? _password;

  final RedisTransport Function() _createTransport;

  RedisTransport? _transport;

  Future<void>? _connection;

  bool _isDisposed = false;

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
  }) : _password = password,
       _createTransport = transport,
       settings = RedisSettings(
         host,
         port,
         hasPassword: password != null,
         tls: tls,
         db: db,
         keyPrefix: keyPrefix,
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

  /// Reads the variables listed in [RedisEnv], the same as the cache.
  factory RedisStorage.fromEnvironment(Env env) {
    RedisEnv.define(env);

    return RedisStorage(
      tls: env.get<bool?>(RedisEnv.redisTls) ?? false,
      host: env.get(RedisEnv.redisHost),
      port: env.get<int>(RedisEnv.redisPort),
      password: env.get<String?>(RedisEnv.redisPassword),
      db: env.get<int?>(RedisEnv.redisDb) ?? 0,
      keyPrefix: env.get<String?>(RedisEnv.redisKeyPrefix) ?? 'mineral:',
    );
  }

  String get _key => 'storage:${settings.keyPrefix}';

  @override
  Future<void> init() => _connect();

  @override
  Future<Map<String, dynamic>?> read(String key) async =>
      switch (await _send(['HGET', _key, key])) {
        final String value => _decode(value),
        _ => null,
      };

  @override
  Future<Map<String, Map<String, dynamic>>> readAll(String prefix) async {
    final entries = <String, Map<String, dynamic>>{};
    var cursor = '0';
    do {
      final page =
          await _send([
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
      _send(['HSET', _key, key, jsonEncode(value)]);

  @override
  Future<void> delete(String key) => _send(['HDEL', _key, key]);

  @override
  Future<void> deleteAll(String prefix) async {
    final keys = (await readAll(prefix)).keys;
    if (keys.isNotEmpty) {
      await _send(['HDEL', _key, ...keys]);
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await _transport?.close();
  }

  Map<String, dynamic> _decode(String value) =>
      jsonDecode(value) as Map<String, dynamic>;

  /// Every command of the storage gives the same result when it runs twice, so
  /// one that failed with the connection is sent again.
  Future<dynamic> _send(List<Object?> command) async {
    final transport = _transport;
    if (transport == null || _isDisposed) {
      throw StateError('The storage is not connected');
    }

    try {
      return await transport.send(command).timeout(_timeout);
    } on RedisError {
      rethrow;
    } on Object {
      if (_isDisposed) {
        rethrow;
      }
      if (identical(transport, _transport)) {
        await _connect();
      }
      return _transport!.send(command).timeout(_timeout);
    }
  }

  Future<void> _connect() =>
      _connection ??= _open().whenComplete(() => _connection = null);

  Future<void> _open() async {
    final transport = _createTransport();
    await transport
        .connect(settings.host, settings.port, tls: settings.tls)
        .timeout(_timeout);
    if (_password case final password?) {
      await transport.send(['AUTH', password]);
    }
    if (settings.db != 0) {
      await transport.send(['SELECT', settings.db]);
    }
    _transport = transport;
  }
}
