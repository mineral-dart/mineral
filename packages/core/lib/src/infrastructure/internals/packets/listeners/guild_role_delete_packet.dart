import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildRoleDeletePacket
    implements ChangePacket<Map<String, dynamic>?> {
  @override
  PacketType get packetType => PacketType.guildRoleDelete;

  @override
  Set<Event> get events => const {Event.guildRoleDelete};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildRoleDeletePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic>? rawRole,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    final role = rawRole != null
        ? await _marshaller.serializers.role.serialize(rawRole)
        : null;

    dispatch<GuildRoleDeleteArgs>(
      event: Event.guildRoleDelete,
      payload: (guild: guild, role: role),
    );
  }
}
