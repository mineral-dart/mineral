import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageDeleteBulkPacket
    implements ChangePacket<List<Map<String, dynamic>>> {
  @override
  PacketType get packetType => PacketType.messageDeleteBulk;

  @override
  Set<Event> get events => const {Event.guildMessageDeleteBulk};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  MessageDeleteBulkPacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    List<Map<String, dynamic>> rawMessages,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;
    final guildId = Snowflake.nullable(payload['guild_id']);
    if (guildId == null) {
      return;
    }

    final channelId = Snowflake.parse(payload['channel_id']);
    final messageIds = (payload['ids'] as List<dynamic>)
        .map(Snowflake.parse)
        .toList();

    final messages = <Snowflake, Message>{};
    for (final raw in rawMessages) {
      messages[Snowflake.parse(raw['id'])] = await _marshaller
          .serializers
          .message
          .serialize(raw);
    }

    final guild = await _dataStore.guild.get(guildId.value, false);
    final channel = await _dataStore.channel.get(channelId.value, false);
    if (channel is! GuildChannel) {
      return;
    }

    dispatch<GuildMessageDeleteBulkArgs>(
      event: Event.guildMessageDeleteBulk,
      payload: (
        guild: guild,
        channel: channel,
        messageIds: messageIds,
        messages: messages,
      ),
    );
  }
}
