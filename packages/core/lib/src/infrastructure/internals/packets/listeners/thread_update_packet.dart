import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.threadUpdate;

  @override
  Set<Event> get events => const {Event.guildThreadUpdate};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  ThreadUpdatePacket({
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
    final payload = message.payload as Map<String, dynamic>;

    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );
    final (before: beforeRaw, after: afterRaw) = change;
    final before = beforeRaw != null
        ? await _marshaller.serializers.channels.serialize(beforeRaw)
        : null;

    final after = await _marshaller.serializers.channels.serialize(afterRaw);

    dispatch<GuildThreadUpdateArgs>(
      event: Event.guildThreadUpdate,
      payload: (
        guild: guild,
        before: before as ThreadChannel?,
        after: after as ThreadChannel,
      ),
    );
  }
}
