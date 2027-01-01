import 'dart:io';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral_cache/providers/redis.dart';
import 'package:mineral_cache/src/noop_logger.dart';
import 'package:test/test.dart';

import 'helpers/fake_redis.dart';

void main() {
  late FakeRedisStore store;
  late List<FakeRedisTransport> transports;

  setUp(() {
    store = FakeRedisStore();
    transports = [];
  });

  RedisStorage storageWith({
    String? password,
    int db = 0,
    String keyPrefix = 'mineral:',
  }) => RedisStorage(
    host: 'localhost',
    port: 6379,
    password: password,
    db: db,
    keyPrefix: keyPrefix,
    transport: () {
      final next = FakeRedisTransport(store: store);
      transports.add(next);
      return next;
    },
  );

  test('gives back what was written, after a restart', () async {
    final first = storageWith();
    await first.init();
    await first.write('scheduler/1', {'name': 'unban'});
    await first.write('guilds/1/settings', {'locale': 'fr'});
    await first.dispose();

    final second = storageWith();
    await second.init();

    expect(await second.read('scheduler/1'), {'name': 'unban'});
    expect(await second.read('scheduler/2'), isNull);
    expect((await second.readAll('scheduler/')).keys, ['scheduler/1']);

    await second.delete('scheduler/1');
    expect((await second.readAll('')).keys, ['guilds/1/settings']);

    await second.deleteAll('guilds/');
    expect(await second.readAll(''), isEmpty);
  });

  test('the clearing of the cache keeps the storage', () async {
    final storage = storageWith();
    await storage.init();
    await storage.write('scheduler/1', {'name': 'unban'});
    final cache = RedisProvider(
      host: 'localhost',
      port: 6379,
      logger: const NoopLogger(),
      transport: FakeRedisTransport(store: store),
    );
    await cache.init();
    await cache.put('users/1', {'id': 1});

    await cache.clear();
    await pumpEventQueue();

    expect(store.keys(0), {'storage:mineral:', 'mineral:generation'});
    expect(await storage.read('scheduler/1'), {'name': 'unban'});
  });

  test('refuses a prefix that lets the cache delete the storage', () {
    for (final prefix in ['', 's', 'storage:']) {
      expect(() => storageWith(keyPrefix: prefix), throwsArgumentError);
    }
  });

  test('a lost connection is opened again, once for every command', () async {
    final storage = storageWith(password: 'secret', db: 3);
    await storage.init();
    transports.single.dropped = true;

    await [
      storage.write('a', {'v': 1}),
      storage.write('b', {'v': 2}),
    ].wait;

    expect(transports, hasLength(2));
    expect(transports.last.commandNames, ['AUTH', 'SELECT', 'HSET', 'HSET']);
    expect((await storage.readAll('')).keys, ['a', 'b']);
  });

  test('a command after dispose fails and opens no connection', () async {
    final storage = storageWith();
    await storage.init();
    await storage.dispose();

    await expectLater(storage.read('a'), throwsStateError);
    expect(transports.single.closed, isTrue);
  });

  test('fromEnvironment reads the variables of the cache', () {
    final dir = Directory.systemTemp.createTempSync('redis_storage_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/.env').writeAsStringSync(
      'REDIS_HOST=redis\nREDIS_PORT=6380\nREDIS_DB=3\nREDIS_KEY_PREFIX=bot:\n',
    );

    final (
      cache,
      storage,
      limiter,
      own,
      ownStorage,
      ownLimiter,
    ) = IOOverrides.runZoned(() {
      final env = Env();
      return (
        RedisProvider.fromEnvironment(env),
        RedisStorage.fromEnvironment(env),
        RedisIdentifyLimiter.fromEnvironment(env),
        RedisProvider.fromEnvironment(env, keyPrefix: 'bot:0:'),
        RedisStorage.fromEnvironment(env, keyPrefix: 'bot:1:'),
        RedisIdentifyLimiter.fromEnvironment(env, keyPrefix: 'bot:2:'),
      );
    }, getCurrentDirectory: () => dir);

    for (final settings in [
      cache.settings,
      storage.settings,
      limiter.settings,
    ]) {
      expect(settings.host, 'redis');
      expect(settings.port, 6380);
      expect(settings.db, 3);
      expect(settings.keyPrefix, 'bot:');
    }
    expect(own.settings.host, 'redis');
    expect(own.settings.keyPrefix, 'bot:0:');
    expect(ownStorage.settings.keyPrefix, 'bot:1:');
    expect(ownLimiter.settings.keyPrefix, 'bot:2:');
  });

  test('fromEnvironment can be given where a builder is expected', () {
    final StorageContract Function(Env) storage = RedisStorage.fromEnvironment;
    final IdentifyLimiterContract Function(Env) limiter =
        RedisIdentifyLimiter.fromEnvironment;

    expect(storage, isNotNull);
    expect(limiter, isNotNull);
  });
}
