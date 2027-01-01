import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadListSyncCacheListener({
  required final MarshallerContract _marshaller,
}) implements CacheListener<List<Map<String, dynamic>>> {
  @override
  Future<List<Map<String, dynamic>>> update(ShardMessage message) async {
    final threads = message.payload['threads'] as List<dynamic>? ?? const [];

    return threads.map((element) async {
      return _marshaller.serializers.channels.normalize(
        element as Map<String, dynamic>,
      );
    }).wait;
  }
}
