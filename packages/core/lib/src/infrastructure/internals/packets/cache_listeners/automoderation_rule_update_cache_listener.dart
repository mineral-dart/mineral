import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class AutoModerationRuleUpdateCacheListener
    implements CacheListener<CacheChange> {
  final MarshallerContract _marshaller;

  AutoModerationRuleUpdateCacheListener({
    required MarshallerContract marshaller,
  }) : _marshaller = marshaller;

  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.guildRules(
        message.payload['guild_id'] as Object,
        message.payload['id'] as Object,
      ),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.rules.normalize(
        message.payload as Map<String, dynamic>,
      ),
    );
  }
}
