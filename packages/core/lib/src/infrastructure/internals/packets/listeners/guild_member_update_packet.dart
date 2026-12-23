import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildMemberUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.guildMemberUpdate;

  @override
  Set<Event> get events => const {Event.guildMemberUpdate};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildMemberUpdatePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final (before: rawBefore, after: rawMember) = change;
    final payload = message.payload as Map<String, dynamic>;
    final guildId = payload['guild_id'] as String;
    final guild = await _dataStore.guild.get(guildId, false);

    final userMap = payload['user'] as Map<String, dynamic>;
    final before = rawBefore != null
        ? await _marshaller.serializers.member.serialize(rawBefore)
        : await _dataStore.member.get(guildId, userMap['id'] as String, false);
    final member = await _marshaller.serializers.member.serialize(rawMember);

    dispatch<GuildMemberUpdateArgs>(
      event: Event.guildMemberUpdate,
      payload: (guild: guild, before: before!, after: member),
    );
  }
}
