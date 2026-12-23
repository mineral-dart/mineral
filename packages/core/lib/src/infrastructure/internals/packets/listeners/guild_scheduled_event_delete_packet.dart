import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildScheduledEventDeletePacket
    implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.guildScheduledEventDelete;

  @override
  Set<Event> get events => const {Event.guildScheduledEventDelete};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildScheduledEventDeletePacket({
    required MarshallerContract marshaller,
    required DataStoreContract dataStore,
  }) : _marshaller = marshaller,
       _dataStore = dataStore;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> raw,
    DispatchEvent dispatch,
  ) async {
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    final event = await _marshaller.serializers.scheduledEvent.serialize(raw);

    dispatch<GuildScheduledEventDeleteArgs>(
      event: Event.guildScheduledEventDelete,
      payload: (guild: guild, event: event),
    );
  }
}
