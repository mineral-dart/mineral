import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadListSyncPacket
    implements ChangePacket<List<Map<String, dynamic>>> {
  @override
  PacketType get packetType => PacketType.threadListSync;

  @override
  Set<Event> get events => const {Event.guildThreadListSync};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  ThreadListSyncPacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    List<Map<String, dynamic>> threadsRaw,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;

    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );
    final threads = await threadsRaw.map((threadRaw) async {
      return _marshaller.serializers.channels.serialize(threadRaw);
    }).wait;

    dispatch<GuildThreadListSyncArgs>(
      event: Event.guildThreadListSync,
      payload: (
        threads: threads.whereType<ThreadChannel>().toList(),
        guild: guild,
      ),
    );
  }
}
