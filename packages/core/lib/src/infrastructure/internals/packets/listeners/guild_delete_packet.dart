import 'package:mineral/events.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildDeletePacket implements ChangePacket<Map<String, dynamic>?> {
  @override
  PacketType get packetType => PacketType.guildDelete;

  @override
  Set<Event> get events => const {Event.guildDelete};

  final MarshallerContract _marshaller;

  GuildDeletePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic>? rawServer,
    DispatchEvent dispatch,
  ) async {
    if (message.payload['unavailable'] == true) {
      return;
    }

    final guild = rawServer != null
        ? await _marshaller.serializers.guild.serialize(rawServer)
        : null;

    dispatch<GuildDeleteArgs>(
      event: Event.guildDelete,
      payload: (guild: guild),
    );
  }
}
