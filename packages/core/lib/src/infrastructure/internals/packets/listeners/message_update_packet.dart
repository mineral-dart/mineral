import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.messageUpdate;

  @override
  Set<Event> get events => const {
    Event.guildMessageUpdate,
    Event.privateMessageUpdate,
  };

  final MarshallerContract _marshaller;

  MessageUpdatePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;
    final (before: rawBefore, after: rawAfter) = change;

    final before = rawBefore != null
        ? await _marshaller.serializers.message.serialize(rawBefore)
        : null;

    final after = await _marshaller.serializers.message.serialize(rawAfter);

    final guildId = Snowflake.nullable(payload['guild_id']);
    switch (guildId) {
      case String():
        dispatch<GuildMessageUpdateArgs>(
          event: Event.guildMessageUpdate,
          payload: (
            before: before as GuildMessage?,
            after: after as GuildMessage,
          ),
        );
      default:
        dispatch<PrivateMessageUpdateArgs>(
          event: Event.privateMessageUpdate,
          payload: (
            before: before as PrivateMessage?,
            after: after as PrivateMessage,
          ),
        );
    }
  }
}
