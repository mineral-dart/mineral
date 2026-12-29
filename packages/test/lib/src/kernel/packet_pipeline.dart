import 'package:mineral/mineral_testing.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/common/pending_waits.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/services/packets/packet_dispatcher.dart';
// ignore: implementation_imports
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
// ignore: implementation_imports
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

import 'pending_tracker.dart';

final class PacketPipeline {
  static const String _failurePrefix = 'PacketDispatcher: ';

  final PacketDispatcherContract _dispatcher;
  final PendingTracker _tracker;
  final FakeLogger _logger;
  final PendingWaits _waits;
  int _sequence = 0;

  PacketPipeline(this._dispatcher, this._tracker, this._logger, this._waits);

  Future<void> settle() => _tracker.settle();

  /// Dispatches the packet and waits for the handlers it triggered. Returns
  /// whether an event or component handler was called, or got the answer it
  /// waited for.
  Future<bool> send(String type, Map<String, dynamic> payload) async {
    final logged = _logger.errors.length;
    final handlerCalls = _tracker.handlerCalls;
    final answered = _waits.answered;

    _dispatcher.dispatch(
      ShardMessage<Map<String, dynamic>>(
        type: type,
        opCode: OpCode.dispatch,
        sequence: ++_sequence,
        payload: payload,
      ),
    );
    await _tracker.settle();

    for (final line in _logger.errors.skip(logged)) {
      if (line.startsWith(_failurePrefix)) {
        throw StateError('Gateway packet $type failed: $line');
      }
    }

    return _tracker.handlerCalls > handlerCalls || _waits.answered > answered;
  }
}
