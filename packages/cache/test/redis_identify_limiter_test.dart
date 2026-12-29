import 'dart:async';

import 'package:mineral_cache/providers/redis.dart';
import 'package:test/test.dart';

import 'helpers/fake_redis.dart';

void main() {
  late FakeRedisStore store;
  late List<FakeRedisTransport> transports;

  setUp(() {
    store = FakeRedisStore();
    transports = [];
  });

  Future<RedisIdentifyLimiter> limiterWith({
    Duration window = const Duration(seconds: 6),
  }) async {
    final limiter = RedisIdentifyLimiter(
      host: 'localhost',
      port: 6379,
      keyPrefix: 'bot:',
      window: window,
      transport: () {
        final next = FakeRedisTransport(store: store);
        transports.add(next);
        return next;
      },
    );
    await limiter.init();
    return limiter;
  }

  test('takes a key that Redis deletes after the window', () async {
    final limiter = await limiterWith();

    await limiter.acquire(3);

    expect(transports.single.commands, [
      ['SET', 'identify:bot:3', 1, 'NX', 'PX', 6000],
    ]);
  });

  test('waits while another process has the key', () async {
    final first = await limiterWith(window: const Duration(milliseconds: 60));
    final second = await limiterWith(window: const Duration(milliseconds: 60));
    await first.acquire(0);

    var isTaken = false;
    unawaited(second.acquire(0).then((_) => isTaken = true));
    await second.acquire(1);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(isTaken, isFalse);

    store.database(0).remove('identify:bot:0');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(isTaken, isTrue);
  });

  test('stops waiting once disposed', () async {
    final first = await limiterWith();
    final second = await limiterWith(window: const Duration(milliseconds: 60));
    await first.acquire(0);
    transports.last.pxByKey['identify:bot:0'] = 60;

    final waiting = second.acquire(0);
    await pumpEventQueue();
    await second.dispose();

    await waiting;
    expect(transports.last.closed, isTrue);
  });
}
