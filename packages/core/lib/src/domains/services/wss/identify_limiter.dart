/// Spaces the sessions that the shards of a bot start.
///
/// Discord accepts one IDENTIFY per key and per 5 seconds. The limit is the one
/// of the bot: when its shards run in several processes, they must share it.
abstract interface class IdentifyLimiterContract {
  /// How long a key stays taken: the 5 seconds of Discord, and one more because
  /// the time between the connection of a shard and its IDENTIFY varies.
  static const Duration window = Duration(seconds: 6);

  Future<void> init();

  /// Completes when a shard of this [key] may start a session, and takes the
  /// key for the [window]. The key is `shard_id % max_concurrency`.
  Future<void> acquire(int key);

  Future<void> dispose();
}
