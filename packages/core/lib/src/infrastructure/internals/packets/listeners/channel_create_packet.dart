import 'package:mineral/contracts.dart';
import 'package:mineral/mineral.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ChannelCreatePacket implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.channelCreate;

  @override
  Set<Event> get events => const {
    Event.guildChannelCreate,
    Event.privateChannelCreate,
  };

  final LoggerContract _logger;
  final MarshallerContract _marshaller;

  ChannelCreatePacket({
    required LoggerContract logger,
    required MarshallerContract marshaller,
  }) : _logger = logger,
       _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> rawChannel,
    DispatchEvent dispatch,
  ) async {
    final channel = await _marshaller.serializers.channels.serialize(
      rawChannel,
    );

    return switch (channel) {
      GuildChannel() => dispatch<GuildChannelCreateArgs>(
        event: Event.guildChannelCreate,
        payload: (channel: channel),
      ),
      PrivateChannel() => dispatch<PrivateChannelCreateArgs>(
        event: Event.privateChannelCreate,
        payload: (channel: channel),
      ),
      _ => _logger.warn(
        "Unknown channel type: $channel contact Mineral's core team.",
      ),
    };
  }
}
