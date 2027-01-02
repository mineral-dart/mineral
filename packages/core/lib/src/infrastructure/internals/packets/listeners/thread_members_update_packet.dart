import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadMembersUpdatePacket({
  required final LoggerContract _logger,
  required final DataStoreContract _dataStore,
}) implements EventPacket {
  @override
  PacketType get packetType => .threadMembersUpdate;

  @override
  Set<Event> get events => const {
    .guildThreadMemberAdd,
    .guildThreadMemberRemove,
  };

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final added = payload['added_members'] as List<dynamic>? ?? const [];
    final removed = payload['removed_member_ids'] as List<dynamic>? ?? const [];

    final guild = await _dataStore.guild.getOrFail(
      payload['guild_id'] as Object,
    );
    final thread = await _dataStore.channel.get<ThreadChannel>(
      payload['id'] as Object,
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
        event: .guildThreadMemberAdd,
        payload: (thread: thread, guild: guild, member: member),
      );
    }

    for (final member in removedMembers.nonNulls) {
      dispatch<GuildThreadMemberArgs>(
        event: .guildThreadMemberRemove,
        payload: (thread: thread, guild: guild, member: member),
      );
    }
  }

  Future<Member?> _member(Guild guild, Object userId) async {
    try {
      return await _dataStore.member
          .get(guild.id.value, userId)
          .orNotFound('member', userId);
    } on Exception catch (error) {
      _logger.warn(
        'THREAD_MEMBERS_UPDATE: member $userId could not be resolved: $error',
      );
      return null;
    }
  }
}
