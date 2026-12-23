import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildMemberRemoveCacheListener implements CacheListener<void> {
  final MarshallerContract _marshaller;

  GuildMemberRemoveCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> update(ShardMessage message) async =>
      _marshaller.cache.invalidate(
        _marshaller.cacheKey.member(
          message.payload['guild_id'] as Object,
          (message.payload['user'] as Map<String, dynamic>)['id'] as Object,
        ),
      );
}
