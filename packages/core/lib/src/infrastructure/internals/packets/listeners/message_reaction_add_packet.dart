import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageReactionAddPacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.messageReactionAdd;

  @override
  Set<Event> get events => const {
    Event.guildMessageReactionAdd,
    Event.privateMessageReactionAdd,
  };

  final MarshallerContract _marshaller;

  MessageReactionAddPacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final raw = await _marshaller.serializers.reaction.normalize(
      message.payload as Map<String, dynamic>,
    );
    final reaction = await _marshaller.serializers.reaction.serialize(raw);

    final guildId = Snowflake.nullable(message.payload['guild_id']);
    switch (guildId) {
      case String():
        dispatch<GuildMessageReactionAddArgs>(
          event: Event.guildMessageReactionAdd,
          payload: (reaction: reaction),
        );
      default:
        dispatch<PrivateMessageReactionAddArgs>(
          event: Event.privateMessageReactionAdd,
          payload: (reaction: reaction),
        );
    }
  }
}
