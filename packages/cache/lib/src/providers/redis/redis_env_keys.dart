import 'package:mineral/api.dart';

/// The variables `RedisProvider.fromEnvironment` reads.
final class RedisEnv implements DefineEnvironment {
  /// The host, required.
  static final String redisHost = 'REDIS_HOST';

  /// The port, required.
  static final String redisPort = 'REDIS_PORT';

  /// Sent with `AUTH`. Leave it out for a Redis without a password.
  static final String redisPassword = 'REDIS_PASSWORD';

  /// `true` connects over TLS and checks the certificate. Default: `false`.
  static final String redisTls = 'REDIS_TLS';

  /// The index of the database. Default: `0`.
  static final String redisDb = 'REDIS_DB';

  /// The start of every key. Default: `mineral:`.
  static final String redisKeyPrefix = 'REDIS_KEY_PREFIX';

  @override
  final Map<String, EnvSchema> schema = {
    redisHost: env.string(),
    redisPort: env.number(),
    redisPassword: env.string().optional(),
    redisTls: env.boolean().optional(),
    redisDb: env.number().optional(),
    redisKeyPrefix: env.string().optional(),
  };

  /// Validates the variables once per [env], for the cache and the storage.
  ///
  /// env_guard refuses to validate an absent optional variable twice. The port
  /// is text until it is validated.
  static void define(Env env) {
    if (env.get<Object?>(redisPort) is! num) {
      env.defineOf(RedisEnv.new);
    }
  }
}
