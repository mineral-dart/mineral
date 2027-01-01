import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildUpdateCacheListener({
  required final MarshallerContract _marshaller,
}) implements CacheListener<CacheChange> {
  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.guild(message.payload['id'] as Object),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.guild.normalize(
        message.payload as Map<String, dynamic>,
      ),
    );
  }
}
