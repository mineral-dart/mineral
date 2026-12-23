import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class VoiceStateUpdateCacheListener
    implements CacheListener<CacheChange> {
  final MarshallerContract _marshaller;

  VoiceStateUpdateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async {
    final payload = message.payload as Map<String, dynamic>;
    final guildId = payload['guild_id'] as Object;
    final userId = payload['user_id'] as Object;
    final cacheKey = _marshaller.cacheKey.voiceState(guildId, userId);
    final rawBefore = await _marshaller.cache?.get(cacheKey);

    if (payload['channel_id'] != null) {
      return (
        before: rawBefore,
        after: await _marshaller.serializers.voice.normalize(payload),
      );
    }

    await _marshaller.cache.invalidate(cacheKey);
    await _marshaller.serializers.voiceStateIndex.remove(
      guildId.toString(),
      userId.toString(),
    );

    return (before: rawBefore, after: payload);
  }
}
