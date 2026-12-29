import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_cache/providers/memory.dart';
import 'package:mineral_cache/providers/redis.dart';

void main() async {
  final useRedis = const bool.fromEnvironment('REDIS');

  final client = ClientBuilder()
      .setIntent(Intent.allNonPrivileged)
      .setCache(
        // Reads REDIS_HOST and REDIS_PORT.
        useRedis ? RedisProvider.fromEnvironment : MemoryProvider.new,
        config: CacheConfig(
          ttlPolicy: CacheTtlPolicy.defaults().override({
            'users/': const Duration(minutes: 15),
          }),
        ),
      )
      .build();

  await client.init();
}
