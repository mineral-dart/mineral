import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildMemberRemovePacket implements ChangePacket<void> {
  @override
  PacketType get packetType => PacketType.guildMemberRemove;

  @override
  Set<Event> get events => const {Event.guildMemberRemove};

  final DataStoreContract _dataStore;

  GuildMemberRemovePacket({required DataStoreContract dataStore})
    : _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    void _,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );
    final userId =
        (message.payload['user'] as Map<String, dynamic>)['id'] as Object;
    final user = await _dataStore.user.get(userId, false);

    dispatch<GuildMemberRemoveArgs>(
      event: Event.guildMemberRemove,
      payload: (user: user, guild: guild),
    );
  }
}
