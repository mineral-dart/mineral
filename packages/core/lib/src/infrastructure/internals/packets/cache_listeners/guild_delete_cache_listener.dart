import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildDeleteCacheListener
    implements CacheListener<Map<String, dynamic>?>, KeepsState {
  final MarshallerContract _marshaller;

  GuildDeleteCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<Map<String, dynamic>?> update(ShardMessage message) async {
    if (message.payload['unavailable'] == true) {
      return null;
    }

    final guildId = message.payload['id'] as Object;
    _marshaller.serializers.voiceStates.removeGuild(guildId);

    final cacheKey = _marshaller.cacheKey.guild(guildId);
    final raw = await _marshaller.cache?.get(cacheKey);
    await _marshaller.cache.invalidate(cacheKey);

    return raw;
  }
}
