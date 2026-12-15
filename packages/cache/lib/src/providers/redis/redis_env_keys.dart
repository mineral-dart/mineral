import 'package:mineral/api.dart';

final class RedisEnv implements DefineEnvironment {
  static final String redisHost = 'REDIS_HOST';
  static final String redisPort = 'REDIS_PORT';
  static final String redisPassword = 'REDIS_PASSWORD';
  static final String redisTls = 'REDIS_TLS';
  static final String redisDb = 'REDIS_DB';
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
}
