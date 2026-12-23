import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/cache/cache_invalidation.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class AutomoderationRuleDeleteCacheListener
    implements CacheListener<Map<String, dynamic>> {
  final MarshallerContract _marshaller;

  AutomoderationRuleDeleteCacheListener({
    required MarshallerContract marshaller,
  }) : _marshaller = marshaller;

  @override
  Future<Map<String, dynamic>> update(ShardMessage message) async {
    final raw = await _marshaller.serializers.rules.normalize(
      message.payload as Map<String, dynamic>,
    );
    await _marshaller.cache.invalidate(
      _marshaller.cacheKey.guildRules(
        message.payload['guild_id'] as Object,
        message.payload['id'] as Object,
      ),
    );

    return raw;
  }
}
