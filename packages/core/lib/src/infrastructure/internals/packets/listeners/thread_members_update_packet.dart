import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadMembersUpdatePacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.threadMembersUpdate;

  @override
  Set<Event> get events => const {
    Event.guildThreadMemberAdd,
    Event.guildThreadMemberRemove,
  };

  final LoggerContract _logger;
  final DataStoreContract _dataStore;

  ThreadMembersUpdatePacket({
    required LoggerContract logger,
    required DataStoreContract dataStore,
  }) : _logger = logger,
       _dataStore = dataStore;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final added = payload['added_members'] as List<dynamic>? ?? const [];
    final removed = payload['removed_member_ids'] as List<dynamic>? ?? const [];

    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );
    final thread = await _dataStore.channel.get<ThreadChannel>(
      payload['id'] as Object,
      false,
    );
    if (thread == null) {
      _logger.warn(
        'THREAD_MEMBERS_UPDATE ignored: thread ${payload['id']} could not be '
        'resolved.',
      );
      return;
    }

    final (addedMembers, removedMembers) = await (
      [
        for (final element in added)
          _member(guild, element['user_id'] as Object),
      ].wait,
      [for (final userId in removed) _member(guild, userId as Object)].wait,
    ).wait;

    for (final member in addedMembers.nonNulls) {
      dispatch<GuildThreadMemberArgs>(
        event: Event.guildThreadMemberAdd,
        payload: (thread: thread, guild: guild, member: member),
      );
    }

    for (final member in removedMembers.nonNulls) {
      dispatch<GuildThreadMemberArgs>(
        event: Event.guildThreadMemberRemove,
        payload: (thread: thread, guild: guild, member: member),
      );
    }
  }

  Future<Member?> _member(Guild guild, Object userId) async {
    try {
      return await _dataStore.member.get(guild.id.value, userId, false);
    } on Exception catch (error) {
      _logger.warn(
        'THREAD_MEMBERS_UPDATE: member $userId could not be resolved: $error',
      );
      return null;
    }
  }
}
