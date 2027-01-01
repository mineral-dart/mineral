enum ShardState {
  /// The shard opens a connection or a session, at startup or after a loss.
  connecting,

  /// Discord accepted the session: events arrive.
  connected,

  /// The client was disposed, the shard does not connect again.
  stopped,
}

/// The state of the client at the time it is read.
final class ClientHealth {
  final bool _isStarted;

  /// The shards by index. Empty until the first connection opens, and in a bot
  /// that receives its interactions over HTTP.
  final Map<int, ShardHealth> shards;

  /// Whether the last command sent to the cache succeeded, `true` without a
  /// cache. The bot runs without its cache while it is down, and [isReady] does
  /// not look at it.
  final bool isCacheAvailable;

  ClientHealth({
    required bool isStarted,
    required Map<int, ShardHealth> shards,
    this.isCacheAvailable = true,
  }) : _isStarted = isStarted,
       shards = Map.unmodifiable(shards);

  /// Whether the bot is started and every shard receives events.
  ///
  /// It goes back to `false` while a shard reconnects, which Discord asks for
  /// several times a day.
  bool get isReady =>
      _isStarted &&
      shards.values.every((shard) => shard.state == ShardState.connected);
}

final class ShardHealth {
  final ShardState state;

  /// The time Discord took to acknowledge the last heartbeat, or `null` until
  /// the first one of the connection, sent within about 40 seconds.
  final Duration? latency;

  const ShardHealth({required this.state, this.latency});
}
