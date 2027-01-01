import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildSoundboardSoundDeletePacket({
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => PacketType.guildSoundboardSoundDelete;

  @override
  Set<Event> get events => const {Event.guildSoundboardSoundDelete};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );
    final soundId = Snowflake.parse(payload['sound_id'] as Object);

    dispatch<GuildSoundboardSoundDeleteArgs>(
      event: Event.guildSoundboardSoundDelete,
      payload: (guild: guild, soundId: soundId),
    );
  }
}
