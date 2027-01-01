import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildRoleUpdatePacket({
  required final MarshallerContract _marshaller,
  required final DataStoreContract _dataStore,
}) implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.guildRoleUpdate;

  @override
  Set<Event> get events => const {Event.guildRoleUpdate};

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );
    final (before: rawBefore, after: rawRole) = change;
    final before = rawBefore != null
        ? await _marshaller.serializers.role.serialize(rawBefore)
        : null;

    final role = await _marshaller.serializers.role.serialize(rawRole);

    dispatch<GuildRoleUpdateArgs>(
      event: Event.guildRoleUpdate,
      payload: (guild: guild, before: before, after: role),
    );
  }
}
