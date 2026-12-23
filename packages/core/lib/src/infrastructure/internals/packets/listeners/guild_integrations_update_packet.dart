import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildIntegrationsUpdatePacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.guildIntegrationsUpdate;

  @override
  Set<Event> get events => const {Event.guildIntegrationsUpdate};

  final DataStoreContract _dataStore;

  GuildIntegrationsUpdatePacket({required DataStoreContract dataStore})
    : _dataStore = dataStore;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    dispatch<GuildIntegrationsUpdateArgs>(
      event: Event.guildIntegrationsUpdate,
      payload: (guild: guild),
    );
  }
}
