import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ChannelDeletePacket({required final MarshallerContract _marshaller})
    implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => .channelDelete;

  @override
  Set<Event> get events => const {.guildChannelDelete, .privateChannelDelete};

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
          event: .guildChannelDelete,
          payload: (channel: channel),
        );
      case PrivateChannel():
        dispatch<PrivateChannelDeleteArgs>(
          event: .privateChannelDelete,
          payload: (channel: channel),
        );
      default:
        break;
    }
  }
}
