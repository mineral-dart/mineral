import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/container.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_cache/src/noop_logger.dart';
import 'package:mineral_cache/src/providers/redis/redis_commands.dart';
import 'package:mineral_cache/src/providers/redis/redis_env_keys.dart';
import 'package:mineral_cache/src/providers/redis/redis_session.dart';
import 'package:mineral_cache/src/providers/redis/redis_settings.dart';
import 'package:mineral_cache/src/providers/redis/redis_transport.dart';

/// Keeps the cache in Redis, so that it is shared between processes.
///
/// Every key starts with a prefix, and [clear] deletes only those keys: the
/// database can hold the data of other applications.
///
/// [clear] gives the next keys a new generation, `<prefix><generation>:<key>`,
/// so it takes one command whatever the number of keys. The keys of the former
/// generations are no longer read and are deleted in the background. One
/// process may use a given prefix.
/// ```dart
/// ClientBuilder().setCache(RedisProvider.fromEnvironment)
/// ```
final class RedisProvider implements CacheProviderContract {
  late final RedisSession _session;

  /// Where and how the provider connects. The password is not part of it.
  late final RedisSettings settings;

  @override
  CacheConfig config = CacheConfig.defaults();

  LoggerContract? _logger;

  /// The `logger` given to the constructor, else the logger of the client.
  LoggerContract get logger =>
      _logger ??= ioc.resolveOrNull<LoggerContract>() ?? const NoopLogger();

  CacheTtlPolicy get _ttlPolicy => config.ttlPolicy;

  /// Give each bot its own [keyPrefix] when several bots share a database.
  ///
  /// The connection is opened again when it is lost. [transportFactory] makes
  /// the transport of each connection, where [transport] is reused.
  ///
  /// A [keyPrefix] that does not end with `:` gets one, so that `bot1` does not
  /// clear the keys of `bot10`.
  ///
  /// Throws an [ArgumentError] when [keyPrefix] is empty or [db] is negative.
  RedisProvider({
    required String host,
    required int port,
    String? password,
    bool tls = false,
    int db = 0,
    String keyPrefix = 'mineral:',
    LoggerContract? logger,
    RedisTransport? transport,
    RedisTransport Function()? transportFactory,
  }) : _logger = logger {
    if (keyPrefix.isEmpty) {
      throw ArgumentError.value(keyPrefix, 'keyPrefix', 'must not be empty');
    }
    if (db < 0) {
      throw ArgumentError.value(db, 'db', 'must not be negative');
    }

    settings = RedisSettings(
      host,
      port,
      hasPassword: password != null,
      tls: tls,
      db: db,
      keyPrefix: keyPrefix.endsWith(':') ? keyPrefix : '$keyPrefix:',
    );

    _session = RedisSession(
      settings,
      password: password,
      transport: switch (transport) {
        final transport? => () => transport,
        null => transportFactory ?? SocketRedisTransport.new,
      },
      prepare: _restoreGeneration,
    );
  }

  /// `null` until the first [clear]: the keys are then the ones of the versions
  /// without generations.
  String? _generation;

  Future<void> _cleanup = Future.value();

  bool _isDisposed = false;

  String get _generationKey => '${settings.keyPrefix}generation';

  String get _keyStart => switch (_generation) {
    final generation? => '${settings.keyPrefix}$generation:',
    null => settings.keyPrefix,
  };

  String _physicalKey(String key) => '$_keyStart$key';

  String _logicalKey(String physicalKey) =>
      physicalKey.substring(_keyStart.length);

  @override
  String get name => 'RedisProvider';

  @override
  Future<void> init() async {
    try {
      await _session.open();

      _generation = await _session.send(['GET', _generationKey]) as String?;

      final Map<String, dynamic> credentials = {
        'service': 'cache',
        'message': 'redis is connected',
        'payload': {
          'host': settings.host,
          'port': settings.port,
          'tls': settings.tls,
          'db': settings.db,
          'keyPrefix': settings.keyPrefix,
          'password': settings.hasPassword ? 'REDACTED' : 'NO PASSWORD',
        },
      };

      logger.trace(jsonEncode(credentials));
    } on SocketException catch (error) {
      logger.fatal(error);
      throw Exception('$name - ${error.message}');
    }
  }

  Future<void> _restoreGeneration(RedisTransport transport) async {
    if (_generation case final generation?) {
      await transport.send(['SET', _generationKey, generation]);
    }
  }

  @override
  Future<int> length() async {
    var count = 0;
    await for (final page in _scanPages(_keyStart)) {
      count += page.length;
    }
    return count;
  }

  Stream<List<String>> _scanPages(String start) async* {
    final match = escapeGlob(start);
    var cursor = '0';
    do {
      final result = await _session.send([
        'SCAN',
        cursor,
        'MATCH',
        '$match*',
        'COUNT',
        100,
      ]);
      cursor = (result as List)[0].toString();
      yield [for (final key in result[1] as List) key.toString()];
    } while (cursor != '0');
  }

  Future<Set<String>> _scanKeys(String prefix) async {
    final keys = <String>{};
    await for (final page in _scanPages(_physicalKey(prefix))) {
      keys.addAll(page);
    }
    return keys;
  }

  Future<Map<String, dynamic>> _readScanned(String prefix) async {
    final keys = (await _scanKeys(prefix)).toList();
    if (keys.isEmpty) return {};

    final values = await _session.send(['MGET', ...keys]) as List;

    final result = <String, dynamic>{};
    for (var i = 0; i < keys.length; i++) {
      final v = values[i];
      if (v == null) continue;
      result[_logicalKey(keys[i])] = jsonDecode(v as String);
    }
    return result;
  }

  @override
  Future<Map<String, dynamic>> inspect() => _readScanned('');

  @override
  Future<Map<String, dynamic>> whereKeyStartsWith(String prefix) =>
      _readScanned(prefix);

  @override
  Future<Map<String, dynamic>> whereKeyStartsWithOrFail(
    String prefix, {
    Exception Function()? onFail,
  }) async {
    final entries = await whereKeyStartsWith(prefix);

    return entries.isEmpty
        ? onFail != null
              ? throw onFail()
              : throw Exception('No entries found')
        : entries;
  }

  @override
  Future<Map<String, dynamic>?> get(String? key) async {
    final value = await _session.send(['GET', _physicalKey(key ?? '')]);
    return switch (value) {
      String() => jsonDecode(value),
      _ => value,
    };
  }

  @override
  Future<List<Map<String, dynamic>?>> getMany(List<String> keys) async {
    if (keys.isEmpty) return [];
    final values = await _session.send(['MGET', ...keys.map(_physicalKey)]);
    if (values case final List values) {
      return List<Map<String, dynamic>?>.from(
        values.map((e) => e == null ? null : jsonDecode(e as String)).toList(),
      );
    }

    throw Exception('Values are not iterable');
  }

  @override
  Future<Map<String, dynamic>> getOrFail(
    String key, {
    Exception Function()? onFail,
  }) async {
    final value = await get(key);
    if (value == null) {
      if (onFail case Function()) {
        throw onFail!();
      }

      throw Exception('Key $key not found');
    }

    return value;
  }

  @override
  Future<bool> has(String key) async {
    final result = await _session.send(['EXISTS', _physicalKey(key)]);
    return switch (result) {
      0 => false,
      _ => true,
    };
  }

  @override
  Future<void> put<T>(String key, T object, {Duration? ttl}) async {
    final effectiveTtl = ttl ?? _ttlPolicy.ttlFor(key);
    final command = buildSetCommand(
      _physicalKey(key),
      jsonEncode(object),
      effectiveTtl,
    );
    await _session.send(command);
  }

  @override
  Future<void> putMany<T>(Map<String, T> objects, {Duration? ttl}) async {
    // MSET cannot carry an expiration, so when any entry has a TTL we issue
    // one SET … PX per key. Without TTL we keep the single MSET round-trip.
    final keyTtls = {
      for (final key in objects.keys) key: ttl ?? _ttlPolicy.ttlFor(key),
    };
    final hasAnyTtl = keyTtls.values.any((d) => d != null && d > Duration.zero);

    if (!hasAnyTtl) {
      final encoded = {
        for (final entry in objects.entries)
          _physicalKey(entry.key): jsonEncode(entry.value),
      };
      await _session.send(buildMsetCommand(encoded));
      return;
    }

    await Future.wait(
      objects.entries.map(
        (entry) => _session.send(
          buildSetCommand(
            _physicalKey(entry.key),
            jsonEncode(entry.value),
            keyTtls[entry.key],
          ),
        ),
      ),
    );
  }

  @override
  Future<void> remove(String key) async {
    await _session.send(['DEL', _physicalKey(key)]);
  }

  @override
  Future<void> removeMany(List<String> keys) async {
    if (keys.isEmpty) return;
    await _session.send(['DEL', ...keys.map(_physicalKey)]);
  }

  @override
  Future<void> clear() async {
    final generation = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    _generation = generation;
    await _session.send(['SET', _generationKey, generation]);
    _cleanup = _cleanup.then((_) => _deleteFormerGenerations());
  }

  Future<void> _deleteFormerGenerations() async {
    try {
      await for (final page in _scanPages(settings.keyPrefix)) {
        if (_isDisposed) {
          return;
        }
        final former = page.where(
          (key) => key != _generationKey && !key.startsWith(_keyStart),
        );
        if (former.isNotEmpty) {
          await _session.send(['UNLINK', ...former]);
        }
      }
    } on Object catch (error) {
      logger.warn('Old cache keys were not all deleted: $error');
    }
  }

  @override
  Future<bool> getHealth() async {
    try {
      return await _session.send(['PING']) == 'PONG';
    } on Object {
      return false;
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await _cleanup;
    await _session.close();
  }

  /// Reads the variables listed in [RedisEnv]. A [keyPrefix] replaces the one of
  /// the environment.
  ///
  /// When the shards of the bot run in several processes, give each process its
  /// own [keyPrefix]:
  /// ```dart
  /// .setCache((env) => RedisProvider.fromEnvironment(env, keyPrefix: 'bot:0:'))
  /// ```
  factory RedisProvider.fromEnvironment(
    Env env, {
    LoggerContract? logger,
    String? keyPrefix,
  }) {
    RedisEnv.define(env);

    return RedisProvider(
      logger: logger,
      tls: env.get<bool?>(RedisEnv.redisTls) ?? false,
      host: env.get(RedisEnv.redisHost),
      port: env.get<int>(RedisEnv.redisPort),
      password: env.get<String?>(RedisEnv.redisPassword),
      db: env.get<int?>(RedisEnv.redisDb) ?? 0,
      keyPrefix:
          keyPrefix ?? env.get<String?>(RedisEnv.redisKeyPrefix) ?? 'mineral:',
    );
  }
}
