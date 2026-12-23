import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildMemberAddPacket implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.guildMemberAdd;

  @override
  Set<Event> get events => const {Event.guildMemberAdd};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildMemberAddPacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> rawMember,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    final member = await _marshaller.serializers.member.serialize(rawMember);

    dispatch<GuildMemberAddArgs>(
      event: Event.guildMemberAdd,
      payload: (member: member, guild: guild),
    );
  }
}
