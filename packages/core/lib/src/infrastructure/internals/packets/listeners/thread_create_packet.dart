import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class ThreadCreatePacket({
  required final MarshallerContract _marshaller,
  required final DataStoreContract _dataStore,
}) implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.threadCreate;

  @override
  Set<Event> get events => const {Event.guildThreadCreate};

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> threadRaw,
    DispatchEvent dispatch,
  ) async {
    final payload = message.payload as Map<String, dynamic>;

    final guild = await _dataStore.guild.get(
      payload['guild_id'] as Object,
      false,
    );
    final thread = await _marshaller.serializers.channels.serialize(threadRaw);

    dispatch<GuildThreadCreateArgs>(
      event: Event.guildThreadCreate,
      payload: (guild: guild, channel: thread as ThreadChannel),
    );
  }
}
