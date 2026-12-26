import 'dart:async';

import 'package:mineral/src/domains/events/event.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';

typedef DispatchEvent =
    void Function<T extends Object>({
      required Event event,
      required T payload,
      bool Function(String?)? constraint,
    });

abstract interface class ListenablePacket<T> {
  PacketType get packetType;

  FutureOr<void> listen(ShardMessage message, DispatchEvent dispatch);
}

abstract interface class EventPacket implements ListenablePacket {
  Set<Event> get events;
}

typedef CacheChange = ({
  Map<String, dynamic>? before,
  Map<String, dynamic> after,
});

abstract interface class CacheListener<T> {
  Future<T> update(ShardMessage message);
}

/// A [CacheListener] that also keeps data in memory: it runs for every packet,
/// even when the bot has no cache and no handler for the event.
abstract interface class KeepsState {}

abstract interface class ChangePacket<T> {
  PacketType get packetType;

  Set<Event> get events;

  FutureOr<void> listen(ShardMessage message, T change, DispatchEvent dispatch);
}

final class CachedEventPacket<T> implements EventPacket {
  final CacheListener<T> _cache;
  final ChangePacket<T> _packet;

  CachedEventPacket(this._cache, this._packet);

  @override
  PacketType get packetType => _packet.packetType;

  @override
  Set<Event> get events => _packet.events;

  @override
  Future<void> listen(ShardMessage message, DispatchEvent dispatch) async {
    final change = await _cache.update(message);
    await _packet.listen(message, change, dispatch);
  }

  bool get keepsState => _cache is KeepsState;

  Future<void> updateCache(ShardMessage message) => _cache.update(message);
}
