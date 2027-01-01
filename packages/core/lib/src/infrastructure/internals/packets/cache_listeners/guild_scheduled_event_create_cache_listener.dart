import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildScheduledEventCreateCacheListener({
  required final MarshallerContract _marshaller,
}) implements CacheListener<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> update(ShardMessage message) async => _marshaller
      .serializers
      .scheduledEvent
      .normalize(message.payload as Map<String, dynamic>);
}
