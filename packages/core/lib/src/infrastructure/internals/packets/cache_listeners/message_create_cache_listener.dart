import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageCreateCacheListener
    implements CacheListener<Map<String, dynamic>?> {
  final MarshallerContract _marshaller;

  MessageCreateCacheListener({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<Map<String, dynamic>?> update(ShardMessage message) async {
    if (![
      MessageType.initial.value,
      MessageType.reply.value,
    ].contains(message.payload['type'])) {
      return null;
    }

    return _marshaller.serializers.message.normalize(
      message.payload as Map<String, dynamic>,
    );
  }
}
