import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageUpdateCacheListener implements CacheListener<CacheChange> {
  final MarshallerContract _marshaller;

  MessageUpdateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.message(
        message.payload['channel_id'] as Object,
        message.payload['id'] as Object,
      ),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.message.normalize(
        message.payload as Map<String, dynamic>,
      ),
    );
  }
}
