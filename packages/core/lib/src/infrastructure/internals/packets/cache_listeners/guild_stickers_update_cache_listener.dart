import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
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

    final freshKeys = raws
        .map(
          (raw) => _marshaller.cacheKey.sticker(guildId, raw['id'] as Object),
        )
        .toSet();
    final cachedKeys =
        (await _marshaller.cache?.whereKeyStartsWith(
          '${_marshaller.cacheKey.guild(guildId)}/stickers/',
        ))?.keys.toSet() ??
        const <String>{};
    for (final key in cachedKeys.difference(freshKeys)) {
      await _marshaller.cache.invalidate(key);
    }

    return raws;
  }
}
