import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildRoleCreateCacheListener({
  required final MarshallerContract _marshaller,
}) implements CacheListener<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> update(ShardMessage message) async =>
      _marshaller.serializers.role.normalize({
        ...(message.payload['role'] as Map<String, dynamic>),
        'guild_id': message.payload['guild_id'],
      });
}
