import 'dart:io';

import 'package:mineral_cache/providers/redis.dart';
import 'package:mineral_cache/src/noop_logger.dart';
import 'package:test/test.dart';

const _portVariable = 'MINERAL_REDIS_TEST_PORT';

/// Waits until the former generations are deleted and [size] keys remain.
Future<void> cleaned(RedisTransport raw, int size) async {
  while (await raw.send(['DBSIZE']) != size) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  final rawPort = Platform.environment[_portVariable];
  final port = rawPort == null ? null : int.parse(rawPort);

  group(
    'RedisProvider against a real Redis',
    skip: port == null ? 'set $_portVariable to run' : null,
    () {
      late SocketRedisTransport raw;

      Future<RedisProvider> connect({
        String keyPrefix = 'mineral:',
        int db = 0,
      }) async {
        final provider = RedisProvider(
          host: 'localhost',
          port: port!,
          db: db,
          keyPrefix: keyPrefix,
          logger: const NoopLogger(),
        );
        await provider.init();
        addTearDown(provider.dispose);
        return provider;
      }

      setUp(() async {
        raw = SocketRedisTransport();
        await raw.connect('localhost', port!, tls: false);
        await raw.send(['FLUSHALL']);
      });

      tearDown(() => raw.close());

      test('clear removes its own keys across SCAN pages and keeps the '
          'others', () async {
        final provider = await connect();
        await raw.send(['SET', 'other:app', 'x']);
        await raw.send(['SET', 'users/9', 'y']);
        await provider.putMany({
          for (var i = 0; i < 1500; i++) 'k/$i': {'i': i},
        }, ttl: Duration.zero);

        expect(await raw.send(['DBSIZE']), 1502);
        expect(await provider.length(), 1500);

        await provider.clear();
        await provider.put('k/0', {'i': 'new'});

        expect(await provider.length(), 1);
        await cleaned(raw, 4);
        expect(await provider.get('k/0'), {'i': 'new'});
        expect(await raw.send(['GET', 'other:app']), 'x');
        expect(await raw.send(['GET', 'users/9']), 'y');
      });

      test('stores physical keys under the prefix and returns logical '
          'keys', () async {
        final provider = await connect();
        await raw.send(['SET', 'users/9', '{"foreign":true}']);

        await provider.put('users/1', {'id': 1});
        await provider.put('guilds/1', {'id': 2});

        expect(await raw.send(['EXISTS', 'mineral:users/1']), 1);
        expect(await provider.get('users/1'), {'id': 1});
        expect(await provider.whereKeyStartsWith('users/'), {
          'users/1': {'id': 1},
        });
        expect((await provider.inspect()).keys, {'users/1', 'guilds/1'});
      });

      test('a prefix with glob characters only clears its own keys', () async {
        final provider = await connect(keyPrefix: 'bot[1]*:');
        await raw.send(['SET', 'bot1x:k', 'x']);
        await provider.put('k', {'v': 1});

        await provider.clear();

        await cleaned(raw, 2);
        expect(await raw.send(['EXISTS', 'bot1x:k']), 1);
        expect(await raw.send(['EXISTS', 'bot[1]*:k']), 0);
      });

      test('db selects the database the keys are written to', () async {
        final provider = await connect(db: 2);

        await provider.put('users/1', {'id': 1});

        expect(await raw.send(['EXISTS', 'mineral:users/1']), 0);
        await raw.send(['SELECT', 2]);
        expect(await raw.send(['EXISTS', 'mineral:users/1']), 1);
      });

      test('applies the TTL policy on prefixed keys', () async {
        final provider = await connect();

        await provider.put('users/1', {'id': 1});

        final ttl = await raw.send(['PTTL', 'mineral:users/1']) as int;
        expect(ttl, greaterThan(0));
      });

      test('the storage survives the clearing of a cache with the same '
          'prefix', () async {
        final cache = await connect();
        final storage = RedisStorage(host: 'localhost', port: port!);
        await storage.init();
        addTearDown(storage.dispose);
        for (var i = 0; i < 250; i++) {
          await storage.write('scheduler/$i', {'task': i});
        }
        await storage.write('guilds/1/settings', {'locale': 'é'});
        await cache.put('users/1', {'id': 1});

        await cache.clear();

        expect(await cache.length(), 0);
        expect(await storage.readAll('scheduler/'), hasLength(250));
        expect(await storage.read('guilds/1/settings'), {'locale': 'é'});
        expect(await raw.send(['PTTL', 'storage:mineral:']), -1);

        await storage.deleteAll('scheduler/');

        expect(await storage.readAll(''), {
          'guilds/1/settings': {'locale': 'é'},
        });
      });

      test('the storage connects again when Redis closes the '
          'connection', () async {
        final storage = RedisStorage(host: 'localhost', port: port!, db: 2);
        await storage.init();
        addTearDown(storage.dispose);
        await storage.write('a', {'v': 1});

        await raw.send(['CLIENT', 'KILL', 'TYPE', 'normal']);
        await [
          storage.write('b', {'v': 2}),
          storage.write('c', {'v': 3}),
        ].wait;

        expect(
          (await storage.readAll('')).keys,
          unorderedEquals(['a', 'b', 'c']),
        );
      });

      test('the provider connects again when Redis closes the '
          'connection', () async {
        final provider = await connect(db: 2);
        await provider.clear();
        await provider.put('a', {'v': 1});

        await raw.send(['CLIENT', 'KILL', 'TYPE', 'normal']);
        await raw.send(['FLUSHALL']);
        final answers = await [provider.get('a'), provider.get('a')].wait;
        await provider.put('a', {'v': 2});

        expect(answers, [null, null]);
        expect(await provider.get('a'), {'v': 2});
        expect(await provider.getHealth(), isTrue);
      });

      test('two processes take an identify key one after the other', () async {
        const window = Duration(milliseconds: 300);
        final clock = Stopwatch()..start();
        final taken = <int, List<Duration>>{0: [], 1: []};
        final limiters = [
          for (var i = 0; i < 2; i++)
            RedisIdentifyLimiter(
              host: 'localhost',
              port: port!,
              window: window,
            ),
        ];
        for (final limiter in limiters) {
          await limiter.init();
          addTearDown(limiter.dispose);
        }

        await [
          for (final limiter in limiters)
            for (final key in [0, 0, 1])
              limiter.acquire(key).then((_) => taken[key]!.add(clock.elapsed)),
        ].wait;

        for (final times in taken.values) {
          for (var i = 1; i < times.length; i++) {
            expect(times[i] - times[i - 1], greaterThan(window * 0.9));
          }
        }
        expect(taken[0], hasLength(4));
        expect(taken[1]!.first, lessThan(window));
        await Future<void>.delayed(window * 1.2);
        expect(
          await raw.send([
            'EXISTS',
            'identify:mineral:0',
            'identify:mineral:1',
          ]),
          0,
        );
      });
    },
  );
}
