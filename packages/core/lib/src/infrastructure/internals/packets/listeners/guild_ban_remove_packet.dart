import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildBanRemovePacket implements ChangePacket<void> {
  @override
  PacketType get packetType => PacketType.guildBanRemove;

  @override
  Set<Event> get events => const {Event.guildBanRemove};

  final DataStoreContract _dataStore;

  GuildBanRemovePacket({required DataStoreContract dataStore})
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
    final user = await _dataStore.user.get(
      (message.payload['user'] as Map<String, dynamic>)['id'] as Object,
      false,
    );

    if (user != null) {
      dispatch<GuildBanRemoveArgs>(
        event: Event.guildBanRemove,
        payload: (user: user, guild: guild),
      );
    }
  }
}
