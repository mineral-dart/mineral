import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class UserUpdateCacheListener({
  required final MarshallerContract _marshaller,
}) implements CacheListener<CacheChange> {
  @override
  Future<CacheChange> update(ShardMessage message) async {
    final rawBefore = await _marshaller.cache?.get(
      _marshaller.cacheKey.user(message.payload['id'] as Object),
    );

    return (
      before: rawBefore,
      after: await _marshaller.serializers.user.normalize(
        message.payload as Map<String, dynamic>,
      ),
    );
  }
}
