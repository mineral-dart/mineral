import 'package:mineral/events.dart';
import 'package:mineral/src/domains/services/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.guildUpdate;

  @override
  Set<Event> get events => const {Event.guildUpdate};

  final MarshallerContract _marshaller;

  GuildUpdatePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final (before: rawServer, after: rawAfter) = change;
    final before = rawServer != null
        ? await _marshaller.serializers.guild.serialize(rawServer)
        : null;

    final after = await _marshaller.serializers.guild.serialize(rawAfter);

    dispatch<GuildUpdateArgs>(
      event: Event.guildUpdate,
      payload: (before: before, after: after),
    );
  }
}
