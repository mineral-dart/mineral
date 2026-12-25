import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadDeleteCacheListener
    implements CacheListener<Map<String, dynamic>?> {
  final MarshallerContract _marshaller;

  ThreadDeleteCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<Map<String, dynamic>?> update(ShardMessage message) async {
    final cacheKey = _marshaller.cacheKey.channel(
      message.payload['id'] as Object,
    );
    final raw = await _marshaller.cache?.get(cacheKey);
    await _marshaller.cache.invalidate(cacheKey);

    return raw;
  }
}
