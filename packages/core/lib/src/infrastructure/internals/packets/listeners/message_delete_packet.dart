import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageDeletePacket implements ChangePacket<Map<String, dynamic>?> {
  @override
  PacketType get packetType => PacketType.messageDelete;

  @override
  Set<Event> get events => const {
    Event.guildMessageDelete,
    Event.privateMessageDelete,
  };

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  MessageDeletePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic>? rawMessage,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;
    final messageId = Snowflake.parse(payload['id']);
    final channelId = Snowflake.parse(payload['channel_id']);

    final cachedMessage = rawMessage != null
        ? await _marshaller.serializers.message.serialize(rawMessage)
        : null;

    final guildId = Snowflake.nullable(payload['guild_id']);
    switch (guildId) {
      case Snowflake():
        final guild = await _dataStore.guild.get(guildId.value, false);
        final channel = await _dataStore.channel.get(channelId.value, false);
        if (channel is! GuildChannel) {
          return;
        }
        dispatch<GuildMessageDeleteArgs>(
          event: Event.guildMessageDelete,
          payload: (
            guild: guild,
            channel: channel,
            messageId: messageId,
            message: cachedMessage,
          ),
        );
      default:
        final channel = await _dataStore.channel.get(channelId.value, false);
        if (channel is! PrivateChannel) {
          return;
        }
        dispatch<PrivateMessageDeleteArgs>(
          event: Event.privateMessageDelete,
          payload: (
            channel: channel,
            messageId: messageId,
            message: cachedMessage,
          ),
        );
    }
  }
}
