import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class SoundboardSoundsPacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.soundboardSounds;

  @override
  Set<Event> get events => const {Event.guildSoundboardSounds};

  final DataStoreContract _dataStore;

  SoundboardSoundsPacket({required DataStoreContract dataStore})
    : _dataStore = dataStore;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );

    final rawSounds = (payload['soundboard_sounds'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final sounds = rawSounds.map(SoundboardSound.fromJson).toList();

    dispatch<GuildSoundboardSoundsArgs>(
      event: Event.guildSoundboardSounds,
      payload: (guild: guild, sounds: sounds),
    );
  }
}
