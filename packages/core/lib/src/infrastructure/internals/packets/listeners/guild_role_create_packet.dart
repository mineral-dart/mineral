import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildRoleCreatePacket
    implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.guildRoleCreate;

  @override
  Set<Event> get events => const {Event.guildRoleCreate};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildRoleCreatePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> rawRole,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    final role = await _marshaller.serializers.role.serialize(rawRole);
    dispatch<GuildRoleCreateArgs>(
      event: Event.guildRoleCreate,
      payload: (guild: guild, role: role),
    );
  }
}
