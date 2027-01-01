import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildStickersUpdatePacket({
  required final MarshallerContract _marshaller,
  required final DataStoreContract _dataStore,
}) implements ChangePacket<List<Map<String, dynamic>>> {
  @override
  PacketType get packetType => PacketType.guildStickersUpdate;

  @override
  Set<Event> get events => const {Event.guildStickersUpdate};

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

    final stickers = await raws.map((raw) async {
      return _marshaller.serializers.sticker.serialize(raw);
    }).wait;

    dispatch<GuildStickersUpdateArgs>(
      event: Event.guildStickersUpdate,
      payload: (
        guild: guild,
        stickers: stickers.asMap().map((_, value) => MapEntry(value.id, value)),
      ),
    );
  }
}
