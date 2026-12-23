import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class InviteCreatePacket implements ChangePacket<Map<String, dynamic>> {
  @override
  PacketType get packetType => PacketType.inviteCreate;

  @override
  Set<Event> get events => const {Event.inviteCreate};

  final MarshallerContract _marshaller;

  InviteCreatePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    Map<String, dynamic> normalized,
    DispatchEvent dispatch,
  ) async {
    final invite = await _marshaller.serializers.invite.serialize(normalized);

    dispatch<InviteCreateArgs>(
      event: Event.inviteCreate,
      payload: (invite: invite),
    );
  }
}
