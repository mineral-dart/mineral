import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ChannelCreateCacheListener
    implements CacheListener<Map<String, dynamic>> {
  final MarshallerContract _marshaller;

  ChannelCreateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<Map<String, dynamic>> update(ShardMessage message) async => _marshaller
      .serializers
      .channels
      .normalize(message.payload as Map<String, dynamic>);
}
