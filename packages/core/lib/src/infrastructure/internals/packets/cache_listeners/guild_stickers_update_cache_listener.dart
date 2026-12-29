import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_collection.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildStickersUpdateCacheListener
    implements CacheListener<List<Map<String, dynamic>>> {
  final MarshallerContract _marshaller;

  GuildStickersUpdateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<List<Map<String, dynamic>>> update(ShardMessage message) async {
    final guildId = message.payload['guild_id'] as Object;
    final raws =
        await List.from(message.payload['stickers'] as Iterable<dynamic>).map((
          element,
        ) async {
          return _marshaller.serializers.sticker.normalize({
            ...(element as Map<String, dynamic>),
            'guild_id': guildId,
          });
        }).wait;

    final cacheKey = _marshaller.cacheKey;
    await _marshaller.cache.putIndex(
      cacheKey.stickerIndex(guildId),
      raws.map((raw) => cacheKey.sticker(guildId, raw['id'] as Object)),
    );

    return raws;
  }
}
