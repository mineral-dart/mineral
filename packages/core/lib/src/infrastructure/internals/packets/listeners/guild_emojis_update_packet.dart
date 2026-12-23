import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildEmojisUpdatePacket
    implements ChangePacket<List<Map<String, dynamic>>> {
  @override
  PacketType get packetType => PacketType.guildEmojisUpdate;

  @override
  Set<Event> get events => const {Event.guildEmojisUpdate};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildEmojisUpdatePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    List<Map<String, dynamic>> raws,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    final emojis = await raws.map((raw) async {
      return _marshaller.serializers.emojis.serialize(raw);
    }).wait;

    dispatch<GuildEmojisUpdateArgs>(
      event: Event.guildEmojisUpdate,
      payload: (
        emojis: Map.fromEntries(emojis.map((e) => MapEntry(e.id!, e))),
        guild: guild,
      ),
    );
  }
}
