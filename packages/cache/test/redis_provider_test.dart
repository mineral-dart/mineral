import 'dart:convert';

import 'package:mineral_cache/providers/redis.dart';
import 'package:mineral_cache/src/noop_logger.dart';
import 'package:test/test.dart';

import 'helpers/fake_redis.dart';

RedisProvider _provider(
  FakeRedisTransport transport, {
  String keyPrefix = 'mineral:',
  int db = 0,
  String? password,
}) => RedisProvider(
  host: 'localhost',
  port: 6379,
  password: password,
  db: db,
  keyPrefix: keyPrefix,
  logger: const NoopLogger(),
  transport: transport,
);

Future<RedisProvider> _ready(
  FakeRedisTransport transport, {
  String keyPrefix = 'mineral:',
}) async {
  final provider = _provider(transport, keyPrefix: keyPrefix);
  await provider.init();
  transport.commands.clear();
  return provider;
}

void main() {
  group('key namespacing', () {
    test('put/get/has/remove use prefixed keys', () async {
      final transport = FakeRedisTransport();
      final provider = await _ready(transport);

      await provider.put('users/1', {'id': 1});
      expect(transport.keys, {'mineral:users/1'});
      expect(await provider.get('users/1'), {'id': 1});
      expect(await provider.has('users/1'), isTrue);

      await provider.remove('users/1');
      expect(transport.keys, isEmpty);
      expect(await provider.has('users/1'), isFalse);
    });

    test('getMany/putMany/removeMany use prefixed keys', () async {
      final transport = FakeRedisTransport();
      final provider = await _ready(transport);

      await provider.putMany({
        'a/1': {'n': 1},
        'a/2': {'n': 2},
      }, ttl: Duration.zero);
      expect(transport.keys, {'mineral:a/1', 'mineral:a/2'});
      expect(transport.commandNames, contains('MSET'));

      expect(await provider.getMany(['a/1', 'a/2', 'a/3']), [
        {'n': 1},
        {'n': 2},
        null,
      ]);

      await provider.removeMany(['a/1', 'a/2']);
      expect(transport.keys, isEmpty);
    });

    test('putMany with a TTL stores prefixed keys', () async {
      final transport = FakeRedisTransport();
      final provider = await _ready(transport);

      await provider.putMany({
        'x/1': {'n': 1},
      }, ttl: const Duration(seconds: 5));

      expect(transport.keys, {'mineral:x/1'});
      expect(transport.pxByKey['mineral:x/1'], 5000);
    });

    test('TTL policy is resolved from the logical key', () async {
      final transport = FakeRedisTransport();
      final provider = await _ready(transport);

      await provider.put('users/1', {'id': 1});

      expect(transport.pxByKey['mineral:users/1'], 3600000);
    });
  });

  group('clear', () {
    test('removes only provider keys among foreign keys', () async {
      final transport = FakeRedisTransport()
        ..seed('other:app', 'x')
        ..seed('session:42', 'y');
      final provider = await _ready(transport);

      for (var i = 0; i < 250; i++) {
        transport.seed('mineral:k/$i', jsonEncode({'i': i}));
      }
      expect(transport.keys.length, 252);

      await provider.clear();

      await pumpEventQueue();
      expect(transport.keys, {'other:app', 'session:42', 'mineral:generation'});
    });

    test('never sends FLUSHDB or FLUSHALL and skips empty DEL', () async {
      final transport = FakeRedisTransport()..seed('other:app', 'x');
      final provider = await _ready(transport);

      await provider.clear();

      expect(transport.commandNames, isNot(contains('FLUSHDB')));
      expect(transport.commandNames, isNot(contains('FLUSHALL')));
      await pumpEventQueue();
      expect(transport.commandNames, isNot(contains('UNLINK')));
      expect(transport.keys, {'other:app', 'mineral:generation'});
    });

    test('takes one command and keeps what is written meanwhile', () async {
      final transport = FakeRedisTransport();
      final provider = await _ready(transport);
      for (var i = 0; i < 1000; i++) {
        transport.seed('mineral:guild/$i', '{"old":true}');
      }
      transport.commands.clear();

      final clearing = Future.value(provider.clear());
      await provider.put('guild/1', {'old': false});
      await clearing;

      expect(transport.commandNames.where((name) => name != 'SCAN'), [
        'SET',
        'SET',
      ]);
      expect(await provider.has('guild/2'), isFalse);
      await pumpEventQueue();
      expect(await provider.get('guild/1'), {'old': false});
      expect(await provider.length(), 1);
      expect(transport.keys, hasLength(2));
    });

    test('another run reads the keys written after the clear', () async {
      final store = FakeRedisStore();
      final first = await _ready(FakeRedisTransport(store: store));
      await first.clear();
      await first.put('users/1', {'id': 1});
      await first.dispose();

      final second = await _ready(FakeRedisTransport(store: store));

      expect(await second.get('users/1'), {'id': 1});
    });

    test('two providers with distinct prefixes are isolated', () async {
      final store = FakeRedisStore();
      final ta = FakeRedisTransport(store: store);
      final tb = FakeRedisTransport(store: store);
      final a = await _ready(ta, keyPrefix: 'a:');
      final b = await _ready(tb, keyPrefix: 'b:');

      await a.put('k/1', {'v': 'a'});
      await b.put('k/1', {'v': 'b'});

      expect(await a.get('k/1'), {'v': 'a'});
      expect(await b.get('k/1'), {'v': 'b'});
      expect((await a.inspect()).keys, ['k/1']);
      expect(await a.length(), 1);

      await a.clear();

      expect(await a.has('k/1'), isFalse);
      expect(await b.get('k/1'), {'v': 'b'});
    });

    test('glob characters in the prefix only match own keys', () async {
      final transport = FakeRedisTransport()
        ..seed('bot1x:foreign', '{}')
        ..seed('bot1:x:foreign', '{}')
        ..seed('bot1:foreign', '{}');
      final provider = await _ready(transport, keyPrefix: 'bot[1]*:');

      await provider.put('own/1', {'a': 1});
      await provider.put('own/2', {'a': 2});

      expect((await provider.inspect()).keys.toSet(), {'own/1', 'own/2'});
      expect((await provider.whereKeyStartsWith('own/')).length, 2);
      expect(await provider.length(), 2);

      await provider.clear();
      await pumpEventQueue();

      expect(transport.keys, {
        'bot1x:foreign',
        'bot1:x:foreign',
        'bot1:foreign',
        'bot[1]*:generation',
      });
    });
  });

  group('listing', () {
    test(
      'inspect/whereKeyStartsWith/length return logical keys only',
      () async {
        final transport = FakeRedisTransport()
          ..seed('other:app', '{"x":1}')
          ..seed('users/9', '{"foreign":true}');
        final provider = await _ready(transport);

        await provider.put('users/1', {'id': 1});
        await provider.put('guilds/1', {'id': 2});

        expect(await provider.inspect(), {
          'users/1': {'id': 1},
          'guilds/1': {'id': 2},
        });
        expect(await provider.whereKeyStartsWith('users/'), {
          'users/1': {'id': 1},
        });
        expect(await provider.length(), 2);
        expect(transport.commandNames, isNot(contains('DBSIZE')));
      },
    );

    test('whereKeyStartsWith escapes glob characters in the prefix', () async {
      final transport = FakeRedisTransport();
      final provider = await _ready(transport);

      await provider.put('a*/1', {'n': 1});
      await provider.put('abc/1', {'n': 2});

      expect((await provider.whereKeyStartsWith('a*')).keys, ['a*/1']);
    });
  });

  group('init', () {
    test('sends AUTH then SELECT when password and db are set', () async {
      final transport = FakeRedisTransport();
      final provider = _provider(transport, password: 'secret', db: 2);

      await provider.init();

      expect(transport.connected, isTrue);
      expect(transport.commands, [
        ['AUTH', 'secret'],
        ['SELECT', 2],
        ['GET', 'mineral:generation'],
      ]);
    });

    test('sends no SELECT for db 0 and no AUTH without password', () async {
      final transport = FakeRedisTransport();
      await _provider(transport).init();

      expect(transport.commandNames, ['GET']);
    });

    test('writes land in the selected db', () async {
      final store = FakeRedisStore();
      final transport = FakeRedisTransport(store: store);
      final provider = _provider(transport, db: 3);
      await provider.init();

      await provider.put('k/1', {'a': 1});

      expect(store.keys(3), {'mineral:k/1'});
      expect(store.keys(0), isEmpty);
    });

    test('dispose closes the transport', () async {
      final transport = FakeRedisTransport();
      final provider = _provider(transport);
      await provider.init();
      await provider.dispose();

      expect(transport.closed, isTrue);
    });

    test('fails loudly when Redis is unreachable', () async {
      final transport = FakeRedisTransport()..refuses = true;

      await expectLater(_provider(transport).init(), throwsException);
    });

    test('getHealth pings', () async {
      expect(await _provider(FakeRedisTransport()).getHealth(), isTrue);
    });
  });

  group('validation', () {
    test('empty keyPrefix throws ArgumentError', () {
      expect(
        () => RedisProvider(host: 'h', port: 1, keyPrefix: ''),
        throwsArgumentError,
      );
    });

    test('negative db throws ArgumentError', () {
      expect(
        () => RedisProvider(host: 'h', port: 1, db: -1),
        throwsArgumentError,
      );
    });
  });

  group('key prefix', () {
    test('a prefix without a separator gets one', () {
      expect(
        _provider(FakeRedisTransport(), keyPrefix: 'bot1').settings.keyPrefix,
        'bot1:',
      );
      expect(
        _provider(FakeRedisTransport(), keyPrefix: 'bot:').settings.keyPrefix,
        'bot:',
      );
    });

    test('clear of a prefix keeps the keys of a longer prefix', () async {
      final store = FakeRedisStore();
      final first = _provider(
        FakeRedisTransport(store: store),
        keyPrefix: 'bot1',
      );
      final second = _provider(
        FakeRedisTransport(store: store),
        keyPrefix: 'bot10',
      );
      await first.init();
      await second.init();
      await first.put('k', {'n': 1});
      await second.put('k', {'n': 2});

      await first.clear();
      await pumpEventQueue();

      expect(await first.get('k'), isNull);
      expect(await second.get('k'), {'n': 2});
    });
  });

  group('connection', () {
    late FakeRedisStore store;
    late List<FakeRedisTransport> transports;
    late bool refuses;

    setUp(() {
      store = FakeRedisStore();
      transports = [];
      refuses = false;
    });

    Future<RedisProvider> connected({String? password, int db = 0}) async {
      final provider = RedisProvider(
        host: 'localhost',
        port: 6379,
        password: password,
        db: db,
        logger: const NoopLogger(),
        transportFactory: () {
          final next = FakeRedisTransport(store: store)..refuses = refuses;
          transports.add(next);
          return next;
        },
      );
      await provider.init();
      addTearDown(provider.dispose);
      return provider;
    }

    test('a lost connection is opened again with AUTH and SELECT', () async {
      final provider = await connected(password: 'secret', db: 2);
      await provider.put('a', {'n': 1});
      transports.single.dropped = true;

      final answers = await [provider.get('a'), provider.get('a')].wait;

      expect(answers, [
        {'n': 1},
        {'n': 1},
      ]);
      expect(transports, hasLength(2));
      expect(transports.first.closed, isTrue);
      expect(transports.last.commandNames, ['AUTH', 'SELECT', 'GET', 'GET']);
    });

    test('getMany stays one MGET after a reconnection', () async {
      final provider = await connected();
      transports.single.dropped = true;

      await provider.getMany(['a', 'b', 'c']);

      expect(transports.last.commandNames, ['MGET']);
    });

    test('a command fails while Redis is down', () async {
      final provider = await connected();
      transports.single.dropped = true;
      refuses = true;

      await expectLater(provider.get('a'), throwsException);
      expect(await provider.getHealth(), isFalse);
    });

    test('getHealth follows the connection', () async {
      final provider = await connected();
      expect(await provider.getHealth(), isTrue);

      transports.single.dropped = true;
      expect(await provider.getHealth(), isTrue);

      await provider.dispose();
      expect(await provider.getHealth(), isFalse);
    });

    test('nothing reconnects after dispose', () async {
      final provider = await connected();
      await provider.dispose();

      await expectLater(provider.get('a'), throwsStateError);
      expect(transports, hasLength(1));
    });

    test('the generation is written again in an emptied Redis', () async {
      final provider = await connected();
      await provider.clear();
      await pumpEventQueue();
      await provider.put('a', {'n': 1});
      final generation = store.read(0, 'mineral:generation');
      store.database(0).clear();
      transports.single.dropped = true;

      expect(await provider.get('a'), isNull);
      await provider.put('a', {'n': 2});

      expect(store.read(0, 'mineral:generation'), generation);
      expect(await provider.get('a'), {'n': 2});
      expect(store.keys(0), {'mineral:generation', 'mineral:$generation:a'});
    });
  });
}
