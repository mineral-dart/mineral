import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/pending_waits.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageCreatePacket implements ChangePacket<Map<String, dynamic>?> {
  @override
  PacketType get packetType => PacketType.messageCreate;

  @override
  Set<Event> get events => const {
    Event.guildMessageCreate,
    Event.privateMessageCreate,
  };

  final MarshallerContract _marshaller;
  final PendingWaits _waits;

  MessageCreatePacket({
    required MarshallerContract marshaller,
    required PendingWaits waits,
  }) : _marshaller = marshaller,
       _waits = waits;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic>? payload,
    DispatchEvent dispatch,
  ) async {
    if (payload == null) {
      return;
    }

    final serializedMessage = await _marshaller.serializers.message.serialize(
      payload,
    );

    if (_isWritten(message.payload as Map<String, dynamic>)) {
      _waits.resolve<BaseMessage>(serializedMessage);
    }

    final guildId = Snowflake.nullable(message.payload['guild_id']);
    switch (guildId) {
      case String():
        dispatch<GuildMessageCreateArgs>(
          event: Event.guildMessageCreate,
          payload: (message: serializedMessage as GuildMessage),
        );
      default:
        dispatch<PrivateMessageCreateArgs>(
          event: Event.privateMessageCreate,
          payload: (message: serializedMessage as PrivateMessage),
        );
    }
  }

  /// Whether a member wrote the message: neither a bot, nor Discord to announce
  /// a pin or a new thread.
  bool _isWritten(Map<String, dynamic> payload) {
    final author = payload['author'] as Map<String, dynamic>?;
    return (payload['type'] == MessageType.initial.value ||
            payload['type'] == MessageType.reply.value) &&
        payload['webhook_id'] == null &&
        author?['bot'] != true;
  }
}
