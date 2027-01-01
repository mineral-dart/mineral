import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildIntegrationsUpdatePacket({
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => .guildIntegrationsUpdate;

  @override
  Set<Event> get events => const {.guildIntegrationsUpdate};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    dispatch<GuildIntegrationsUpdateArgs>(
      event: .guildIntegrationsUpdate,
      payload: (guild: guild),
    );
  }
}
