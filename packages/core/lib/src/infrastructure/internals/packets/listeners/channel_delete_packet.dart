import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ChannelDeletePacket implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.channelDelete;

  @override
  Set<Event> get events => const {
    Event.guildChannelDelete,
    Event.privateChannelDelete,
  };

  final MarshallerContract _marshaller;

  ChannelDeletePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> rawChannel,
    DispatchEvent dispatch,
  ) async {
    final channel = await _marshaller.serializers.channels.serialize(
      rawChannel,
    );

    switch (channel) {
      case GuildChannel():
        dispatch<GuildChannelDeleteArgs>(
          event: Event.guildChannelDelete,
          payload: (channel: channel),
        );
      case PrivateChannel():
        dispatch<PrivateChannelDeleteArgs>(
          event: Event.privateChannelDelete,
          payload: (channel: channel),
        );
      default:
        break;
    }
  }
}
