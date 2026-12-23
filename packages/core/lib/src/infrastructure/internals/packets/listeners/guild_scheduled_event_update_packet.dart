import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/api/guild/guild_scheduled_event.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class GuildScheduledEventUpdatePacket
    implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.guildScheduledEventUpdate;

  @override
  Set<Event> get events => const {Event.guildScheduledEventUpdate};

  final MarshallerContract _marshaller;
  final DataStoreContract _dataStore;

  GuildScheduledEventUpdatePacket({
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
    final guild = await _dataStore.guild.get(
      message.payload['guild_id'] as Object,
      false,
    );

    final (before: rawBefore, after: rawAfter) = change;
    final GuildScheduledEvent? before = rawBefore != null
        ? await _marshaller.serializers.scheduledEvent.serialize(rawBefore)
        : null;

    final after = await _marshaller.serializers.scheduledEvent.serialize(
      rawAfter,
    );

    dispatch<GuildScheduledEventUpdateArgs>(
      event: Event.guildScheduledEventUpdate,
      payload: (guild: guild, before: before, after: after),
    );
  }
}
