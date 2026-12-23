import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildMemberUpdateCacheListener
    implements CacheListener<CacheChange> {
  final MarshallerContract _marshaller;

  GuildMemberUpdateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.member(
        message.payload['guild_id'] as Object,
        (message.payload['user'] as Map<String, dynamic>)['id'] as Object,
      ),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.member.normalize(
        message.payload as Map<String, dynamic>,
      ),
    );
  }
}
