import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_message.dart';

final class ShardData(
  final Shard _shard,
  final RunningStrategy _dispatchStrategy,
) implements ShardDataContract {
  @override
  void dispatch(WebsocketMessage message) {
    if (message.content case ShardMessage(:final sequence)
        when sequence != null) {
      _shard.authentication.sequence = sequence;
    }

    if (message.content case ShardMessage(:final type, :final payload)
        when type == PacketType.ready.name) {
      _shard.authentication.setupRequirements(payload as Map<String, dynamic>);
    }

    if (message.content case ShardMessage(:final type)
        when type == PacketType.resumed.name) {
      _shard.authentication.onResumed();
    }

    _dispatchStrategy.dispatch(message);
  }
}
