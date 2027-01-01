import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_cache/src/providers/redis/redis_env_keys.dart';
import 'package:mineral_cache/src/providers/redis/redis_session.dart';
import 'package:mineral_cache/src/providers/redis/redis_settings.dart';
import 'package:mineral_cache/src/providers/redis/redis_transport.dart';

/// Holds the identify limit of Discord across the processes of a bot.
///
/// A process takes the key `identify:<keyPrefix><key>`, which Redis deletes at
/// the end of the window. A process that stops therefore blocks nobody.
/// ```dart
/// ClientBuilder().setShards(
///   total: 4,
///   ids: [0, 1],
///   identifyLimiter: RedisIdentifyLimiter.fromEnvironment,
/// )
/// ```
final class RedisIdentifyLimiter implements IdentifyLimiterContract {
  static const Duration _shortestWait = Duration(milliseconds: 50);

  final RedisSession _session;

  final Duration _window;

  bool _isDisposed = false;

  /// Every process of the bot has the same [keyPrefix]. Give each bot its own
  /// when several bots share a database.
  RedisIdentifyLimiter({
    required String host,
    required int port,
    String? password,
    bool tls = false,
    int db = 0,
    String keyPrefix = 'mineral:',
    Duration window = IdentifyLimiterContract.window,
    RedisTransport Function() transport = SocketRedisTransport.new,
  }) : _window = window,
       _session = RedisSession(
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
       );

  /// Reads the variables listed in [RedisEnv], the same as the cache. A
  /// [keyPrefix] replaces the one of the environment.
  factory RedisIdentifyLimiter.fromEnvironment(Env env, {String? keyPrefix}) {
    RedisEnv.define(env);

    return RedisIdentifyLimiter(
      tls: env.get<bool?>(RedisEnv.redisTls) ?? false,
      host: env.get(RedisEnv.redisHost),
      port: env.get<int>(RedisEnv.redisPort),
      password: env.get<String?>(RedisEnv.redisPassword),
      db: env.get<int?>(RedisEnv.redisDb) ?? 0,
      keyPrefix:
          keyPrefix ?? env.get<String?>(RedisEnv.redisKeyPrefix) ?? 'mineral:',
    );
  }

  /// Where and how the limiter connects.
  RedisSettings get settings => _session.settings;

  @override
  Future<void> init() => _session.open();

  @override
  Future<void> acquire(int key) async {
    final name = 'identify:${settings.keyPrefix}$key';
    final window = _window.inMilliseconds;

    while (!_isDisposed) {
      final taken = await _session.send([
        'SET',
        name,
        1,
        'NX',
        'PX',
        window,
      ], replayable: true);
      if (taken != null) {
        return;
      }

      final left = Duration(
        milliseconds: await _session.send(['PTTL', name]) as int,
      );
      await Future<void>.delayed(left > _shortestWait ? left : _shortestWait);
    }
  }

  @override
  Future<void> dispose() {
    _isDisposed = true;
    return _session.close();
  }
}
