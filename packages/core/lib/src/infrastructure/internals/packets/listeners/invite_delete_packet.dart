import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class InviteDeletePacket({required DataStoreContract dataStore})
    implements EventPacket {
  @override
  PacketType get packetType => PacketType.inviteDelete;

  @override
  Set<Event> get events => const {Event.inviteDelete};

  final DataStoreContract _datastore = dataStore;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final code = message.payload['code'];
    final channel = await _datastore.channel.get(
      message.payload['channel_id'] as Object,
      false,
    );

    dispatch<InviteDeleteArgs>(
      event: Event.inviteDelete,
      payload: (code: code, channel: channel),
    );
  }
}
