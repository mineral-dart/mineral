import 'package:mineral/events.dart';
import 'package:mineral/src/api/common/monetization/subscription.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class SubscriptionCreatePacket implements EventPacket {
  @override
  PacketType get packetType => PacketType.subscriptionCreate;

  @override
  Set<Event> get events => const {Event.subscriptionCreate};

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final subscription = Subscription.fromJson(
      message.payload as Map<String, dynamic>,
    );

    dispatch<SubscriptionCreateArgs>(
      event: Event.subscriptionCreate,
      payload: (subscription: subscription),
    );
  }
}
