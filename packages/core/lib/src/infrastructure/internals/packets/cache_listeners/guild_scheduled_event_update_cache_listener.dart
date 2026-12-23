import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildScheduledEventUpdateCacheListener
    implements CacheListener<CacheChange> {
  final MarshallerContract _marshaller;

  GuildScheduledEventUpdateCacheListener({
    required MarshallerContract marshaller,
  }) : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.scheduledEvent(
        message.payload['guild_id'] as Object,
        message.payload['id'] as Object,
      ),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.scheduledEvent.normalize(
        message.payload as Map<String, dynamic>,
      ),
    );
  }
}
