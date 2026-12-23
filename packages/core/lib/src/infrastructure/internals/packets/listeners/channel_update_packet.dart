import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/guild/channels/guild_channel.dart';
import 'package:mineral/src/api/private/channels/private_channel.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ChannelUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.channelUpdate;

  @override
  Set<Event> get events => const {
    Event.guildChannelUpdate,
    Event.privateChannelUpdate,
  };

  final LoggerContract _logger;
  final MarshallerContract _marshaller;

  ChannelUpdatePacket({
    required LoggerContract logger,
    required MarshallerContract marshaller,
  }) : _logger = logger,
       _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final (before: rawBeforeChannel, after: rawChannel) = change;
    final before = rawBeforeChannel != null
        ? await _marshaller.serializers.channels.serialize(rawBeforeChannel)
        : null;

    final channel = await _marshaller.serializers.channels.serialize(
      rawChannel,
    );

    return switch (channel) {
      GuildChannel() => dispatch<GuildChannelUpdateArgs>(
        event: Event.guildChannelUpdate,
        payload: (before: before as GuildChannel?, after: channel),
      ),
      PrivateChannel() => dispatch<PrivateChannelUpdateArgs>(
        event: Event.privateChannelUpdate,
        payload: (before: before as PrivateChannel?, after: channel),
      ),
      _ => _logger.warn(
        "Unknown channel type: $channel contact Mineral's core team.",
      ),
    };
  }
}
