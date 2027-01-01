import 'package:mineral/src/domains/services/cache/cache_ttl_policy.dart';

/// Runtime configuration for the cache layer.
///
/// `CacheConfig.defaults()` enables TTL eviction and Discord-event driven
/// invalidation. `CacheConfig.legacy()` reproduces the pre-v5 behavior where
/// entries never expire and no automatic invalidation runs.
final class const CacheConfig({
  final CacheTtlPolicy? _ttlPolicy,

  /// Whether to clear the cache when the gateway emits `READY`.
  final bool clearOnReady = true,

  /// Whether the cache invalidation listener is registered automatically.
  final bool invalidationEnabled = true,

  /// Frequency of the in-memory sweeper. `Duration.zero` disables it.
  final Duration sweeperInterval = const Duration(minutes: 1),

  /// Maximum random delay (ms) added before [clearOnReady] runs, to avoid
  /// stampedes when several shards reconnect simultaneously.
  final int staggerClearMs = 500,
}) {
  /// Default configuration (TTL active, invalidation listener enabled).
  factory defaults() => const CacheConfig();

  /// Pre-v5 configuration: cache grows unbounded, no automatic invalidation.
  factory legacy() => CacheConfig(
    ttlPolicy: CacheTtlPolicy.disabled(),
    clearOnReady: false,
    invalidationEnabled: false,
    sweeperInterval: Duration.zero,
    staggerClearMs: 0,
  );

  /// TTL policy applied by cache providers when storing entries.
  CacheTtlPolicy get ttlPolicy => _ttlPolicy ?? CacheTtlPolicy.defaults();
}
