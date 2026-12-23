import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildRoleUpdateCacheListener implements CacheListener<CacheChange> {
  final MarshallerContract _marshaller;

  GuildRoleUpdateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.guildRole(
        message.payload['guild_id'] as Object,
        (message.payload['role'] as Map<String, dynamic>)['id'] as Object,
      ),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.role.normalize({
        ...(message.payload['role'] as Map<String, dynamic>),
        'guild_id': message.payload['guild_id'],
      }),
    );
  }
}
