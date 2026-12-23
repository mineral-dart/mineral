import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class UserUpdatePacket implements ChangePacket<CacheChange> {
  @override
  PacketType get packetType => PacketType.userUpdate;

  @override
  Set<Event> get events => const {Event.userUpdate};

  final MarshallerContract _marshaller;

  UserUpdatePacket({required MarshallerContract marshaller})
    : _marshaller = marshaller;

  @override
  Future<void> listen(
    ShardMessage message,
    CacheChange change,
    DispatchEvent dispatch,
  ) async {
    final (before: rawUser, after: rawAfter) = change;
    final before = rawUser != null
        ? await _marshaller.serializers.user.serialize(rawUser)
        : null;

    final after = await _marshaller.serializers.user.serialize(rawAfter);

    dispatch<UserUpdateArgs>(
      event: Event.userUpdate,
      payload: (before: before, after: after),
    );
  }
}
