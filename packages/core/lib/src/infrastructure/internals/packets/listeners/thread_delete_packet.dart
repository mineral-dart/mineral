import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadDeletePacket implements ChangePacket<Map<String, dynamic>?> {
  @override
  PacketType get packetType => PacketType.threadDelete;

  @override
  Set<Event> get events => const {Event.guildThreadDelete};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  ThreadDeletePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic>? threadRaw,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;

    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );

    final thread = threadRaw != null
        ? await _marshaller.serializers.channels.serialize(threadRaw)
        : null;

    dispatch<GuildThreadDeleteArgs>(
      event: Event.guildThreadDelete,
      payload: (thread: thread as ThreadChannel?, guild: guild),
    );
  }
}
