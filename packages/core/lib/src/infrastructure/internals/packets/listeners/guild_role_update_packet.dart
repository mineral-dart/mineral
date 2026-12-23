import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildRoleUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.guildRoleUpdate;

  @override
  Set<Event> get events => const {Event.guildRoleUpdate};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildRoleUpdatePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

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
