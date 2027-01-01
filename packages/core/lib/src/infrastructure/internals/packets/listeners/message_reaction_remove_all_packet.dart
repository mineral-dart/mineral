import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageReactionRemoveAllPacket({
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => .messageReactionRemoveAll;

  @override
  Set<Event> get events => const {
    .guildMessageReactionRemoveAll,
    .privateMessageReactionRemoveAll,
  };

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final guildId = Snowflake.nullable(message.payload['guild_id']);
    final channelId = Snowflake.parse(message.payload['channel_id']);
    final messageId = Snowflake.parse(message.payload['message_id']);

    if (guildId != null) {
      await _guild(dispatch, guildId, channelId, messageId);
    } else {
      await _private(dispatch, channelId, messageId);
    }
  }

  Future<void> _guild(
    DispatchEvent dispatch,
    Snowflake guildId,
    Snowflake channelId,
    Snowflake messageId,
  ) async {
    final channel = await _dataStore.channel
        .get<GuildTextChannel>(channelId.value)
        .orNotFound('channel', channelId.value);
    final message = await channel.messages.getOrFail(messageId);
    final guild = await _dataStore.guild.getOrFail(guildId.value);

    dispatch<GuildMessageReactionRemoveAllArgs>(
      event: .guildMessageReactionRemoveAll,
      payload: (guild: guild, channel: channel, message: message as Message),
    );
  }

  Future<void> _private(
    DispatchEvent dispatch,
    Snowflake channelId,
    Snowflake messageId,
  ) async {
    final channel = await _dataStore.channel
        .get<PrivateChannel>(channelId.value)
        .orNotFound('channel', channelId.value);
    final message = await channel.messages.getOrFail(messageId);

    dispatch<PrivateMessageReactionRemoveAllArgs>(
      event: .privateMessageReactionRemoveAll,
      payload: (channel: channel, message: message as Message),
    );
  }
}
