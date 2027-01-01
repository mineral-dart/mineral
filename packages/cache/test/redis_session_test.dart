import 'dart:async';
import 'dart:io';

import 'package:mineral_cache/providers/redis.dart';
import 'package:mineral_cache/src/providers/redis/redis_session.dart';
import 'package:test/test.dart';

import 'helpers/fake_redis.dart';

void main() {
  late FakeRedisStore store;
  late List<FakeRedisTransport> transports;
  late void Function(FakeRedisTransport transport) configure;

  setUp(() {
    store = FakeRedisStore();
    transports = [];
    configure = (_) {};
  });

  RedisSession sessionWith({
    String? password,
    int db = 0,
    Future<void> Function(RedisTransport transport)? prepare,
  }) => RedisSession(
    RedisSettings('localhost', 6379, db: db),
    password: password,
    prepare: prepare,
    timeout: const Duration(milliseconds: 50),
    transport: () {
      final next = FakeRedisTransport(store: store);
      configure(next);
      transports.add(next);
      return next;
    },
  );

  test('commands after a loss share one reconnection', () async {
    final session = sessionWith(password: 'secret', db: 2);
    await session.open();
    transports.single.dropped = true;

    final answers = await [
      session.send(['SET', 'a', '1']),
      session.send(['SET', 'b', '2']),
      session.send(['GET', 'a']),
    ].wait;

    expect(answers, ['OK', 'OK', '1']);
    expect(transports, hasLength(2));
    expect(transports.last.commandNames, [
      'AUTH',
      'SELECT',
      'SET',
      'SET',
      'GET',
    ]);
  });

  test('the former transport is closed', () async {
    final session = sessionWith();
    await session.open();
    transports.single.dropped = true;

    await session.send(['GET', 'a']);

    expect(transports.first.closed, isTrue);
    expect(transports.last.closed, isFalse);
  });

  test('a command that timed out drops the connection', () async {
    final session = sessionWith();
    await session.open();
    transports.single.hanging.add('GET');

    final answer = await session.send(['GET', 'a']);

    expect(answer, isNull);
    expect(transports, hasLength(2));
    expect(transports.first.closed, isTrue);
    expect(transports.first.commandNames, ['GET']);
    expect(transports.last.commandNames, ['GET']);
  });

  test('a command that may have run is not sent again', () async {
    final session = sessionWith();
    await session.open();
    transports.single.hanging.add('SET');

    await expectLater(
      session.send(['SET', 'a', '1', 'NX']),
      throwsA(isA<TimeoutException>()),
    );
    expect(transports.first.closed, isTrue);
    expect(transports, hasLength(1));

    expect(await session.send(['SET', 'a', '1', 'NX']), 'OK');
    expect(transports, hasLength(2));
    expect(transports.last.commandNames, ['SET']);
  });

  test('a command can be made replayable', () async {
    final session = sessionWith();
    await session.open();
    transports.single.dropped = true;

    final answer = await session.send([
      'SET',
      'a',
      '1',
      'NX',
    ], replayable: true);

    expect(answer, 'OK');
    expect(transports.last.commandNames, ['SET']);
  });

  test('a command that is not idempotent fails with the connection', () async {
    final session = sessionWith();
    await session.open();
    transports.single.dropped = true;

    await expectLater(
      session.send(['SET', 'a', '1', 'NX']),
      throwsA(isA<SocketException>()),
    );
    expect(transports, hasLength(1));
    expect(transports.single.closed, isTrue);
  });

  test('AUTH and SELECT have a timeout and the transport is closed', () async {
    for (final command in ['AUTH', 'SELECT']) {
      transports.clear();
      configure = (transport) => transport.hanging.add(command);
      final session = sessionWith(password: 'secret', db: 1);

      await expectLater(session.open(), throwsA(isA<TimeoutException>()));

      expect(transports.single.closed, isTrue);
    }
  });

  test('a command fails fast while Redis is down', () async {
    final session = sessionWith();
    await session.open();
    transports.single.dropped = true;
    configure = (transport) => transport.refuses = true;

    await expectLater(session.send(['GET', 'a']), throwsA(anything));
    final created = transports.length;
    await expectLater(session.send(['GET', 'a']), throwsStateError);

    expect(transports, hasLength(created));
  });

  test('the connection comes back once Redis is up again', () async {
    final session = sessionWith();
    await session.open();
    transports.single.dropped = true;
    configure = (transport) => transport.refuses = true;
    await expectLater(session.send(['GET', 'a']), throwsA(anything));
    configure = (_) {};

    await expectLater(session.open(), completes);

    expect(await session.send(['SET', 'a', '1']), 'OK');
  });

  test('nothing reconnects after close', () async {
    final session = sessionWith();
    await session.open();
    transports.single.dropped = true;
    await session.close();

    await expectLater(session.send(['GET', 'a']), throwsStateError);
    await expectLater(session.open(), throwsStateError);

    expect(transports, hasLength(1));
    expect(transports.single.closed, isTrue);
  });

  test('a connection that ends after close is closed', () async {
    final session = sessionWith();
    final opening = session.open();
    await session.close();

    await expectLater(opening, throwsStateError);
    expect(transports.single.closed, isTrue);
  });

  test('prepares every new connection', () async {
    final session = sessionWith(
      prepare: (transport) => transport.send(['SET', 'marker', 'on']),
    );
    await session.open();
    transports.single.dropped = true;

    await session.send(['GET', 'marker']);

    expect(transports.last.commandNames, ['SET', 'GET']);
  });
}
