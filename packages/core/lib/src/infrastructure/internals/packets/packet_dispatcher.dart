import 'dart:async';

import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/kernel.dart';
import 'package:mineral/src/domains/services/packets/packet_dispatcher.dart';
import 'package:mineral/src/infrastructure/internals/packets/listenable_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

final class PacketDispatcher implements PacketDispatcherContract {
  final Map<String, StreamController<ShardMessage>> _controllers = {};
  final List<StreamSubscription> _subscriptions = [];
  final Kernel _kernel;

  PacketDispatcher(this._kernel);

  /// Synchronous, because each packet type has its own controller: with
  /// asynchronous ones, packets of different types received together would not
  /// reach their listeners in the order Discord sent them.
  StreamController<ShardMessage> _controllerFor(String packetName) {
    return _controllers.putIfAbsent(
      packetName,
      () => StreamController<ShardMessage>.broadcast(sync: true),
    );
  }

  @override
  void listen(
    PacketTypeContract packet,
    FutureOr<void> Function(ShardMessage, DispatchEvent) listener,
  ) {
    final controller = _controllerFor(packet.name);

    final subscription = controller.stream.listen((ShardMessage message) async {
      try {
        await listener(message, _kernel.eventListener.dispatcher.dispatch);
      } on Exception catch (e, stackTrace) {
        _kernel.logger.error(
          'PacketDispatcher: error in listener for ${message.type}: $e',
        );
        _kernel.logger.trace('$stackTrace');
        // ignore: avoid_catching_errors, crash-safety boundary for packet listeners
      } on Error catch (e, stackTrace) {
        _kernel.logger.error(
          'PacketDispatcher: fatal error in listener for ${message.type}: $e',
        );
        _kernel.logger.trace('$stackTrace');
      }
    });

    _subscriptions.add(subscription);
  }

  @override
  void dispatch(dynamic payload) {
    if (payload case ShardMessage(type: final String type)) {
      final controller = _controllers[type];
      if (controller != null && controller.hasListener) {
        controller.add(payload);
      }
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    for (final controller in _controllers.values) {
      controller.close();
    }
    _controllers.clear();
  }
}
