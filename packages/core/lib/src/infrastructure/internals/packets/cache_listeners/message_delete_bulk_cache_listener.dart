import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageDeleteBulkCacheListener
    implements CacheListener<List<Map<String, dynamic>>> {
  final MarshallerContract _marshaller;

  MessageDeleteBulkCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<List<Map<String, dynamic>>> update(ShardMessage message) async {
    final cache = _marshaller.cache;
    if (cache == null) {
      return [];
    }

    final keys = [
      for (final id in message.payload['ids'] as List<dynamic>)
        _marshaller.cacheKey.message(
          message.payload['channel_id'] as Object,
          id as Object,
        ),
    ];
    final raws = [for (final raw in await cache.getMany(keys)) ?raw];
    if (cache.config.invalidationEnabled) {
      await cache.removeMany(keys);
    }

    return raws;
  }
}
