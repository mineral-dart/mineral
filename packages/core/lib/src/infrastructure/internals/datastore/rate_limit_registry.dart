import 'dart:collection';
import 'dart:math';

import 'package:mineral/src/domains/services/http/http.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_key.dart';

/// State of a single Discord rate-limit bucket.
final class BucketState {
  final String id;
  int limit;
  int remaining;
  DateTime resetAt;

  /// The bucket's last known window length (the `X-RateLimit-Reset-After`
  /// duration it was last updated with, or the `retry_after` of the last
  /// 429). Used to optimistically re-arm [remaining] once [resetAt] has
  /// elapsed but no fresh response has reconciled the state yet — see
  /// [RateLimitRegistry.reserve].
  Duration window;

  BucketState({
    required this.id,
    required this.limit,
    required this.remaining,
    required this.resetAt,
    this.window = Duration.zero,
  });

  bool get isExhausted => remaining <= 0 && resetAt.isAfter(DateTime.now());

  Duration get timeUntilReset {
    final delta = resetAt.difference(DateTime.now());
    return delta.isNegative ? Duration.zero : delta;
  }
}

/// Tracks Discord rate-limit state across routes and bucket hashes.
///
/// Discord groups one or more routes under a server-defined bucket hash,
/// returned as `X-RateLimit-Bucket`. That hash is non-inclusive of top-level
/// resources, so the state is kept per (hash, [RouteKey.majorParameter]):
/// one channel, guild, webhook or interaction token exhausting its bucket
/// never delays another. The first hit on a route is optimistic — we have no
/// hash yet — but subsequent hits use the learnt mapping to pre-empt
/// requests that would 429. A hash learnt on one channel is known for all
/// channels, and the last known limit and window of a hash seed the state of
/// a major parameter seen for the first time.
///
/// It also spreads the requests of the bot over time, because Discord accepts
/// [globalLimit] requests per second for one token, whatever their route.
/// Interaction endpoints are not bound to that limit, so the routes that hold
/// a token never wait for it.
final class RateLimitRegistry {
  /// Grace period past [BucketState.resetAt] after which a state is
  /// considered stale and evicted (A21). Without this, a bot that keeps
  /// hitting new guilds/channels/interactions over a long uptime would
  /// grow the states forever.
  final Duration _staleGrace;

  final int globalLimit;
  final Duration globalWindow;

  /// When the last [globalLimit] requests were authorised, oldest first, read
  /// on [_clock]: a change of the system time must not hold every request.
  final Queue<Duration> _recent = Queue();
  final Stopwatch _clock = Stopwatch()..start();

  /// Keyed on [RouteKey.template], which holds no id and no token, so it is
  /// bounded by the number of API routes and needs no eviction (CWE-532:
  /// raw tokens are never retained here).
  final Map<String, String> _routeToHash = {};
  final Map<String, ({int limit, Duration window})> _hashProfiles = {};
  final Map<(String, String), BucketState> _buckets = {};
  DateTime? _globalLockedUntil;
  DateTime? _lastEviction;

  RateLimitRegistry({
    Duration staleGrace = const Duration(minutes: 1),
    this.globalLimit = 50,
    this.globalWindow = const Duration(seconds: 1),
  }) : _staleGrace = staleGrace;

  /// Number of distinct (hash, major parameter) states currently tracked.
  /// Exposed so callers (and tests) can assert the registry stays bounded.
  int get trackedBucketCount => _buckets.length;

  /// Number of distinct route templates currently mapped to a hash.
  int get trackedRouteCount => _routeToHash.length;

  /// Reserves a dispatch slot for [route], returning the delay to wait
  /// before sending (or [Duration.zero] to dispatch immediately).
  ///
  /// This is *not* a pure read: when it authorises an
  /// immediate dispatch it also decrements the bucket's `remaining` count
  /// synchronously, before returning. This method contains no `await`, so
  /// under Dart's single-threaded, run-to-completion scheduling the whole
  /// read-decide-decrement sequence is atomic with respect to every other
  /// synchronous caller. Concrete consequence: if N callers each evaluate
  /// this before any HTTP response has come back, they do not all observe
  /// the same stale `remaining` and all get a go-ahead — each one's call
  /// runs to completion (there being no suspension point inside it)
  /// before the next caller's call begins, so the decrements are properly
  /// serialized and only as many callers as there is `remaining` capacity
  /// get [Duration.zero] back (A24, interleaving 1).
  ///
  /// When [BucketState.resetAt] has elapsed, `remaining` is optimistically
  /// re-armed to `limit` and `resetAt` is pushed forward by the bucket's
  /// last known [BucketState.window] — both within this same atomic step.
  /// That means only `limit`-many queued callers get to proceed on a given
  /// reset instant, not every waiter that happened to be sleeping on the
  /// same target time (A24, interleaving 2). Callers that lose the race
  /// receive the (freshly extended) time remaining until the next window
  /// and are expected to call [reserve] again after waiting — not to reuse
  /// a delay computed before the wait, which is what let every waiter
  /// resume together in the first place.
  ///
  /// The response, once it lands, still reconciles the authoritative state
  /// via [updateFromHeaders]; this is only an optimistic guess in between.
  Duration reserve(RouteKey route) {
    final now = DateTime.now();

    if (!route.hasToken) {
      final delay = _globalDelay(now);
      if (delay > Duration.zero) {
        return delay;
      }
    }

    final state = _stateFor(route, now);
    if (state != null) {
      if (state.remaining > 0) {
        state.remaining -= 1;
      } else if (state.resetAt.isAfter(now)) {
        return state.resetAt.difference(now);
      }
    }

    if (!route.hasToken) {
      if (_recent.length >= globalLimit) {
        _recent.removeFirst();
      }
      _recent.add(_clock.elapsed);
    }
    return Duration.zero;
  }

  /// How long a request bound to the global limit must wait.
  Duration _globalDelay(DateTime now) {
    final lock = _globalLockedUntil;
    if (lock != null && lock.isAfter(now)) {
      return lock.difference(now);
    }
    if (_recent.length < globalLimit) {
      return Duration.zero;
    }
    return _recent.first + globalWindow - _clock.elapsed;
  }

  /// The state [route] counts against, re-armed when its window has elapsed,
  /// or `null` while its limit is not known.
  BucketState? _stateFor(RouteKey route, DateTime now) {
    final hash = _routeToHash[route.template];
    if (hash == null) {
      return null;
    }

    final key = (hash, route.majorParameter);
    var state = _buckets[key];
    if (state == null) {
      final profile = _hashProfiles[hash];
      if (profile == null ||
          profile.limit <= 0 ||
          profile.window == Duration.zero) {
        return null;
      }
      state = BucketState(
        id: hash,
        limit: profile.limit,
        remaining: profile.limit,
        resetAt: now.add(profile.window),
        window: profile.window,
      );
      _buckets[key] = state;
    }

    if (!state.resetAt.isAfter(now)) {
      state
        ..remaining = state.limit
        ..resetAt = now.add(state.window);
    }
    return state;
  }

  /// Updates state from a successful or 429 response.
  void updateFromHeaders(RouteKey route, Set<Header> headers) {
    _evictStale();

    final parsed = _RateLimitHeaders.parse(headers);
    if (parsed.bucketId == null) {
      return;
    }

    final hash = parsed.bucketId!;
    _routeToHash[route.template] = hash;

    final key = (hash, route.majorParameter);
    final existing = _buckets[key];
    final profile = _hashProfiles[hash];
    final resetAt = parsed.resetAt ?? existing?.resetAt ?? DateTime.now();
    final limit = parsed.limit ?? existing?.limit ?? profile?.limit ?? 0;
    final window =
        parsed.resetAfter ??
        existing?.window ??
        profile?.window ??
        Duration.zero;
    final longestWindow = _longest(window, profile?.window);
    final answered = parsed.remaining ?? existing?.remaining ?? 0;
    final remaining =
        existing != null && _isSameWindow(existing, resetAt, longestWindow)
        ? min(answered, existing.remaining)
        : answered;

    _hashProfiles[hash] = (limit: limit, window: longestWindow);
    _buckets[key] = BucketState(
      id: hash,
      limit: limit,
      remaining: remaining,
      resetAt: resetAt,
      window: window,
    );
  }

  Duration _longest(Duration a, Duration? b) => b != null && b > a ? b : a;

  /// Whether an answer that resets at [resetAt] belongs to the window [state]
  /// already counts. Answers do not come back in the order of the requests, so
  /// in one window the lowest `remaining` is the last one Discord gave.
  bool _isSameWindow(BucketState state, DateTime resetAt, Duration window) =>
      state.resetAt.isAfter(DateTime.now()) &&
      resetAt.difference(state.resetAt) < window ~/ 2;

  /// Records a global lock from a 429 with `global=true`.
  void lockGlobal(Duration retryAfter) {
    _globalLockedUntil = DateTime.now().add(retryAfter);
  }

  /// Records a lock from a 429 (non-global) on the state of the major
  /// parameter of [route] only.
  void lockRoute(RouteKey route, Duration retryAfter) {
    final hash = _routeToHash[route.template];
    if (hash == null) {
      return;
    }

    final key = (hash, route.majorParameter);
    final limit = _buckets[key]?.limit ?? _hashProfiles[hash]?.limit ?? 0;
    _buckets[key] = BucketState(
      id: hash,
      limit: limit,
      remaining: 0,
      resetAt: DateTime.now().add(retryAfter),
      window: retryAfter,
    );
  }

  BucketState? bucketFor(RouteKey route) {
    final hash = _routeToHash[route.template];
    if (hash == null) {
      return null;
    }
    return _buckets[(hash, route.majorParameter)];
  }

  DateTime? get globalLockedUntil => _globalLockedUntil;

  /// Evicts states whose [BucketState.resetAt] is more than [_staleGrace]
  /// in the past, bounding the registry's memory footprint across a
  /// long-running process (A21). An expired state carries nothing the
  /// per-hash limit and window do not, so it is safe to drop.
  void _evictStale() {
    final now = DateTime.now();
    final last = _lastEviction;
    if (last != null && now.difference(last) < _staleGrace) {
      return;
    }
    _lastEviction = now;
    _buckets.removeWhere(
      (_, state) => now.isAfter(state.resetAt.add(_staleGrace)),
    );
  }
}

class _RateLimitHeaders {
  final String? bucketId;
  final int? limit;
  final int? remaining;
  final DateTime? resetAt;
  final Duration? resetAfter;

  _RateLimitHeaders({
    required this.bucketId,
    required this.limit,
    required this.remaining,
    required this.resetAt,
    required this.resetAfter,
  });

  factory _RateLimitHeaders.parse(Set<Header> headers) {
    String? bucketId;
    int? limit;
    int? remaining;
    DateTime? resetAt;
    Duration? resetAfter;

    for (final header in headers) {
      final key = header.key.toLowerCase();
      switch (key) {
        case 'x-ratelimit-bucket':
          bucketId = header.value;
        case 'x-ratelimit-limit':
          limit = int.tryParse(header.value);
        case 'x-ratelimit-remaining':
          remaining = int.tryParse(header.value);
        case 'x-ratelimit-reset-after':
          final seconds = double.tryParse(header.value);
          if (seconds != null) {
            final rawResetAfter = Duration(
              milliseconds: (seconds * 1000).round(),
            );
            // resetAt is allowed to land in the past (tests use this to
            // simulate an already-stale bucket for eviction); the window
            // used to re-arm in [RateLimitRegistry.reserve] is clamped to
            // a sane non-negative value so a malformed/negative header
            // can't produce a permanently-elapsed re-arm target.
            resetAt = DateTime.now().add(rawResetAfter);
            resetAfter = rawResetAfter.isNegative
                ? Duration.zero
                : rawResetAfter;
          }
      }
    }

    return _RateLimitHeaders(
      bucketId: bucketId,
      limit: limit,
      remaining: remaining,
      resetAt: resetAt,
      resetAfter: resetAfter,
    );
  }
}
