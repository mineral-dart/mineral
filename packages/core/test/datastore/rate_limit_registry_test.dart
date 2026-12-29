import 'package:mineral/src/domains/services/http/http.dart';
import 'package:mineral/src/infrastructure/internals/datastore/rate_limit_registry.dart';
import 'package:mineral/src/infrastructure/internals/datastore/route_key.dart';
import 'package:test/test.dart';

void main() {
  group('RateLimitRegistry', () {
    test('reserve on an unknown route is zero', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/users/@me');
      expect(registry.reserve(route), equals(Duration.zero));
    });

    test('learns bucket from headers', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/users/@me');
      registry.updateFromHeaders(route, {
        Header('X-RateLimit-Bucket', 'bucket-x'),
        Header('X-RateLimit-Limit', '5'),
        Header('X-RateLimit-Remaining', '3'),
        Header('X-RateLimit-Reset-After', '2.0'),
      });
      final state = registry.bucketFor(route);
      expect(state, isNotNull);
      expect(state!.id, equals('bucket-x'));
      expect(state.limit, equals(5));
      expect(state.remaining, equals(3));
    });

    test('exhausted bucket produces non-zero delay', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/users/@me');
      registry.updateFromHeaders(route, {
        Header('X-RateLimit-Bucket', 'b1'),
        Header('X-RateLimit-Limit', '1'),
        Header('X-RateLimit-Remaining', '0'),
        Header('X-RateLimit-Reset-After', '1.0'),
      });
      expect(registry.reserve(route), greaterThan(Duration.zero));
    });

    group('answers of one bucket', () {
      final route = RouteKey('GET', '/users/@me');
      late RateLimitRegistry registry;

      void answer({required int remaining, required double resetAfter}) =>
          registry.updateFromHeaders(route, {
            Header('X-RateLimit-Bucket', 'b1'),
            Header('X-RateLimit-Limit', '5'),
            Header('X-RateLimit-Remaining', '$remaining'),
            Header('X-RateLimit-Reset-After', '$resetAfter'),
          });

      setUp(() => registry = RateLimitRegistry());

      test('an older answer does not free an exhausted bucket', () {
        answer(remaining: 0, resetAfter: 2);
        answer(remaining: 4, resetAfter: 2.1);

        expect(registry.reserve(route), greaterThan(Duration.zero));
      });

      test('an answer does not forget the requests on their way', () {
        answer(remaining: 4, resetAfter: 2);
        for (var i = 0; i < 4; i++) {
          expect(registry.reserve(route), Duration.zero);
        }
        answer(remaining: 3, resetAfter: 1.9);

        expect(registry.reserve(route), greaterThan(Duration.zero));
      });

      test('an answer of the next window frees the bucket', () {
        answer(remaining: 0, resetAfter: 2);
        answer(remaining: 0, resetAfter: 0.1);
        answer(remaining: 4, resetAfter: 2);

        expect(registry.reserve(route), Duration.zero);
      });
    });

    test('headers without bucket id are ignored', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/users/@me');
      registry.updateFromHeaders(route, {Header('X-RateLimit-Limit', '5')});
      expect(registry.bucketFor(route), isNull);
    });

    test('case-insensitive header keys', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/x');
      registry.updateFromHeaders(route, {
        Header('x-ratelimit-bucket', 'b'),
        Header('x-ratelimit-remaining', '2'),
        Header('x-ratelimit-reset-after', '0.5'),
      });
      expect(registry.bucketFor(route)?.id, equals('b'));
    });

    test('lockGlobal blocks any route', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/users/@me');
      registry.lockGlobal(const Duration(seconds: 2));
      expect(registry.reserve(route), greaterThan(Duration.zero));
      expect(registry.globalLockedUntil, isNotNull);
    });

    test('lockRoute on unknown bucket is a no-op', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/x');
      registry.lockRoute(route, const Duration(seconds: 2));
      expect(registry.reserve(route), equals(Duration.zero));
    });

    test('lockRoute on known bucket sets remaining=0', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/x');
      registry
        ..updateFromHeaders(route, {
          Header('X-RateLimit-Bucket', 'b'),
          Header('X-RateLimit-Limit', '5'),
          Header('X-RateLimit-Remaining', '4'),
          Header('X-RateLimit-Reset-After', '1.0'),
        })
        ..lockRoute(route, const Duration(seconds: 2));
      expect(registry.bucketFor(route)?.remaining, equals(0));
      expect(registry.reserve(route), greaterThan(Duration.zero));
    });
  });

  group('RateLimitRegistry — token-free bucketing key (A21)', () {
    Set<Header> headers({
      String bucket = 'b',
      String limit = '5',
      String remaining = '3',
      String resetAfter = '2.0',
    }) => {
      Header('X-RateLimit-Bucket', bucket),
      Header('X-RateLimit-Limit', limit),
      Header('X-RateLimit-Remaining', remaining),
      Header('X-RateLimit-Reset-After', resetAfter),
    };

    test('the route to hash mapping learnt via one interaction token is '
        'known for another token, but the state stays per token', () {
      final registry = RateLimitRegistry();
      final routeA = RouteKey(
        'POST',
        '/interactions/111111111111111111/tokenA',
      );
      final routeB = RouteKey(
        'POST',
        '/interactions/111111111111111111/tokenB',
      );

      registry.updateFromHeaders(routeA, headers(bucket: 'interaction-bucket'));

      expect(registry.bucketFor(routeA)?.id, equals('interaction-bucket'));
      expect(registry.bucketFor(routeB), isNull);
      expect(registry.trackedRouteCount, equals(1));
    });

    test('the route to hash mapping learnt via one webhook token is known '
        'for another token, but the state stays per token', () {
      final registry = RateLimitRegistry();
      final routeA = RouteKey('POST', '/webhooks/111111111111111111/tokenA');
      final routeB = RouteKey('POST', '/webhooks/111111111111111111/tokenB');

      registry.updateFromHeaders(routeA, headers(bucket: 'webhook-bucket'));

      expect(registry.bucketFor(routeA)?.id, equals('webhook-bucket'));
      expect(registry.bucketFor(routeB), isNull);
    });

    test('different webhook ids remain distinguishable buckets — the id is '
        'kept as the major parameter, only the token is redacted', () {
      final registry = RateLimitRegistry();
      final routeA = RouteKey(
        'POST',
        '/webhooks/111111111111111111/sharedtoken',
      );
      final routeB = RouteKey(
        'POST',
        '/webhooks/222222222222222222/sharedtoken',
      );

      registry.updateFromHeaders(routeA, headers(bucket: 'webhook-a-bucket'));

      expect(registry.bucketFor(routeB), isNull);
    });

    test('the route mapping stays bounded across many distinct interaction '
        'tokens and expired token states are evicted (memory assertion)', () {
      final registry = RateLimitRegistry(staleGrace: Duration.zero);
      for (var i = 0; i < 500; i++) {
        final route = RouteKey(
          'POST',
          '/interactions/111111111111111111/token$i',
        );
        registry.updateFromHeaders(
          route,
          headers(
            bucket: 'shared-interaction-bucket',
            remaining: '5',
            resetAfter: '-5.0',
          ),
        );
      }

      expect(registry.trackedRouteCount, equals(1));
      expect(registry.trackedBucketCount, lessThanOrEqualTo(1));
    });

    test('unexpired token states are kept apart, one per token', () {
      final registry = RateLimitRegistry();
      for (var i = 0; i < 50; i++) {
        final route = RouteKey(
          'POST',
          '/interactions/111111111111111111/token$i',
        );
        registry.updateFromHeaders(
          route,
          headers(bucket: 'shared-interaction-bucket', resetAfter: '5.0'),
        );
      }

      expect(registry.trackedRouteCount, equals(1));
      expect(registry.trackedBucketCount, equals(50));
    });

    test('trackedRouteCount stays 1 across 500 webhook tokens', () {
      final registry = RateLimitRegistry(staleGrace: Duration.zero);
      for (var i = 0; i < 500; i++) {
        final route = RouteKey(
          'PATCH',
          '/webhooks/333333333333333333/token$i/messages/@original',
        );
        registry.updateFromHeaders(
          route,
          headers(bucket: 'wh', resetAfter: '-1.0'),
        );
      }
      expect(registry.trackedRouteCount, equals(1));
      expect(registry.trackedBucketCount, lessThanOrEqualTo(1));
    });
  });

  group('RateLimitRegistry — state per (hash, major parameter)', () {
    Set<Header> headers({
      String bucket = 'b',
      String limit = '5',
      String remaining = '5',
      String resetAfter = '5.0',
    }) => {
      Header('X-RateLimit-Bucket', bucket),
      Header('X-RateLimit-Limit', limit),
      Header('X-RateLimit-Remaining', remaining),
      Header('X-RateLimit-Reset-After', resetAfter),
    };

    final channelA = RouteKey('POST', '/channels/111111111111111111/messages');
    final channelB = RouteKey('POST', '/channels/222222222222222222/messages');

    test('channel A exhausted does not make channel B wait', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers(remaining: '0'));

      expect(registry.reserve(channelA), greaterThan(Duration.zero));
      expect(registry.reserve(channelB), equals(Duration.zero));
    });

    test('a response for channel B does not erase the state of channel A', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers(remaining: '0'))
        ..updateFromHeaders(channelB, headers(remaining: '4'));

      expect(registry.reserve(channelA), greaterThan(Duration.zero));
      expect(registry.bucketFor(channelA)?.remaining, equals(0));
      expect(registry.bucketFor(channelB)?.remaining, equals(4));
    });

    test('one webhook token exhausted does not make another token wait', () {
      final registry = RateLimitRegistry();
      final tokenA = RouteKey(
        'PATCH',
        '/webhooks/333333333333333333/tokenA/messages/@original',
      );
      final tokenB = RouteKey(
        'PATCH',
        '/webhooks/333333333333333333/tokenB/messages/@original',
      );
      registry.updateFromHeaders(tokenA, headers(remaining: '0'));

      expect(registry.reserve(tokenA), greaterThan(Duration.zero));
      expect(registry.reserve(tokenB), equals(Duration.zero));
    });

    test('one interaction token exhausted does not make another wait', () {
      final registry = RateLimitRegistry();
      final tokenA = RouteKey(
        'POST',
        '/interactions/444444444444444444/tokenA/callback',
      );
      final tokenB = RouteKey(
        'POST',
        '/interactions/444444444444444444/tokenB/callback',
      );
      registry.updateFromHeaders(tokenA, headers(remaining: '0'));

      expect(registry.reserve(tokenA), greaterThan(Duration.zero));
      expect(registry.reserve(tokenB), equals(Duration.zero));
    });

    test('a new channel with a known hash is seeded with limit 5: five '
        'reserves pass, the sixth waits', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers());

      for (var i = 0; i < 5; i++) {
        expect(registry.reserve(channelB), equals(Duration.zero));
      }
      expect(registry.reserve(channelB), greaterThan(Duration.zero));
    });

    test('a seeded channel does not touch the state of another channel', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers(remaining: '3'))
        ..reserve(channelB);

      expect(registry.bucketFor(channelA)?.remaining, equals(3));
    });

    test('limit 0 does not seed a state', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers(limit: '0'));

      expect(registry.reserve(channelB), equals(Duration.zero));
      expect(registry.bucketFor(channelB), isNull);
    });

    test('a zero window does not seed a state', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers(resetAfter: '0'));

      expect(registry.reserve(channelB), equals(Duration.zero));
      expect(registry.bucketFor(channelB), isNull);
    });

    test('lockRoute locks only the state of that major parameter', () {
      final registry = RateLimitRegistry()
        ..updateFromHeaders(channelA, headers())
        ..updateFromHeaders(channelB, headers())
        ..lockRoute(channelA, const Duration(seconds: 3));

      expect(registry.reserve(channelA), greaterThan(Duration.zero));
      expect(registry.reserve(channelB), equals(Duration.zero));
    });

    test('a route without major parameter shares one state', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/users/@me');
      registry.updateFromHeaders(route, headers(limit: '1', remaining: '1'));

      expect(registry.reserve(route), equals(Duration.zero));
      expect(registry.reserve(route), greaterThan(Duration.zero));
    });
  });

  group('RateLimitRegistry — bounded via eviction (A21)', () {
    test('a bucket whose resetAt is long past the grace period is evicted '
        'on the next mutation, freeing both the bucket and route entries', () {
      final registry = RateLimitRegistry(staleGrace: Duration.zero);
      final staleRoute = RouteKey(
        'GET',
        '/channels/111111111111111111/messages',
      );
      registry.updateFromHeaders(staleRoute, {
        Header('X-RateLimit-Bucket', 'stale-bucket'),
        Header('X-RateLimit-Limit', '5'),
        Header('X-RateLimit-Remaining', '5'),
        // Already ~100s in the past, well past the 1s grace period.
        Header('X-RateLimit-Reset-After', '-100'),
      });
      expect(registry.trackedBucketCount, equals(1));

      final freshRoute = RouteKey(
        'GET',
        '/channels/222222222222222222/messages',
      );
      registry.updateFromHeaders(freshRoute, {
        Header('X-RateLimit-Bucket', 'fresh-bucket'),
        Header('X-RateLimit-Limit', '5'),
        Header('X-RateLimit-Remaining', '5'),
        Header('X-RateLimit-Reset-After', '5.0'),
      });

      expect(
        registry.trackedBucketCount,
        equals(1),
        reason: 'the stale bucket must have been evicted',
      );
      expect(registry.bucketFor(staleRoute), isNull);
      expect(registry.bucketFor(freshRoute)?.id, equals('fresh-bucket'));
    });

    test('a fresh bucket within the grace period is not evicted', () {
      final registry = RateLimitRegistry(
        staleGrace: const Duration(minutes: 10),
      );
      final route = RouteKey('GET', '/channels/111111111111111111/messages');
      registry.updateFromHeaders(route, {
        Header('X-RateLimit-Bucket', 'b'),
        Header('X-RateLimit-Limit', '5'),
        Header('X-RateLimit-Remaining', '5'),
        Header('X-RateLimit-Reset-After', '1.0'),
      });

      final other = RouteKey('GET', '/channels/222222222222222222/pins');
      registry.updateFromHeaders(other, {
        Header('X-RateLimit-Bucket', 'b2'),
        Header('X-RateLimit-Limit', '5'),
        Header('X-RateLimit-Remaining', '5'),
        Header('X-RateLimit-Reset-After', '1.0'),
      });

      expect(registry.trackedBucketCount, equals(2));
      expect(registry.bucketFor(route)?.id, equals('b'));
    });
  });

  group('RateLimitRegistry.reserve — in-flight accounting (A24)', () {
    test('reserve consumes the last slot then blocks the next caller', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/channels/111111111111111111/messages');
      registry.updateFromHeaders(route, {
        Header('X-RateLimit-Bucket', 'b'),
        Header('X-RateLimit-Limit', '1'),
        Header('X-RateLimit-Remaining', '1'),
        Header('X-RateLimit-Reset-After', '5.0'),
      });

      expect(registry.reserve(route), equals(Duration.zero));
      expect(registry.reserve(route), greaterThan(Duration.zero));
    });

    test('reserve on a route with no learnt bucket is always immediate '
        '(first hit stays optimistic)', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/never/seen/before');
      expect(registry.reserve(route), equals(Duration.zero));
      expect(registry.reserve(route), equals(Duration.zero));
    });

    test(
      'reserve rearms exactly one slot per window once resetAt has '
      'elapsed, rather than treating an elapsed reset as unlimited',
      () async {
        final registry = RateLimitRegistry();
        final route = RouteKey('GET', '/channels/111111111111111111/messages');
        registry.updateFromHeaders(route, {
          Header('X-RateLimit-Bucket', 'b'),
          Header('X-RateLimit-Limit', '1'),
          Header('X-RateLimit-Remaining', '0'),
          Header('X-RateLimit-Reset-After', '0.05'),
        });

        // Let the 50ms window genuinely elapse in real time.
        await Future<void>.delayed(const Duration(milliseconds: 80));

        // First caller after the window elapsed rearms the bucket and
        // consumes the single slot.
        expect(registry.reserve(route), equals(Duration.zero));
        // A second caller in the same instant must not also see the
        // window as "elapsed" and get a free pass — it must wait for the
        // newly re-armed window instead of also getting Duration.zero.
        expect(registry.reserve(route), greaterThan(Duration.zero));
      },
    );

    test('a malformed/negative reset-after header does not leave the bucket '
        'permanently re-armed to the past — the re-arm window is clamped '
        'to a sane non-negative value', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/x');
      registry.updateFromHeaders(route, {
        Header('X-RateLimit-Bucket', 'b'),
        Header('X-RateLimit-Limit', '1'),
        Header('X-RateLimit-Remaining', '0'),
        Header('X-RateLimit-Reset-After', '-100'),
      });

      // Must not throw or hang; a clamped (zero) window degrades to
      // "always immediately available" rather than a negative one that
      // would keep resetAt stuck in the past forever.
      expect(registry.reserve(route), equals(Duration.zero));
    });

    test('reserve respects an active global lock', () {
      final registry = RateLimitRegistry();
      final route = RouteKey('GET', '/x');
      registry.lockGlobal(const Duration(seconds: 2));
      expect(registry.reserve(route), greaterThan(Duration.zero));
    });
  });

  group('RateLimitRegistry — global limit', () {
    RouteKey guildCommands(int i) => RouteKey(
      'PUT',
      '/applications/1/guilds/${111111111111111111 + i}/commands',
    );

    test('defaults to 50 requests per second, all routes together', () {
      final registry = RateLimitRegistry();

      for (var i = 0; i < 50; i++) {
        expect(registry.reserve(guildCommands(i)), Duration.zero);
      }

      final delay = registry.reserve(RouteKey('GET', '/users/@me'));
      expect(delay, greaterThan(const Duration(milliseconds: 500)));
      expect(delay, lessThanOrEqualTo(const Duration(seconds: 1)));
    });

    test('frees its slots once the window has elapsed', () async {
      final registry = RateLimitRegistry(
        globalLimit: 2,
        globalWindow: const Duration(milliseconds: 40),
      );

      expect(registry.reserve(guildCommands(1)), Duration.zero);
      expect(registry.reserve(guildCommands(2)), Duration.zero);
      expect(registry.reserve(guildCommands(3)), greaterThan(Duration.zero));

      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(registry.reserve(guildCommands(3)), Duration.zero);
      expect(registry.reserve(guildCommands(4)), Duration.zero);
      expect(registry.reserve(guildCommands(5)), greaterThan(Duration.zero));
    });

    test('interaction and webhook routes neither wait nor count', () {
      final registry = RateLimitRegistry(globalLimit: 1);
      final callback = RouteKey(
        'POST',
        '/interactions/111111111111111111/token/callback',
      );
      final followup = RouteKey('POST', '/webhooks/111111111111111111/token');

      expect(registry.reserve(callback), Duration.zero);
      expect(registry.reserve(guildCommands(1)), Duration.zero);
      expect(registry.reserve(guildCommands(2)), greaterThan(Duration.zero));
      expect(registry.reserve(callback), Duration.zero);
      expect(registry.reserve(followup), Duration.zero);

      registry.lockGlobal(const Duration(seconds: 2));
      expect(registry.reserve(callback), Duration.zero);
    });

    test('managing a webhook counts', () {
      final registry = RateLimitRegistry(globalLimit: 1)
        ..reserve(RouteKey('GET', '/webhooks/111111111111111111'));

      expect(registry.reserve(guildCommands(1)), greaterThan(Duration.zero));
    });

    test('a request held by its own bucket takes no global slot', () {
      final registry = RateLimitRegistry(globalLimit: 1);
      final route = RouteKey('GET', '/channels/111111111111111111/messages');
      registry.updateFromHeaders(route, {
        Header('X-RateLimit-Bucket', 'b'),
        Header('X-RateLimit-Limit', '1'),
        Header('X-RateLimit-Remaining', '0'),
        Header('X-RateLimit-Reset-After', '60'),
      });

      expect(registry.reserve(route), greaterThan(Duration.zero));
      expect(registry.reserve(guildCommands(1)), Duration.zero);
    });

    test('a request held by the global limit takes no slot of its bucket', () {
      final registry = RateLimitRegistry(globalLimit: 1);
      final route = RouteKey('GET', '/channels/111111111111111111/messages');
      registry
        ..updateFromHeaders(route, {
          Header('X-RateLimit-Bucket', 'b'),
          Header('X-RateLimit-Limit', '5'),
          Header('X-RateLimit-Remaining', '5'),
          Header('X-RateLimit-Reset-After', '60'),
        })
        ..reserve(guildCommands(1))
        ..reserve(route);

      expect(registry.bucketFor(route)?.remaining, 5);
    });
  });
}
