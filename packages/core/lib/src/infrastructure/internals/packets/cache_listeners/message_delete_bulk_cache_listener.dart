import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageDeleteBulkCacheListener
    implements CacheListener<List<Map<String, dynamic>>> {
  final MarshallerContract _marshaller;

  MessageDeleteBulkCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<List<Map<String, dynamic>>> update(ShardMessage message) async {
    final raws = <Map<String, dynamic>>[];
    for (final id in message.payload['ids'] as List<dynamic>) {
      final cacheKey = _marshaller.cacheKey.message(
        message.payload['channel_id'] as Object,
        id as Object,
      );
      final raw = await _marshaller.cache?.get(cacheKey);
      if (raw != null) {
        raws.add(raw);
      }
      await _marshaller.cache.invalidate(cacheKey);
    }

    return raws;
  }
}
