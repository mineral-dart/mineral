import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessageReactionRemoveEmojiPacket({
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => .messageReactionRemoveEmoji;

  @override
  Set<Event> get events => const {
    .guildMessageReactionRemoveEmoji,
    .privateMessageReactionRemoveEmoji,
  };

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final guildId = Snowflake.nullable(message.payload['guild_id']);
    final channelId = Snowflake.parse(message.payload['channel_id']);
    final messageId = Snowflake.parse(message.payload['message_id']);
    final emojiPayload = message.payload['emoji'] as Map<String, dynamic>?;
    final emoji = PartialEmoji(
      Snowflake.nullable(emojiPayload?['id']),
      (emojiPayload?['name'] as String?) ?? '',
      (emojiPayload?['animated'] as bool?) ?? false,
    );

    if (guildId != null) {
      await _guild(dispatch, guildId, channelId, messageId, emoji);
    } else {
      await _private(dispatch, channelId, messageId, emoji);
    }
  }

  Future<void> _guild(
    DispatchEvent dispatch,
    Snowflake guildId,
    Snowflake channelId,
    Snowflake messageId,
    PartialEmoji emoji,
  ) async {
    final channel = await _dataStore.channel
        .get<GuildTextChannel>(channelId.value)
        .orNotFound('channel', channelId.value);
    final message = await channel.messages.getOrFail(messageId);
    final guild = await _dataStore.guild.getOrFail(guildId.value);

    dispatch<GuildMessageReactionRemoveEmojiArgs>(
      event: .guildMessageReactionRemoveEmoji,
      payload: (
        guild: guild,
        channel: channel,
        message: message as Message,
        emoji: emoji,
      ),
    );
  }

  Future<void> _private(
    DispatchEvent dispatch,
    Snowflake channelId,
    Snowflake messageId,
    PartialEmoji emoji,
  ) async {
    final channel = await _dataStore.channel
        .get<PrivateChannel>(channelId.value)
        .orNotFound('channel', channelId.value);
    final message = await channel.messages.getOrFail(messageId);

    dispatch<PrivateMessageReactionRemoveEmojiArgs>(
      event: .privateMessageReactionRemoveEmoji,
      payload: (channel: channel, message: message as Message, emoji: emoji),
    );
  }
}
