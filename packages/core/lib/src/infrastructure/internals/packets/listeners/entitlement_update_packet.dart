import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/monetization/entitlement.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class EntitlementUpdatePacket implements EventPacket {
  @override
  PacketType get packetType => .entitlementUpdate;

  @override
  Set<Event> get events => const {.entitlementUpdate};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final entitlement = Entitlement.fromJson(
      message.payload as Map<String, dynamic>,
    );

    dispatch<EntitlementUpdateArgs>(
      event: .entitlementUpdate,
      payload: (entitlement: entitlement),
    );
  }
}
