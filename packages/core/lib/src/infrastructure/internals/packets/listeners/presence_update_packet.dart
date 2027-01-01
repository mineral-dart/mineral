import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/presence.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class PresenceUpdatePacket({required final DataStoreContract _dataStore})
    implements EventPacket {
  @override
  PacketType get packetType => .presenceUpdate;

  @override
  Set<Event> get events => const {.guildPresenceUpdate};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final payload = message.payload as Map<String, dynamic>;
    final member = await _dataStore.member
        .get(
          payload['guild_id'] as Object,
          (payload['user'] as Map<String, dynamic>)['id'] as Object,
        )
        .orNotFound(
          'member',
          (payload['user'] as Map<String, dynamic>)['id'] as Object,
        );
    final presence = Presence.fromJson(payload);

    dispatch<GuildPresenceUpdateArgs>(
      event: .guildPresenceUpdate,
      payload: (member: member, presence: presence),
    );
  }
}
