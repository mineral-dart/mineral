import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class MessagePollVoteRemovePacket({
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => .messagePollVoteRemove;

  @override
  Set<Event> get events => const {.guildPollVoteRemove, .privatePollVoteRemove};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final user = await _dataStore.user
        .get(payload['user_id'] as String)
        .orNotFound('user', payload['user_id'] as String);

    if (payload['guild_id'] != null) {
      await _guild(payload, user, dispatch);
    } else {
      await _private(payload, user, dispatch);
    }
  }

  Future<void> _guild(
    Map<String, dynamic> payload,
    User user,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.getOrFail(
      payload['guild_id'] as String,
    );
    final message = await _dataStore.message
        .get<GuildMessage>(
          payload['channel_id'] as String,
          payload['message_id'] as String,
          guildId: guild.id.value,
        )
        .orNotFound('message', payload['message_id'] as String);
    final answer = await _dataStore.message.getPollVotes(
      guild.id,
      Snowflake.parse(payload['channel_id']),
      message.id,
      payload['answer_id'] as int,
    );

    dispatch<GuildPollVoteRemoveArgs>(
      event: .guildPollVoteRemove,
      payload: (answer: answer, user: user),
    );
  }

  Future<void> _private(
    Map<String, dynamic> payload,
    User user,
    DispatchEvent dispatch,
  ) async {
    final message = await _dataStore.message
        .get(payload['channel_id'] as String, payload['message_id'] as String)
        .orNotFound('message', payload['message_id'] as String);
    final answer = await _dataStore.message.getPollVotes(
      null,
      Snowflake.parse(payload['channel_id']),
      message.id,
      payload['answer_id'] as int,
    );

    dispatch<PrivatePollVoteRemoveArgs>(
      event: .privatePollVoteRemove,
      payload: (answer: answer, user: user),
    );
  }
}
