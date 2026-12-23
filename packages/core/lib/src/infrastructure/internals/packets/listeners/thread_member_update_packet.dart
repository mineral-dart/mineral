import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadMemberUpdatePacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.threadMemberUpdate;

  @override
  Set<Event> get events => const {Event.guildThreadMemberUpdate};

  final LoggerContract _logger;
  final DataStoreContract _dataStore;

  ThreadMemberUpdatePacket({
    required LoggerContract logger,
    required DataStoreContract dataStore,
  }) : _logger = logger,
       _dataStore = dataStore;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final threadId = payload['id'];
    final userId = payload['user_id'];

    if (threadId is! String || userId is! String) {
      _logger.warn(
        'THREAD_MEMBER_UPDATE ignored: payload carries no thread id or user id.',
      );
      return;
    }

    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );
    final thread = await _dataStore.channel.get<ThreadChannel>(threadId, false);
    final member = await _dataStore.member.get(guild.id.value, userId, false);

    if (thread == null || member == null) {
      _logger.warn(
        'THREAD_MEMBER_UPDATE ignored: thread $threadId or member $userId '
        'could not be resolved.',
      );
      return;
    }

    dispatch<GuildThreadMemberArgs>(
      event: Event.guildThreadMemberUpdate,
      payload: (thread: thread, guild: guild, member: member),
    );
  }
}
